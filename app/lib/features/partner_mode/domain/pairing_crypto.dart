import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:crypto/crypto.dart' as crypto;

/// X25519 ECDH pairing + AES-GCM transport crypto for partner mode.
///
/// Threat model: the QR code is shown on-screen and scanned in person, so
/// the payload is not secret — it is *authentic*. The X25519 exchange keeps
/// the subsequent sync confidential against anyone on the local network, and
/// the verbally-verified confirmation code (Signal safety-number style)
/// binds the session to the two phones in the room.
///
/// No keys ever leave the device except the ephemeral public keys in the
/// pairing payload. Private keys live in flutter_secure_storage (see
/// `PartnerKeyStore`); revocation deletes them.
abstract final class PairingCrypto {
  static final X25519 _x25519 = X25519();
  static final AesGcm _aesGcm = AesGcm.with256bits();

  /// HKDF-SHA256 derives the symmetric key from the ECDH secret, binding it
  /// to both public keys and to this protocol version. Raw ECDH output is
  /// never used directly as an AES key.
  static final Hkdf _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  /// Unambiguous alphabet: no I/L/O/0/1, so codes read aloud can't be
  /// misheard. Used for the 6-char manual code and the confirmation code.
  static const String codeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  /// Generates a fresh ephemeral X25519 key pair for one pairing session.
  static Future<SimpleKeyPair> newKeyPair() => _x25519.newKeyPair();

  /// Restores a key pair from stored private-key bytes (re-sync sessions
  /// reuse the connection's key pair so the pairing ceremony stays short).
  static Future<SimpleKeyPair> keyPairFromPrivateBytes(List<int> bytes) =>
      _x25519.newKeyPairFromSeed(bytes);

  static Future<List<int>> privateKeyBytes(SimpleKeyPair keyPair) =>
      keyPair.extractPrivateKeyBytes();

  /// URL-safe base64 without padding, for compact JSON payloads.
  static String b64UrlEncode(List<int> bytes) {
    return base64Encode(bytes)
        .replaceAll('+', '-')
        .replaceAll('/', '_')
        .replaceAll('=', '');
  }

  static List<int> b64UrlDecode(String text) {
    var s = text.replaceAll('-', '+').replaceAll('_', '/');
    final pad = (4 - s.length % 4) % 4;
    s += '=' * pad;
    return base64Decode(s);
  }

  static Future<List<int>> publicKeyBytes(SimpleKeyPair keyPair) async {
    return (await keyPair.extractPublicKey()).bytes;
  }

  static Future<SimplePublicKey> publicKeyFromBytes(List<int> bytes) async {
    return SimplePublicKey(bytes, type: KeyPairType.x25519);
  }

  /// ECDH shared secret, passed through HKDF-SHA256 before use as the
  /// AES-256-GCM key. Both sides derive identical bytes because the info
  /// string is built from the lexicographically ordered public keys.
  ///
  /// Low-order peer keys make X25519 produce an attacker-known (often
  /// all-zero) shared secret, so both the peer key and the raw output are
  /// checked before derivation.
  static Future<SecretKey> sharedSecret({
    required SimpleKeyPair ownKeyPair,
    required SimplePublicKey peerPublicKey,
  }) async {
    final peerBytes = peerPublicKey.bytes;
    if (peerBytes.length != 32 || peerBytes.every((b) => b == 0)) {
      throw ArgumentError('Invalid X25519 peer public key');
    }
    final raw = await _x25519.sharedSecretKey(
      keyPair: ownKeyPair,
      remotePublicKey: peerPublicKey,
    );
    final rawBytes = await raw.extractBytes();
    if (rawBytes.length != 32 || rawBytes.every((b) => b == 0)) {
      throw ArgumentError('Invalid X25519 shared secret (low-order peer key)');
    }
    final ownBytes = (await ownKeyPair.extractPublicKey()).bytes;
    final first = _lexicographicallySmaller(ownBytes, peerBytes);
    final second = identical(first, ownBytes) ? peerBytes : ownBytes;
    return _hkdf.deriveKey(
      secretKey: raw,
      info: <int>[
        ...utf8.encode('sakhi-pairing-v1|'),
        ...first,
        ...second,
      ],
    );
  }

