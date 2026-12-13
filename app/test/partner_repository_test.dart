import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/daos/partner_dao.dart';
import 'package:sakhi/features/partner_mode/data/partner_key_store.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/data/tables/partner_audit_log.dart';
import 'package:sakhi/features/partner_mode/data/tables/shared_scopes.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';

Future<PartnerRepository> _repo(InMemoryPartnerKeyStore keys) async {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return PartnerRepository(PartnerDao(db), keys);
}

Future<int> _grant(PartnerRepository repo) {
  return repo.createConnection(
    displayName: 'Asha',
    scopePreset: PartnerScopePreset.periodTiming,
    enabledFields: const {},
    expiresAt: DateTime.now().add(const Duration(days: 30)),
    partnerDeviceId: 'device-1',
    connectionCode: 'A3F9KQ',
  );
}

void main() {
  group('consent lifecycle', () {
    test('grant seeds disabled scopes, then applies the preset', () async {
      final repo = await _repo(InMemoryPartnerKeyStore());
      final id = await _grant(repo);
      final enabled = await repo.enabledFields(id);
      expect(enabled, equals({PartnerFields.nextPeriodEta}));
    });

    test('one active connection at a time', () async {
      final repo = await _repo(InMemoryPartnerKeyStore());
      await _grant(repo);
      expect(() => _grant(repo), throwsA(isA<StateError>()));
    });

    test(
      'simultaneous grants leave only one consent row and grant event',
      () async {
        final repo = await _repo(InMemoryPartnerKeyStore());
        final results = await Future.wait(
          List.generate(2, (_) async {
            try {
              await _grant(repo);
              return true;
            } on StateError {
              return false;
            }
          }),
        );
        expect(results.where((success) => success), hasLength(1));
        expect(
          (await repo.auditLog()).where(
            (e) => e.eventType == PartnerAuditEvents.grant,
          ),
          hasLength(1),
        );
      },
    );

    test(
      'resend uses current scopes, the pinned device, and a live grant',
      () async {
        final keys = InMemoryPartnerKeyStore();
        final repo = await _repo(keys);
        final id = await _grant(repo);
        Future<PartnerSummary> prepare(String peer) => repo.prepareSnapshot(
          connectionId: id,
          input: PartnerSummaryInput(
            nextPeriodStart: DateTime(2027),
            dueInDays: 2,
          ),
          peerPublicKey: peer,
          ownerPrivateKey: List.filled(32, 6),
        );
        expect(
          (await prepare('phone A')).fields['fields'],
          contains(PartnerFields.nextPeriodEta),
        );
        final first = await prepare('phone A');
        expect(await repo.authorizesSnapshot(id, first, 'phone A'), isTrue);
        await repo.setCustomFields(id, {});
        expect(await repo.authorizesSnapshot(id, first, 'phone A'), isFalse);
        expect((await prepare('phone A')).fields['fields'], isEmpty);
        await expectLater(prepare('phone B'), throwsStateError);
        await repo.revokeConnection(id);
        await expectLater(repo.renew(id, null), throwsStateError);
        await expectLater(prepare('phone A'), throwsStateError);
        expect(keys.contains(PartnerKeyStore.connectionKey(id)), isFalse);
      },
    );

    test('getActiveConnection refuses revoked and expired grants', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final dao = PartnerDao(db);
      final repo = PartnerRepository(dao, InMemoryPartnerKeyStore());
      final id = await repo.createConnection(
        displayName: 'Asha',
        scopePreset: PartnerScopePreset.periodTiming,
        enabledFields: const {},
        expiresAt: DateTime.now().add(const Duration(days: 1)),
        partnerDeviceId: 'device-1',
        connectionCode: 'A3F9KQ',
      );
      final now = DateTime.now();
      expect(await dao.getActiveConnection(id, now: now), isNotNull);

      // Expiry that has not been swept yet must still block pairing/sending.
      expect(
        (await dao.getActiveConnection(
              id,
              now: now.add(const Duration(days: 2)),
            )) ==
            null,
        isTrue,
      );

      await dao.revoke(id, now);
      expect((await dao.getActiveConnection(id, now: now)) == null, isTrue);
    });

    test('custom scope resolves only from toggles', () async {
      final repo = await _repo(InMemoryPartnerKeyStore());
      final id = await repo.createConnection(
        displayName: 'Asha',
        scopePreset: PartnerScopePreset.custom,
        enabledFields: {PartnerFields.fertileWindow, PartnerFields.pmsWindow},
        expiresAt: null,
        partnerDeviceId: 'device-1',
        connectionCode: 'A3F9KQ',
      );
      expect(
        await repo.enabledFields(id),
        equals({PartnerFields.fertileWindow, PartnerFields.pmsWindow}),
      );
    });

    test('unknown field names can never be enabled', () async {
      final repo = await _repo(InMemoryPartnerKeyStore());
      final id = await _grant(repo);
      // Even if called directly, non-canonical fields are refused.
      await repo.setScopeField(id, 'symptoms', true);
      await repo.setScopeField(id, 'mood_energy', true);
      await repo.setScopeField(id, 'notes', true);
      expect(
        await repo.enabledFields(id),
        equals({PartnerFields.nextPeriodEta}),
      );
    });

    test('revocation deletes the crypto key and audits', () async {
      final keys = InMemoryPartnerKeyStore();
      final repo = await _repo(keys);
      final id = await _grant(repo);
      final keyName = PartnerKeyStore.connectionKey(id);
      await keys.write(keyName, List<int>.filled(32, 7));
      expect(keys.contains(keyName), isTrue);

      await repo.revokeConnection(id);

      // The key is gone: no key, no future sync session.
      expect(keys.contains(keyName), isFalse);
      expect(keys.contains(PartnerKeyStore.pairingKey()), isFalse);
      // The grant is stamped revoked, not deleted (audit trail survives).
      final log = await repo.auditLog(connectionId: id);
      expect(
        log.map((e) => e.eventType),
        containsAll([PartnerAuditEvents.grant, PartnerAuditEvents.revoked]),
      );
      final revoked = log.firstWhere(
        (e) => e.eventType == PartnerAuditEvents.revoked,
      );
      expect(revoked.detail, contains('Asha'));
    });

    test('expiry sweep stamps expired and audits', () async {
      final repo = await _repo(InMemoryPartnerKeyStore());
      final id = await repo.createConnection(
        displayName: 'Asha',
        scopePreset: PartnerScopePreset.periodTiming,
        enabledFields: const {},
        expiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
        partnerDeviceId: 'device-1',
        connectionCode: 'A3F9KQ',
      );
      final expired = await repo.sweepExpired();
      expect(expired, equals([id]));
      final log = await repo.auditLog(connectionId: id);
      expect(log.map((e) => e.eventType), contains(PartnerAuditEvents.expired));
    });

    test('renewal re-affirms the CURRENT scope in the audit line', () async {
      final repo = await _repo(InMemoryPartnerKeyStore());
      final id = await _grant(repo);
      await repo.setScopeField(id, PartnerFields.fertileWindow, true);
      final newExpiry = DateTime.now().add(const Duration(days: 90));
      await repo.renew(id, newExpiry);
      final log = await repo.auditLog(connectionId: id);
      final renewal = log.firstWhere(
        (e) => e.eventType == PartnerAuditEvents.renewal,
      );
      // Current scope (period timing + fertile window), not the original.
      expect(renewal.detail, contains('Fertile window'));
      expect(renewal.detail, contains('Next period estimate'));
    });

    test('recordSync stores a hash, never the content', () async {
      final repo = await _repo(InMemoryPartnerKeyStore());
      final id = await _grant(repo);
      const payload =
          '{"v":1,"fields":{"next_period_eta":{"date":"2026-10-24"}}}';
      await repo.recordSync(id, payload);
      final log = await repo.auditLog(connectionId: id);
      final sent = log.firstWhere(
        (e) => e.eventType == PartnerAuditEvents.summarySent,
      );
      expect(sent.summaryHash, isNotNull);
      expect(sent.summaryHash, hasLength(64)); // sha256 hex
      expect(sent.detail, isNot(contains('2026-10-24')));
    });
  });

  group('partner side', () {
    test(
      'updates replace the same snapshot and forgetting it deletes the key',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final keys = InMemoryPartnerKeyStore();
        final repo = PartnerRepository(db.partnerDao, keys);
        Future<int> receive(String owner, int? id) => repo.saveReceivedShare(
          ownerDisplayName: owner,
          ownerPublicKey: owner,
          summaryJson: PartnerSummary.empty().toJson(),
          grantExpiresAt: null,
          previousShareId: id,
          privateKey: List.filled(32, 7),
        );
        final id = await receive('Asha', null);
        expect(await receive('Asha', id), id);
        await expectLater(receive('Meera', id), throwsStateError);
        await expectLater(_grant(repo), throwsStateError);
        expect(await db.select(db.receivedShares).get(), hasLength(1));
        await repo.forgetReceivedShare(id);
        expect(keys.contains(PartnerKeyStore.incomingKey(id)), isFalse);
        expect(await db.select(db.receivedShares).get(), isEmpty);
        await receive('Meera', null);
      },
    );

    test(
      'an interrupted first transfer can reuse the same receiver key',
      () async {
        final keys = InMemoryPartnerKeyStore();
        final repo = await _repo(keys);
        final owner = List<int>.filled(32, 4);
        final private = List<int>.filled(32, 7);
        await repo.rememberIncomingPair(owner, private);
        final encoded = PairingCrypto.b64UrlEncode(owner);
        expect(await repo.pendingIncomingKey(encoded), private);
        expect(await repo.pendingIncomingKey('different'), isNull);
        final id = await repo.saveReceivedShare(
          ownerDisplayName: 'Asha',
          ownerPublicKey: encoded,
          summaryJson: PartnerSummary.empty().toJson(),
          grantExpiresAt: null,
          privateKey: private,
          previousShareId: null,
        );
        expect(await repo.pendingIncomingKey(encoded), isNull);
        expect(await keys.read(PartnerKeyStore.incomingKey(id)), private);
      },
    );

    test('scope rows seed the canonical closed set only', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final dao = PartnerDao(db);
      final id = await dao.createConnection(
        PartnerConnectionsCompanion.insert(
          displayName: const Value('Asha'),
          partnerDeviceId: 'd1',
          connectionCode: 'A3F9KQ',
        ),
      );
      await dao.seedScopes(id);
      final scopes = await dao.getScopes(id);
      expect(
        scopes.map((s) => s.fieldName).toSet(),
        equals(SharedScopeFields.all.toSet()),
      );
      expect(scopes.every((s) => !s.isEnabled), isTrue);
      // No raw-data fields exist in the seed set, full stop.
      for (final name in ['symptoms', 'mood_energy', 'phase', 'notes']) {
        expect(scopes.map((s) => s.fieldName), isNot(contains(name)));
      }
    });
  });
}
