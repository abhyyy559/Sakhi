import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';

void main() {
  group('PairingCrypto key exchange', () {
    test('two parties derive the same shared secret', () async {
      final a = await PairingCrypto.newKeyPair();
      final b = await PairingCrypto.newKeyPair();
      final pubA = await PairingCrypto.publicKeyFromBytes(
        await PairingCrypto.publicKeyBytes(a),
      );
      final pubB = await PairingCrypto.publicKeyFromBytes(
        await PairingCrypto.publicKeyBytes(b),
      );
      final secretA = await PairingCrypto.sharedSecret(
        ownKeyPair: a,
        peerPublicKey: pubB,
      );
      final secretB = await PairingCrypto.sharedSecret(
        ownKeyPair: b,
        peerPublicKey: pubA,
      );
      final bytesA = await secretA.extractBytes();
      final bytesB = await secretB.extractBytes();
      expect(bytesA, hasLength(32));
      expect(bytesA, equals(bytesB));
    });

    test('encrypt/decrypt round-trips a summary payload', () async {
      final a = await PairingCrypto.newKeyPair();
      final b = await PairingCrypto.newKeyPair();
      final pubB = await PairingCrypto.publicKeyFromBytes(
        await PairingCrypto.publicKeyBytes(b),
      );
      final key = await PairingCrypto.sharedSecret(
        ownKeyPair: a,
        peerPublicKey: pubB,
      );
      final plain = utf8.encode('{"v":1,"fields":{"next_period_eta":{}}}');
      final box = await PairingCrypto.encrypt(key, plain);
      final packed = PairingCrypto.packBox(box);
      final unpacked = PairingCrypto.unpackBox(packed);
      final decrypted = await PairingCrypto.decrypt(key, unpacked);
      expect(decrypted, equals(plain));
    });

    test('decryption fails with the wrong key', () async {
      final a = await PairingCrypto.newKeyPair();
      final b = await PairingCrypto.newKeyPair();
      final c = await PairingCrypto.newKeyPair();
      final pubB = await PairingCrypto.publicKeyFromBytes(
        await PairingCrypto.publicKeyBytes(b),
      );
      final pubC = await PairingCrypto.publicKeyFromBytes(
        await PairingCrypto.publicKeyBytes(c),
      );
      final keyAB = await PairingCrypto.sharedSecret(
        ownKeyPair: a,
        peerPublicKey: pubB,
      );
      final keyAC = await PairingCrypto.sharedSecret(
        ownKeyPair: a,
        peerPublicKey: pubC,
      );
      final box = await PairingCrypto.encrypt(keyAB, utf8.encode('secret'));
      final packed = PairingCrypto.packBox(box);
      expect(
        () => PairingCrypto.decrypt(keyAC, PairingCrypto.unpackBox(packed)),
        throwsA(isA<SecretBoxAuthenticationError>()),
      );
    });
  });

  test('rejects low-order / degenerate peer public keys before ECDH', () async {
    final own = await PairingCrypto.newKeyPair();
    final lowOrder = SimplePublicKey(
      List<int>.filled(32, 0),
      type: KeyPairType.x25519,
    );
    expect(
      () => PairingCrypto.sharedSecret(
        ownKeyPair: own,
        peerPublicKey: lowOrder,
      ),
      throwsArgumentError,
    );
  });

  group('confirmationCode', () {
    test('is order-independent and stable', () {
      final a = List<int>.generate(32, (i) => i);
      final b = List<int>.generate(32, (i) => 255 - i);
      final ab = PairingCrypto.confirmationCode(a, b);
      final ba = PairingCrypto.confirmationCode(b, a);
      expect(ab, equals(ba));
      expect(ab, equals(PairingCrypto.confirmationCode(a, b)));
      expect(ab, matches(RegExp(r'^[A-Z2-9]{4} [A-Z2-9]{4}$')));
    });

    test('differs for different key pairs', () {
      final a = List<int>.generate(32, (i) => i);
      final b = List<int>.generate(32, (i) => 255 - i);
      final c = List<int>.generate(32, (i) => (i * 7) % 256);
      expect(
        PairingCrypto.confirmationCode(a, b),
        isNot(equals(PairingCrypto.confirmationCode(a, c))),
      );
    });

    test('never indexes outside the 31-char alphabet', () {
      // Regression: the 5-bit chunk mask (& 31) can yield 31 while the
      // alphabet has 31 entries. Sweep enough deterministic key pairs that
      // every chunk value is exercised; the old code threw RangeError here.
      final r = Random(20260926);
      for (var i = 0; i < 500; i++) {
        final a = List<int>.generate(32, (_) => r.nextInt(256));
        final b = List<int>.generate(32, (_) => r.nextInt(256));
        final code = PairingCrypto.confirmationCode(a, b).replaceAll(' ', '');
        expect(code, hasLength(8));
        for (final ch in code.split('')) {
          expect(PairingCrypto.codeAlphabet, contains(ch));
        }
        // Order-independence still holds for every pair.
        expect(
          PairingCrypto.confirmationCode(b, a).replaceAll(' ', ''),
          equals(code),
        );
      }
    });

    test('uses only the unambiguous alphabet', () {
      final a = List<int>.generate(32, (i) => i * 3 % 256);
      final b = List<int>.generate(32, (i) => i * 5 % 256);
      final code = PairingCrypto.confirmationCode(a, b).replaceAll(' ', '');
      for (final ch in code.split('')) {
        expect(PairingCrypto.codeAlphabet, contains(ch));
      }
      // No confusables: I, L, O, 0, 1 must never appear.
      expect(code, isNot(contains('I')));
      expect(code, isNot(contains('O')));
      expect(code, isNot(contains('0')));
      expect(code, isNot(contains('1')));
    });
  });

  group('newManualCode', () {
    test('is 6 unambiguous chars', () {
      for (var i = 0; i < 50; i++) {
        final code = PairingCrypto.newManualCode();
        expect(code, hasLength(6));
        for (final ch in code.split('')) {
          expect(PairingCrypto.codeAlphabet, contains(ch));
        }
      }
    });
  });

  group('PairingPayload', () {
    PairingPayload sample({DateTime? expiresAt}) => PairingPayload(
      ownerPublicKey: List<int>.generate(32, (i) => i),
      nonce: List<int>.generate(16, (i) => i),
      manualCode: 'A3F9KQ',
      expiresAt: expiresAt ?? DateTime.now().add(PairingPayload.timeToLive),
      host: '192.168.1.5',
      port: 45678,
    );

    test('round-trips through QR JSON', () {
      final payload = sample();
      final parsed = PairingPayload.fromQrJson(payload.toQrJson());
      expect(parsed.ownerPublicKey, equals(payload.ownerPublicKey));
      expect(parsed.nonce, equals(payload.nonce));
      expect(parsed.manualCode, equals('A3F9KQ'));
      expect(parsed.host, equals('192.168.1.5'));
      expect(parsed.port, equals(45678));
      expect(parsed.isExpired, isFalse);
    });

    test('rejects expired payloads', () {
      final payload = sample(
        expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
      );
      expect(
        () => PairingPayload.fromQrJson(payload.toQrJson()),
        throwsA(isA<PairingExpiredException>()),
      );
    });

    test('rejects a forged far-future expiry', () {
      final payload = sample(
        expiresAt: DateTime.now().add(const Duration(days: 365)),
      );
      expect(
        () => PairingPayload.fromQrJson(payload.toQrJson()),
        throwsFormatException,
      );
    });

    test('rejects wrong versions and malformed payloads', () {
      expect(
        () => PairingPayload.fromQrJson('{"v":99}'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => PairingPayload.fromQrJson('not json'),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => PairingPayload.fromQrJson('["v",1]'),
        throwsA(isA<FormatException>()),
      );
      final badKey = sample();
      final tampered = jsonDecode(badKey.toQrJson()) as Map<String, dynamic>;
      tampered['pub'] = base64Url.encode(List<int>.filled(16, 0));
      expect(
        () => PairingPayload.fromQrJson(jsonEncode(tampered)),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects bad port, code shape, and host', () {
      Map<String, dynamic> hacked(void Function(Map<String, dynamic>) f) {
        final m = jsonDecode(sample().toQrJson()) as Map<String, dynamic>;
        f(m);
        return m;
      }

      expect(
        () => PairingPayload.fromQrJson(
          jsonEncode(hacked((m) => m['port'] = 99999)),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => PairingPayload.fromQrJson(
          jsonEncode(hacked((m) => m['port'] = 'x')),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => PairingPayload.fromQrJson(
          jsonEncode(hacked((m) => m['code'] = '!!!!!!')),
        ),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => PairingPayload.fromQrJson(
          jsonEncode(hacked((m) => m['host'] = '')),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects bad field types as format errors', () {
      Map<String, dynamic> hacked(void Function(Map<String, dynamic>) f) {
        final m = jsonDecode(sample().toQrJson()) as Map<String, dynamic>;
        f(m);
        return m;
      }

      for (final payload in [
        hacked((m) => m['pub'] = 42),
        hacked((m) => m['nonce'] = false),
        hacked((m) => m['code'] = 123456),
        hacked((m) => m['exp'] = 'soon'),
        hacked((m) => m['host'] = 127001),
      ]) {
        expect(
          () => PairingPayload.fromQrJson(jsonEncode(payload)),
          throwsA(isA<FormatException>()),
        );
      }
    });


    test('unpackBox rejects truncated frames', () {
      expect(
        () => PairingCrypto.unpackBox(const [1, 2, 3]),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => PairingCrypto.unpackBox(List<int>.filled(27, 0)),
        throwsA(isA<FormatException>()),
      );
    });
  });

  // Loop-back regressions for the five pre-existing defects triaged in
  // docs/TEST_PLAN.md. These assert the correct behaviour explicitly rather
  // than relying on the older, broader tests above alone.
  group('loop-back validation regressions', () {
    PairingPayload valid() => PairingPayload(
      ownerPublicKey: List<int>.generate(32, (i) => i),
      nonce: List<int>.generate(16, (i) => i),
      manualCode: 'A3F9KQ',
      expiresAt: DateTime.now().add(PairingPayload.timeToLive),
      host: '127.0.0.1',
      port: 45678,
    );

    test('non-object JSON and missing fields are FormatException', () {
      for (final raw in ['[]', '[1,2]', '"text"', '42', 'null', '{"v":1}']) {
        expect(
          () => PairingPayload.fromQrJson(raw),
          throwsA(isA<FormatException>()),
          reason: raw,
        );
      }
    });

    test('port is rejected outside 1..65535 and accepted at the bounds', () {
      Map<String, dynamic> withPort(int p) {
        final m = jsonDecode(valid().toQrJson()) as Map<String, dynamic>;
        m['port'] = p;
        return m;
      }

      for (final p in [-1, 0, 65536, 99999]) {
        expect(
          () => PairingPayload.fromQrJson(jsonEncode(withPort(p))),
          throwsA(isA<FormatException>()),
          reason: 'port $p',
        );
      }
      for (final p in [1, 65535]) {
        expect(
          PairingPayload.fromQrJson(jsonEncode(withPort(p))).port,
          equals(p),
          reason: 'port $p',
        );
      }
    });

    test('wrong field types never leak _TypeError', () {
      final fields = ['pub', 'nonce', 'code', 'exp', 'host', 'port'];
      for (final field in fields) {
        final m = jsonDecode(valid().toQrJson()) as Map<String, dynamic>;
        m[field] = {'unexpected': 'object'};
        expect(
          () => PairingPayload.fromQrJson(jsonEncode(m)),
          throwsA(isA<FormatException>()),
          reason: field,
        );
      }
    });

    test('unpackBox rejects every frame shorter than nonce+mac', () {
      for (var len = 0; len < 28; len++) {
        expect(
          () => PairingCrypto.unpackBox(List<int>.filled(len, 0)),
          throwsA(isA<FormatException>()),
          reason: 'length $len',
        );
      }
      // Exactly nonce(12)+mac(16) is a valid, empty-plaintext frame.
      expect(
        PairingCrypto.unpackBox(List<int>.filled(28, 0)),
        isA<SecretBox>(),
      );
    });
  });
}