  /// Encrypts a summary payload. Fresh random 96-bit nonce per message.
  static Future<SecretBox> encrypt(SecretKey key, List<int> plainText) {
    return _aesGcm.encrypt(plainText, secretKey: key);
  }

  static Future<List<int>> decrypt(SecretKey key, SecretBox box) {
    return _aesGcm.decrypt(box, secretKey: key);
  }

  /// Packs an encrypted box as nonce(12) | ciphertext | mac(16) for the
  /// length-prefixed socket frame.
  static List<int> packBox(SecretBox box) {
    return [...box.nonce, ...box.cipherText, ...box.mac.bytes];
  }

  static SecretBox unpackBox(List<int> packed) {
    const nonceLen = 12;
    const macLen = 16;
    // sublist() raised RangeError on a short frame. A truncated frame is a
    // malformed input, so report it as a FormatException instead.
    if (packed.length < nonceLen + macLen) {
      throw const FormatException('Truncated encrypted frame');
    }
    final nonce = packed.sublist(0, nonceLen);
    final macBytes = packed.sublist(packed.length - macLen);
    final cipherText = packed.sublist(nonceLen, packed.length - macLen);
    return SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes));
  }

  /// 6-char manual fallback code (no-camera devices). 32^6 ≈ 1B combos;
  /// single-use and 5-minute-lived like the QR it replaces.
  static String newManualCode([Random? random]) {
    final r = random ?? Random.secure();
    return List.generate(
      6,
      (_) => codeAlphabet[r.nextInt(codeAlphabet.length)],
    ).join();
  }

  /// Signal safety-number style confirmation code, shown on BOTH phones
  /// after the key exchange so the two people can verbally verify they are
  /// paired with each other and not a network interloper.
  ///
  /// Deterministic in the two public keys (order-independent): both sides
  /// compute the same code without any extra round trip.
  static String confirmationCode(List<int> publicKeyA, List<int> publicKeyB) {
    final first = _lexicographicallySmaller(publicKeyA, publicKeyB);
    final second = identical(first, publicKeyA) ? publicKeyB : publicKeyA;
    final digest = crypto.sha256.convert([
      ...utf8.encode('sakhi-pairing-v1|'),
      ...first,
      ...second,
    ]);
    // 8 chars from the 31-char alphabet (ambiguous glyphs removed). Map
    // bytes with rejection sampling: a plain `% 31` biases 'A' (31 -> 0)
    // to roughly double probability. This code is the sole out-of-band
    // authentication factor, so keep every character equally likely.
    final n = codeAlphabet.length;
    final limit = (256 ~/ n) * n; // 248: discard the biased tail 248..255
    final out = StringBuffer();
    for (final byte in digest.bytes) {
      if (byte >= limit) continue;
      out.write(codeAlphabet[byte % n]);
      if (out.length >= 8) break;
    }
    final code = out.toString();
    return '${code.substring(0, 4)} ${code.substring(4, 8)}';
  }

  static List<int> _lexicographicallySmaller(List<int> a, List<int> b) {
    for (var i = 0; i < a.length && i < b.length; i++) {
      if (a[i] != b[i]) return a[i] < b[i] ? a : b;
    }
    return a.length <= b.length ? a : b;
  }
}

/// The QR / manual-entry pairing payload.
///
/// Encoded as compact JSON in the QR code. Single-use, 5-minute expiry —
/// after that the owner must generate a fresh code. Contains the owner's
/// ephemeral public key, the socket address of the pairing host, and the
/// manual fallback code. Nothing sensitive: the public key and address are
/// only useful to someone in the room during those 5 minutes.
class PairingPayload {
  PairingPayload({
    required this.ownerPublicKey,
    required this.nonce,
    required this.manualCode,
    required this.expiresAt,
    required this.host,
    required this.port,
  });

