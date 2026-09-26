import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';

/// E2E-encrypted local sync for partner mode. Same Wi-Fi (or hotspot),
/// no relay server, no internet — ever.
///
/// Wire protocol (all frames: 1-byte type + 4-byte big-endian length +
/// payload):
/// - `0x01` HELLO (partner -> owner, plaintext JSON): partner's ephemeral
///   X25519 public key + the 6-char session code (from the QR or typed).
///   Public keys are not secret; they are only useful to someone in the
///   room during the 5-minute pairing window.
/// - `0x02` WELCOME (owner -> partner, plaintext JSON): owner's ephemeral
///   public key — but ONLY after the owner verified the session code, so a
///   random LAN scanner can't harvest it and can't get past this step.
/// - `0x03` SUMMARY (owner -> partner): AES-256-GCM box (nonce|cipher|mac)
///   of the PartnerSummary JSON, keyed by the ECDH shared secret.
/// - `0x04` ACK (partner -> owner, plaintext JSON `{ok: true}`).
///
/// The confirmation code is computed independently on both sides from the
/// two public keys (see [PairingCrypto.confirmationCode]) — it is never
/// transmitted, so a network observer can't replay it. The verbal check is
/// what authenticates the pairing: a man-in-the-middle would produce
/// mismatched codes on the two screens.
abstract final class PartnerSync {
  static const int helloFrame = 0x01;
  static const int welcomeFrame = 0x02;
  static const int summaryFrame = 0x03;
  static const int ackFrame = 0x04;

  static const Duration frameTimeout = Duration(seconds: 90);

  /// One persistent buffered reader per socket (sockets are
  /// single-subscription: every readFrame on the same socket must share
  /// the listener, or the second read throws).
  static final Expando<_SocketReader> _readers = Expando<_SocketReader>();

  /// Starts the pairing host on all IPv4 interfaces, ephemeral port.
  static Future<ServerSocket> startHost() {
    return ServerSocket.bind(InternetAddress.anyIPv4, 0);
  }

  /// Best-effort LAN IPv4 for the QR payload. Falls back to loopback.
  static Future<String> localIpv4() async {
    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.IPv4,
      );
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    } catch (_) {
      // No network interfaces (e.g. unit tests): loopback still works.
    }
    return InternetAddress.loopbackIPv4.address;
  }

  static Future<void> sendFrame(
    Socket socket,
    int type,
    List<int> payload,
  ) async {
    final header = ByteData(5)
      ..setUint8(0, type)
      ..setUint32(1, payload.length, Endian.big);
    socket.add([...header.buffer.asUint8List(), ...payload]);
    await socket.flush();
  }

  static Future<({int type, List<int> payload})> readFrame(
    Socket socket, {
    Duration timeout = frameTimeout,
  }) {
    final reader = _readers[socket] ??= _SocketReader(socket);
    return reader.readFrame().timeout(
      timeout,
      onTimeout: () {
        dropReader(socket);
        throw TimeoutException('Timed out waiting for partner frame');
      },
    );
  }

  /// Drops the cached reader for a closed socket.
  static void dropReader(Socket socket) {
    _readers[socket]?.dispose();
    _readers[socket] = null;
  }

  /// Graceful close: flushes pending bytes (e.g. the ACK) before closing,
  /// so the peer never sees a RST mid-read.
  static Future<void> closeSocket(Socket socket) async {
    dropReader(socket);
    try {
      await socket.flush();
      await socket.close();
    } catch (_) {
      socket.destroy();
    }
  }
}

/// Buffered frame reader over a Socket stream.
///
/// Uses a [StreamIterator] so buffered bytes remain readable after the
/// peer closes: a graceful close (FIN after the last frame) must not make
/// an already-arrived frame unreadable.
class _SocketReader {
  _SocketReader(Socket socket) : _it = StreamIterator(socket);

  final StreamIterator<Uint8List> _it;
  final List<int> _buffer = [];
  bool _disposed = false;

  Future<({int type, List<int> payload})> readFrame() async {
    final header = await _readBytes(5);
    final type = header[0];
    final length = ByteData.sublistView(Uint8List.fromList(header.sublist(1)))
        .getUint32(0);
    if (length > 1024 * 1024) {
      throw const FormatException('Frame too large — refusing');
    }
    final payload = await _readBytes(length);
    return (type: type, payload: payload);
  }

