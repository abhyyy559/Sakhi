import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/partner_mode/data/partner_sync.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';

/// Full pairing ceremony over loopback: HELLO (code verified) -> WELCOME ->
/// matching confirmation codes -> encrypted SUMMARY -> ACK.
///
/// flutter_test runs on the host VM, so dart:io loopback sockets work here.
/// No physical phones are involved — the two "phones" are two session
/// objects in this test.
void main() {
  group('local sync transport', () {
    test('pairing ceremony completes and summary arrives intact', () async {
      final owner = await OwnerPairingSession.start(
        localAddress: InternetAddress.loopbackIPv4,
        ownerDisplayName: 'Test Owner',
        manualCode: 'A3F9KQ',
      );

      PartnerSummary? received;
      Object? partnerError;
      final partnerDone = () async {
        try {
          final join = await PartnerJoinSession.connect(
            localAddress: InternetAddress.loopbackIPv4,
            host: '127.0.0.1',
            port: owner.server.port,
            code: 'A3F9KQ',
          );
          try {
            final ownerPubBytes = await PairingCrypto.publicKeyBytes(
              owner.keyPair,
            );
            final partnerPubBytes = await PairingCrypto.publicKeyBytes(
              join.keyPair,
            );
            // Both sides compute the same confirmation code, independently.
            final ownerCode = PairingCrypto.confirmationCode(
              ownerPubBytes,
              partnerPubBytes,
            );
            final partnerCode = PairingCrypto.confirmationCode(
              partnerPubBytes,
              ownerPubBytes,
            );
            expect(partnerCode, equals(ownerCode));

            // Key agreement on both sides.
            final key = await PairingCrypto.sharedSecret(
              ownKeyPair: join.keyPair,
              peerPublicKey: join.ownerPublicKey,
            );
            received = await join.awaitSummary(
              key,
              save: (summary, name) async {
                expect(name, 'Test Owner');
              },
            );
          } finally {
            await join.close();
          }
        } catch (e) {
          partnerError = e;
        }
      }();

      SimplePublicKey? partnerPub;
      Object? ownerError;
      final ownerDone = () async {
        try {
          partnerPub = await owner.awaitPartnerHello();
          final key = await PairingCrypto.sharedSecret(
            ownKeyPair: owner.keyPair,
            peerPublicKey: partnerPub!,
          );
          final summary = buildPartnerSummary(
            input: PartnerSummaryInput(
              nextPeriodStart: DateTime(2026, 10, 24),
              dueInDays: 5,
            ),
            enabledFields: {PartnerFields.nextPeriodEta},
          );
          await owner.sendSummary(key, summary, authorized: () async => true);
        } catch (e) {
          ownerError = e;
        } finally {
          await owner.close();
        }
      }();

      await Future.wait([ownerDone, partnerDone]);

      expect(ownerError, isNull, reason: '$ownerError');
      expect(partnerError, isNull, reason: '$partnerError');
      expect(partnerPub, isNotNull);
      expect(received, isNotNull);
      final fields =
          jsonDecode(received!.toJson())['fields'] as Map<String, dynamic>;
      expect(fields.keys.toList(), equals([PartnerFields.nextPeriodEta]));
      expect(
        (fields[PartnerFields.nextPeriodEta] as Map)['date'],
        equals('2026-10-24'),
      );
    });

    test('each pairing session gets a fresh secure-random nonce', () async {
      // The QR/session nonce must be unpredictable per session (16 bytes
      // from Random.secure), never derived from timestamps or reused.
      final first = await OwnerPairingSession.start(
        localAddress: InternetAddress.loopbackIPv4,
        ownerDisplayName: 'Test Owner',
        manualCode: 'A3F9KQ',
      );
      final second = await OwnerPairingSession.start(
        localAddress: InternetAddress.loopbackIPv4,
        ownerDisplayName: 'Test Owner',
        manualCode: 'B7Q2ZX',
      );
      try {
        expect(first.payload.nonce, hasLength(16));
        expect(second.payload.nonce, hasLength(16));
        expect(second.payload.nonce, isNot(equals(first.payload.nonce)));
      } finally {
        await first.close();
        await second.close();
      }
    });

    test('wrong session code is rejected', () async {
      final owner = await OwnerPairingSession.start(
        localAddress: InternetAddress.loopbackIPv4,
        ownerDisplayName: 'Test Owner',
        manualCode: 'A3F9KQ',
      );
      Object? ownerError;
      final ownerDone = () async {
        try {
          await owner.awaitPartnerHello();
        } catch (e) {
          ownerError = e;
        } finally {
          await owner.close();
        }
      }();

      Object? partnerError;
      try {
        final join = await PartnerJoinSession.connect(
          localAddress: InternetAddress.loopbackIPv4,
          host: '127.0.0.1',
          port: owner.server.port,
          code: 'B7Q2ZX',
        );
        await join.close();
      } catch (e) {
        partnerError = e;
      }

      await ownerDone;
      expect(ownerError, isNotNull);
      expect(partnerError, isNotNull);
    });
  });
}
