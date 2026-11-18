import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';

import 'package:sakhi/features/partner_mode/data/partner_transport.dart';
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

  static const Duration frameTimeout = defaultPartnerFrameTimeout;

  /// One buffered transport per socket (sockets are single-subscription:
  /// every readFrame on the same socket must share the listener). The Expando
  /// lifecycle is now explicit — see [registerTransport] / [dropReader].
  static final Expando<PartnerFrameTransport> _transports =
      Expando<PartnerFrameTransport>();

  /// Test seam: inject an in-memory [PartnerFrameTransport] for a socket key.
  /// Production never calls this; [transportFor] builds a socket adapter.
  static void registerTransport(
    Socket socket,
    PartnerFrameTransport transport,
  ) {
    _transports[socket] = transport;
  }

  /// Production factory. Overriding is unnecessary — inject via
  /// [registerTransport] when a test needs a fake.
  static PartnerFrameTransport transportFor(Socket socket) =>
      _transports[socket] ??= SocketFrameTransport(socket);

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

  /// Static façade over the injectable transport. Wire bytes are unchanged.
  static Future<void> sendFrame(
    Socket socket,
    int type,
    List<int> payload,
  ) =>
      transportFor(socket).send(type, payload);

  /// Static façade over the injectable transport. On timeout the cached
  /// transport is dropped, exactly as the old reader was.
  static Future<({int type, List<int> payload})> readFrame(
    Socket socket, {
    Duration timeout = frameTimeout,
  }) async {
    final frame = await receiveWithTimeout(
      transportFor(socket),
      timeout: timeout,
      onTimeout: () => dropReader(socket),
    );
    return (type: frame.type, payload: frame.payload);
  }

  /// Drops the cached transport for a closed/timed-out socket.
  static void dropReader(Socket socket) {
    final transport = _transports[socket];
    if (transport is SocketFrameTransport) transport.disposeDecoder();
    _transports[socket] = null;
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

/// Production [PartnerFrameTransport] adapter over a dart:io [Socket].
///
/// All framing, buffering and close semantics live in the testable
/// [PartnerFrameDecoder]; this class only owns the socket and the Expando
/// lifecycle. No session or crypto code depends on this concrete type.
class SocketFrameTransport implements PartnerFrameTransport {
  SocketFrameTransport(this._socket)
    : _decoder = PartnerFrameDecoder(_socket);

  final Socket _socket;
  final PartnerFrameDecoder _decoder;

  @override
  Future<void> send(int type, List<int> payload) async {
    _socket.add(encodePartnerFrame(type, payload));
    await _socket.flush();
  }

  @override
  Future<PartnerFrame> receive() => _decoder.nextFrame();

  @override
  Future<void> closeGracefully() async {
    await _decoder.dispose();
    try {
      await _socket.flush();
      await _socket.close();
    } catch (_) {
      _socket.destroy();
    }
  }

  @override
  void destroy() {
    unawaited(_decoder.dispose());
    _socket.destroy();
  }

  /// Used by PartnerSync.dropReader; fire-and-forget, matching the old
  /// `_SocketReader.dispose()` call.
  void disposeDecoder() => unawaited(_decoder.dispose());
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