  Future<List<int>> _readBytes(int n) async {
    while (_buffer.length < n) {
      if (_disposed) throw const SocketException('Reader disposed');
      // false = the peer closed the stream; whatever is buffered is all
      // we will ever get — throw only if it is not enough.
      if (!await _it.moveNext()) {
        throw const SocketException('Connection closed mid-frame');
      }
      _buffer.addAll(_it.current);
    }
    final out = _buffer.sublist(0, n);
    _buffer.removeRange(0, n);
    return out;
  }

  Future<void> dispose() async {
    _disposed = true;
    await _it.cancel();
  }
}

/// Owner side of one pairing/sync session.
class OwnerPairingSession {
  OwnerPairingSession._({
    required this.server,
    required this.keyPair,
    required this.payload,
    required this.ownerName,
  });

  final ServerSocket server;
  final SimpleKeyPair keyPair;
  final PairingPayload payload;

  /// Shown on the partner's consent banner: "Shared by [name]".
  /// Also carried in WELCOME so manual joins learn it too.
  final String ownerName;

  /// Creates the session: fresh keypair, host socket, 5-minute QR payload.
  static Future<OwnerPairingSession> start({
    required String ownerDisplayName,
    required String manualCode,
  }) async {
    final server = await PartnerSync.startHost();
    final keyPair = await PairingCrypto.newKeyPair();
    final host = await PartnerSync.localIpv4();
    final random = Random.secure();
    final nonce = List<int>.generate(16, (_) => random.nextInt(256));
    final payload = PairingPayload(
      ownerPublicKey: await PairingCrypto.publicKeyBytes(keyPair),
      nonce: nonce,
      manualCode: manualCode,
      expiresAt: DateTime.now().add(PairingPayload.timeToLive),
      host: host,
      port: server.port,
      // ownerName travels in the extended payload map below.
    );
    return OwnerPairingSession._(
      server: server,
      keyPair: keyPair,
      payload: payload,
      ownerName: ownerDisplayName,
    );
  }

  /// Re-sync session: reuses the established connection key pair so the
  /// ceremony is short (no re-pairing). Same 5-minute QR payload.
  static Future<OwnerPairingSession> forSync({
    required SimpleKeyPair keyPair,
    required String manualCode,
    required String ownerDisplayName,
  }) async {
    final server = await PartnerSync.startHost();
    final host = await PartnerSync.localIpv4();
    final random = Random.secure();
    final nonce = List<int>.generate(16, (_) => random.nextInt(256));
    final payload = PairingPayload(
      ownerPublicKey: await PairingCrypto.publicKeyBytes(keyPair),
      nonce: nonce,
      manualCode: manualCode,
      expiresAt: DateTime.now().add(PairingPayload.timeToLive),
      host: host,
      port: server.port,
    );
    return OwnerPairingSession._(
      server: server,
      keyPair: keyPair,
      payload: payload,
      ownerName: ownerDisplayName,
    );
  }

  /// QR JSON including the owner-chosen display name for the partner's
  /// consent banner ("Shared by [name]").
  Future<String> qrJson(String ownerDisplayName) async {
    final map = payload.toJson();
    map['name'] = ownerDisplayName;
    return jsonEncode(map);
  }

  /// Waits for the partner's HELLO, verifies the session code, answers
  /// with WELCOME, and returns their public key. The caller then shows
  /// [PairingCrypto.confirmationCode] for verbal verification.
  ///
  /// A wrong code closes the connection silently — a LAN scanner learns
  /// nothing and gets no public key back.
  Future<SimplePublicKey> awaitPartnerHello() async {
    final socket = await server.first.timeout(
      PairingPayload.timeToLive,
      onTimeout: () => throw PairingExpiredException(payload.expiresAt),
    );
    try {
      final frame = await PartnerSync.readFrame(socket);
      if (frame.type != PartnerSync.helloFrame) {
        throw const FormatException('Expected HELLO frame');
      }
      final hello =
          jsonDecode(utf8.decode(frame.payload)) as Map<String, dynamic>;
      if (hello['code'] != payload.manualCode) {
        throw const FormatException('Wrong session code');
      }
      // Code verified: now (and only now) reveal our public key.
      await PartnerSync.sendFrame(
        socket,
        PartnerSync.welcomeFrame,
        utf8.encode(
          jsonEncode({
            'pub': base64Url.encode(
              await PairingCrypto.publicKeyBytes(keyPair),
            ),
            'name': ownerName,
          }),
        ),
      );
      _partnerSocket = socket;
      final peerKey = await PairingCrypto.publicKeyFromBytes(
        base64Url.decode(hello['pub'] as String),
      );
      return peerKey;
    } catch (_) {
      socket.destroy();
      rethrow;
    }
  }