  static const int version = 1;

  /// How long a generated code stays valid.
  static const Duration timeToLive = Duration(minutes: 5);

  final List<int> ownerPublicKey;
  final List<int> nonce;
  final String manualCode;
  final DateTime expiresAt;
  final String host;
  final int port;

  Map<String, dynamic> toJson() => {
    'v': version,
    'pub': base64Url.encode(ownerPublicKey),
    'nonce': base64Url.encode(nonce),
    'code': manualCode,
    'exp': expiresAt.millisecondsSinceEpoch,
    'host': host,
    'port': port,
  };

  String toQrJson() => jsonEncode(toJson());

  /// Parses and validates a scanned/typed payload. Throws [FormatException]
  /// on any structural problem and [PairingExpiredException] past expiry —
  /// never returns a stale payload.
  static PairingPayload fromQrJson(String raw, {DateTime? now}) {
    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('Malformed pairing payload JSON: $e');
    }
    // A bare list or scalar used to surface as _TypeError at the cast below.
    // Every structural problem must be a FormatException instead.
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Pairing payload must be a JSON object');
    }
    final map = decoded;
    if (map['v'] != version) {
      throw const FormatException('Unsupported pairing payload version');
    }

    // Validate types before casting: a wrong type used to throw _TypeError,
    // which callers cannot distinguish from a programming error.
    final pub = map['pub'];
    final nonce = map['nonce'];
    final code = map['code'];
    final exp = map['exp'];
    final host = map['host'];
    final portValue = map['port'];
    if (pub is! String ||
        nonce is! String ||
        code is! String ||
        exp is! int ||
        host is! String ||
        portValue is! num) {
      throw const FormatException('Bad pairing payload field types');
    }

    final port = portValue.toInt();
    if (port < 1 || port > 65535) {
      throw const FormatException('Bad pairing port');
    }
    if (host.isEmpty) {
      throw const FormatException('Bad pairing host');
    }
    if (code.length != 6 ||
        code.split('').any((c) => !PairingCrypto.codeAlphabet.contains(c))) {
      throw const FormatException('Bad manual code');
    }

    final List<int> ownerKeyBytes;
    final List<int> nonceBytes;
    try {
      ownerKeyBytes = base64Url.decode(pub);
      nonceBytes = base64Url.decode(nonce);
    } on FormatException {
      rethrow;
    } catch (e) {
      throw FormatException('Bad pairing payload encoding: $e');
    }

    final at = now ?? DateTime.now();
    final payload = PairingPayload(
      ownerPublicKey: ownerKeyBytes,
      nonce: nonceBytes,
      manualCode: code,
      expiresAt: DateTime.fromMillisecondsSinceEpoch(exp),
      host: host,
      port: port,
    );
    if (payload.ownerPublicKey.length != 32) {
      throw const FormatException('Bad owner public key length');
    }
    // A forged far-future expiry must not buy a permanent pairing code:
    // the protocol TTL is 5 minutes, so anything beyond now + TTL is bad.
    if (payload.expiresAt.isAfter(at.add(PairingPayload.timeToLive)) ||
        payload.expiresAt.isBefore(
          at.subtract(PairingPayload.timeToLive),
        )) {
      throw const FormatException('Bad pairing expiry');
    }
    if (at.isAfter(payload.expiresAt)) {
      throw PairingExpiredException(payload.expiresAt);
    }
    return payload;
  }

  bool get isExpired => DateTime.now().isAfter(expiresAt);
}

class PairingExpiredException implements Exception {
  PairingExpiredException(this.expiredAt);

  final DateTime expiredAt;

  @override
  String toString() =>
      'PairingExpiredException: code expired at $expiredAt; '
      'ask the owner to generate a fresh one.';
}
