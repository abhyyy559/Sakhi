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
/// - `0x01` HELLO (partner -> owner, plaintext JSON): partner's
///   X25519 public key + the 6-char session code (from the QR or typed).
///   A new pairing records the verified device keys for later re-shares.
/// - `0x02` WELCOME (owner -> partner, plaintext JSON): owner's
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

  /// Accept literal private or link-local IPv4 addresses only. Connecting to
  /// an Internet host (including via DNS) is outside the pairing contract.
  static bool isLocalAddress(InternetAddress address) {
    if (address.type != InternetAddressType.IPv4) return false;
    final b = address.rawAddress;
    return b[0] == 10 ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168) ||
        (b[0] == 169 && b[1] == 254);
  }

  static Future<InternetAddress> _wifiAddress() async {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    for (final interface in interfaces) {
      // Android Wi-Fi, soft AP and Ethernet; iOS Wi-Fi and Personal Hotspot.
      if (!RegExp(r'^(wlan|swlan|ap|softap|eth)\d+$|^en0$|^bridge100$')
          .hasMatch(interface.name)) {
        continue;
      }
      for (final address in interface.addresses) {
        if (isLocalAddress(address)) return address;
      }
    }
    throw const SocketException('Connect both phones to the same local Wi-Fi.');
  }

  /// Static façade over the injectable transport. Wire bytes are unchanged.
  static Future<void> sendFrame(Socket socket, int type, List<int> payload) =>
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
  SocketFrameTransport(this._socket) : _decoder = PartnerFrameDecoder(_socket);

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
  /// Sent in the encrypted summary after the verbal code check.
  final String ownerName;

  /// The advertised address is the one interface the server actually binds.
  static Future<OwnerPairingSession> start({
    required String ownerDisplayName,
    required String manualCode,
    SimpleKeyPair? existingKeyPair,
    InternetAddress? localAddress,
  }) async {
    final keyPair = existingKeyPair ?? await PairingCrypto.newKeyPair();
    final publicKey = await PairingCrypto.publicKeyBytes(keyPair);
    final address = localAddress ?? await PartnerSync._wifiAddress();
    final random = Random.secure();
    final nonce = List<int>.generate(16, (_) => random.nextInt(256));
    final server = await ServerSocket.bind(address, 0);
    return OwnerPairingSession._(
      server: server,
      keyPair: keyPair,
      ownerName: ownerDisplayName,
      payload: PairingPayload(
        ownerPublicKey: publicKey,
        nonce: nonce,
        manualCode: manualCode,
        expiresAt: DateTime.now().add(PairingPayload.timeToLive),
        host: server.address.address,
        port: server.port,
      ),
    );
  }

  /// Waits for the partner's HELLO, verifies the session code, answers
  /// with WELCOME, and returns their public key. The caller then shows
  /// [PairingCrypto.confirmationCode] for verbal verification.
  ///
  /// A wrong code closes the connection silently — a LAN scanner learns
  /// nothing and gets no public key back.
  Future<SimplePublicKey> awaitPartnerHello() async {
    final socket = await server.first.timeout(
      payload.expiresAt.difference(DateTime.now()),
      onTimeout: () async {
        await server.close();
        throw PairingExpiredException(payload.expiresAt);
      },
    );
    _partnerSocket = socket;
    try {
      if (!PartnerSync.isLocalAddress(socket.remoteAddress) &&
          !(server.address.isLoopback && socket.remoteAddress.isLoopback)) {
        throw const FormatException(
          'The partner must be on the local network.',
        );
      }
      final frame = await PartnerSync.readFrame(socket);
      if (payload.isExpired) throw PairingExpiredException(payload.expiresAt);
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
          }),
        ),
      );
      final peerKey = await PairingCrypto.publicKeyFromBytes(
        base64Url.decode(hello['pub'] as String),
      );
      return peerKey;
    } catch (_) {
      _partnerSocket = null;
      PartnerSync.dropReader(socket);
      socket.destroy();
      rethrow;
    }
  }

  // The accepted socket, held after HELLO so sendSummary can use it.
  Socket? _partnerSocket;

  /// Sends the encrypted summary after the user confirms the codes match.
  Future<void> sendSummary(
    SecretKey key,
    PartnerSummary summary, {
    required Future<bool> Function() authorized,
  }) async {
    final socket = _partnerSocket;
    if (socket == null) throw StateError('No partner connected');
    final message = jsonDecode(summary.toJson()) as Map<String, dynamic>;
    message['owner_name'] = ownerName;
    final box = await PairingCrypto.encrypt(
      key,
      utf8.encode(jsonEncode(message)),
    );
    if (payload.isExpired) throw PairingExpiredException(payload.expiresAt);
    if (!await authorized() || socket != _partnerSocket) {
      throw StateError(
        'Sharing changed. Review the current fields and try again.',
      );
    }
    await PartnerSync.sendFrame(
      socket,
      PartnerSync.summaryFrame,
      PairingCrypto.packBox(box),
    );
    final ack = await PartnerSync.readFrame(socket);
    if (ack.type != PartnerSync.ackFrame ||
        (jsonDecode(utf8.decode(ack.payload)) as Map?)?['ok'] != true) {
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
    SimpleKeyPair? existingKeyPair,
    String? expectedOwnerKey,
    InternetAddress? localAddress,
  }) async {
    final address = InternetAddress.tryParse(host);
    if (address == null ||
        !(PartnerSync.isLocalAddress(address) ||
            (localAddress?.isLoopback == true && address.isLoopback)) ||
        port < 1 ||
        port > 65535 ||
        code.length != 6 ||
        !code.split('').every(PairingCrypto.codeAlphabet.contains)) {
      throw const FormatException(
        'Check the local address, port and pairing code.',
      );
    }
    final keyPair = existingKeyPair ?? await PairingCrypto.newKeyPair();
    final socket = await Socket.connect(
      address,
      port,
      sourceAddress: localAddress ?? await PartnerSync._wifiAddress(),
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
      if (expectedOwnerKey != null &&
          expectedOwnerKey !=
              PairingCrypto.b64UrlEncode(ownerPublicKey.bytes)) {
        throw const FormatException(
          'The owner’s device has changed. Check the pairing details.',
        );
      }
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
  Future<PartnerSummary> awaitSummary(
    SecretKey key, {
    required Future<void> Function(PartnerSummary summary, String name) save,
  }) async {
    final frame = await PartnerSync.readFrame(socket);
    if (frame.type != PartnerSync.summaryFrame) {
      throw const FormatException('Expected SUMMARY frame');
    }
    final box = PairingCrypto.unpackBox(frame.payload);
    final plain = await PairingCrypto.decrypt(key, box);
    final raw = utf8.decode(plain);
    final summary = PartnerSummary.fromJson(raw);
    final name = (jsonDecode(raw) as Map)['owner_name'];
    // Older clients put the display name in WELCOME. New clients send it
    // only in the encrypted summary, after the verbal confirmation.
    await save(summary, name is String ? name : ownerDisplayName);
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