  // The accepted socket, held after HELLO so sendSummary can use it.
  Socket? _partnerSocket;

  /// Sends the encrypted summary after the user confirms the codes match.
  Future<void> sendSummary(SecretKey key, PartnerSummary summary) async {
    final socket = _partnerSocket;
    if (socket == null) throw StateError('No partner connected');
    final box = await PairingCrypto.encrypt(key, utf8.encode(summary.toJson()));
    await PartnerSync.sendFrame(
      socket,
      PartnerSync.summaryFrame,
      PairingCrypto.packBox(box),
    );
    final ack = await PartnerSync.readFrame(socket);
    if (ack.type != PartnerSync.ackFrame) {
      throw const FormatException('Expected ACK frame');
    }
  }

  Future<void> close() async {
    final socket = _partnerSocket;
    _partnerSocket = null;
    if (socket != null) await PartnerSync.closeSocket(socket);
    await server.close();
  }
}

/// Partner side of one pairing/sync session.
class PartnerJoinSession {
  PartnerJoinSession._({
    required this.socket,
    required this.keyPair,
    required this.ownerPublicKey,
    required this.ownerDisplayName,
  });

  final Socket socket;
  final SimpleKeyPair keyPair;

  /// The owner's verified public key (received in WELCOME after the
  /// session code checked out). Both sides compute the confirmation code
  /// from the two public keys for the verbal check.
  final SimplePublicKey ownerPublicKey;

  /// Owner-chosen display name for the consent banner
  /// ("Shared by [name]"). Empty when the owner client predates it.
  final String ownerDisplayName;

  /// Connects to the owner's host and runs HELLO/WELCOME. Works for both
  /// the QR path and the manual path (code + host + port typed by hand).
  static Future<PartnerJoinSession> connect({
    required String host,
    required int port,
    required String code,
  }) async {
    final keyPair = await PairingCrypto.newKeyPair();
    final socket = await Socket.connect(
      host,
      port,
      timeout: const Duration(seconds: 15),
    );
    try {
      await PartnerSync.sendFrame(
        socket,
        PartnerSync.helloFrame,
        utf8.encode(
          jsonEncode({
            'pub': base64Url.encode(
              await PairingCrypto.publicKeyBytes(keyPair),
            ),
            'code': code,
          }),
        ),
      );
      final welcome = await PartnerSync.readFrame(socket);
      if (welcome.type != PartnerSync.welcomeFrame) {
        throw const FormatException('Pairing rejected by the owner');
      }
      final body =
          jsonDecode(utf8.decode(welcome.payload)) as Map<String, dynamic>;
      final ownerPublicKey = await PairingCrypto.publicKeyFromBytes(
        base64Url.decode(body['pub'] as String),
      );
      return PartnerJoinSession._(
        socket: socket,
        keyPair: keyPair,
        ownerPublicKey: ownerPublicKey,
        ownerDisplayName: '${body['name'] ?? ''}',
      );
    } catch (_) {
      socket.destroy();
      rethrow;
    }
  }

  /// Waits for the encrypted summary, decrypts, validates the whitelist,
  /// and ACKs. Returns the summary for storage.
  Future<PartnerSummary> awaitSummary(SecretKey key) async {
    final frame = await PartnerSync.readFrame(socket);
    if (frame.type != PartnerSync.summaryFrame) {
      throw const FormatException('Expected SUMMARY frame');
    }
    final box = PairingCrypto.unpackBox(frame.payload);
    final plain = await PairingCrypto.decrypt(key, box);
    final summary = PartnerSummary.fromJson(utf8.decode(plain));
    await PartnerSync.sendFrame(
      socket,
      PartnerSync.ackFrame,
      utf8.encode(jsonEncode({'ok': true})),
    );
    return summary;
  }

  Future<void> close() async {
    await PartnerSync.closeSocket(socket);
  }
}
