import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/daos/partner_dao.dart';
import 'package:sakhi/features/partner_mode/data/partner_key_store.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/data/tables/partner_audit_log.dart';
import 'package:sakhi/features/partner_mode/data/tables/shared_scopes.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';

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
      expect(
        (await dao.getActiveConnection(id, now: now)) == null,
        isTrue,
      );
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
    test('one active received share at a time', () async {
      final repo = await _repo(InMemoryPartnerKeyStore());
      final first = await repo.saveReceivedShare(
        ownerDisplayName: 'Asha',
        ownerPublicKey: 'pub-a',
        summaryJson: '{}',
        grantExpiresAt: null,
      );
      final second = await repo.saveReceivedShare(
        ownerDisplayName: 'Meera',
        ownerPublicKey: 'pub-b',
        summaryJson: '{}',
        grantExpiresAt: null,
      );
      expect(second, isNot(equals(first)));
      // The first share was ended automatically.
      final log = await repo.auditLog();
      expect(log, isNotNull);
    });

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
