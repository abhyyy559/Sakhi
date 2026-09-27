import 'package:crypto/crypto.dart';

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/partner_dao.dart';
import '../../../../core/database/database_provider.dart';
import '../../domain/partner_summary.dart';
import '../partner_key_store.dart';
import '../tables/partner_audit_log.dart';
import '../tables/shared_scopes.dart';

part 'partner_repository.g.dart';

@riverpod
PartnerRepository partnerRepository(Ref ref) {
  return PartnerRepository(
    ref.watch(appDatabaseProvider).partnerDao,
    SecurePartnerKeyStore(),
  );
}

/// Active (non-revoked, non-expired) connection, live. Null when sharing
/// is off — the default state.
final activeConnectionProvider = StreamProvider<PartnerConnection?>((ref) {
  final dao = ref.watch(appDatabaseProvider).partnerDao;
  return dao.watchActive().map((rows) => rows.isEmpty ? null : rows.first);
});

/// Consent scopes for one connection, live. All rows default to disabled.
final scopesStreamProvider = StreamProvider.family<List<SharedScope>, int>((
  ref,
  connectionId,
) {
  return ref.watch(appDatabaseProvider).partnerDao.watchScopes(connectionId);
});

/// Partner-side: the active received share, live.
final activeReceivedShareProvider = StreamProvider<ReceivedShare?>((ref) {
  return ref.watch(appDatabaseProvider).partnerDao.watchActiveShare();
});

/// Owner-visible audit trail, live.
final partnerAuditProvider = StreamProvider<List<PartnerAuditLogData>>((ref) {
  return ref.watch(appDatabaseProvider).partnerDao.watchAudit();
});

/// Owner-visible audit trail for one connection, live.
final partnerAuditLogProvider =
    StreamProvider.family<List<PartnerAuditLogData>, int>((ref, connectionId) {
      return ref
          .watch(appDatabaseProvider)
          .partnerDao
          .watchAudit(connectionId: connectionId);
    });

/// Consent expiry choices offered in the setup flow.
enum ShareExpiry {
  sevenDays(7, '7 days'),
  thirtyDays(30, '30 days'),
  ninetyDays(90, '90 days'),
  untilRevoked(null, 'Until I stop it');

  const ShareExpiry(this.days, this.label);

  final int? days;
  final String label;

  DateTime? expiresAtFrom(DateTime from) =>
      days == null ? null : from.add(Duration(days: days!));
}

/// Owns the partner-sharing consent lifecycle: grant, scope, expiry,
/// renewal, revocation, audit. Crypto keys live in [PartnerKeyStore];
/// everything else in Drift.
///
/// Safety invariants (also pinned by tests):
/// - one active connection at a time;
/// - revocation deletes the private key — no key, no future sync;
/// - only whitelisted derived fields are ever serialized (see
///   partner_summary.dart — the repository never touches raw log tables).
class PartnerRepository {
  PartnerRepository(this._dao, this._keys);

  final PartnerDao _dao;
  final PartnerKeyStore _keys;

  /// Secure key storage for pairing/connection keys (exposed for the
  /// pairing screens' ephemeral-key lifecycle).
  PartnerKeyStore get keyStore => _keys;

  // -- Grant ---------------------------------------------------------------

  /// Creates the consent grant: one connection row + all scope rows seeded
  /// DISABLED, then the chosen preset/custom toggles applied. Throws
  /// [StateError] when a connection is already active — one at a time.
  ///
  /// [expiresAt] null means "until revoked".
  Future<int> createConnection({
    required String displayName,
    required PartnerScopePreset scopePreset,
    required Set<String> enabledFields,
    required DateTime? expiresAt,
    required String partnerDeviceId,
    required String connectionCode,
  }) async {
    if (await _dao.getActive() != null) {
      throw StateError(
        'A share is already active. Stop sharing first to start a new one.',
      );
    }
    // One transaction: a crash must never leave a grant row without its
    // scope rows (or vice versa) — half-created consent is a privacy bug.
    return _dao.transaction(() async {
      final id = await _dao.createConnection(
        PartnerConnectionsCompanion.insert(
          displayName: Value(displayName),
          partnerDeviceId: partnerDeviceId,
          connectionCode: connectionCode,
          scopePreset: Value(scopePreset.storageKey),
          expiresAt: Value(expiresAt),
        ),
      );
      await _dao.seedScopes(id);
      await _applyFields(id, scopePreset, enabledFields);
      await _audit(
        id,
        PartnerAuditEvents.grant,
        'Sharing started with $displayName '
        '(${scopePreset.label}, '
        '${expiresAt == null ? 'until stopped' : 'expires ${_fmtDate(expiresAt)}'}).',
      );
      return id;
    });
  }

  Future<void> _applyFields(
    int id,
    PartnerScopePreset preset,
    Set<String> enabledFields,
  ) async {
    final enabled = preset == PartnerScopePreset.custom
        ? enabledFields.intersection(SharedScopeFields.all.toSet())
        : presetFields(preset);
    await _dao.applyPreset(id, enabled.toList());
  }

  // -- Scope changes --------------------------------------------------------

  /// Changes the scope preset, re-seeding toggles. Audited.
  Future<void> setScopePreset(int id, PartnerScopePreset preset) async {
    final conn = await _dao.getConnection(id);
    if (conn == null) return;
    await _dao.transaction(() async {
      await _dao.updateConnection(
        id,
        PartnerConnectionsCompanion(scopePreset: Value(preset.storageKey)),
      );
      await _applyFields(id, preset, const {});
      await _audit(
        id,
        PartnerAuditEvents.scopeChange,
        'Scope changed to "${preset.label}".',
      );
    });
  }

  /// Flips one field toggle (custom scope). Audited with the plain-language
  /// field name so the log reads like the consent screen.
  Future<void> setScopeField(int id, String fieldName, bool enabled) async {
    if (!SharedScopeFields.all.contains(fieldName)) return;
    final conn = await _dao.getConnection(id);
    if (conn == null) return;
    await _dao.transaction(() async {
      if (conn.scopePreset != PartnerScopePreset.custom.storageKey) {
        await _dao.updateConnection(
          id,
          PartnerConnectionsCompanion(
            scopePreset: Value(PartnerScopePreset.custom.storageKey),
          ),
        );
      }
      await _dao.setScope(id, fieldName, enabled);
      final info = PartnerFieldInfo.all[fieldName];
      await _audit(
        id,
        PartnerAuditEvents.scopeChange,
        '"${info?.title ?? fieldName}" ${enabled ? 'turned on' : 'turned off'}.',
      );
    });
  }

  Future<Set<String>> enabledFields(int connectionId) async {
    final scopes = await _dao.getScopes(connectionId);
    return {
      for (final s in scopes)
        if (s.isEnabled) s.fieldName,
    };
  }

  // -- Expiry & renewal -----------------------------------------------------

  /// Sweeps past-expiry connections: stamps them expired and audits.
  /// Returns the ids that just expired (for the renewal prompt).
  Future<List<int>> sweepExpired({DateTime? now}) async {
    final at = now ?? DateTime.now();
    final active = await _dao.getActive();
    if (active == null ||
        active.expiresAt == null ||
        !at.isAfter(active.expiresAt!)) {
      return const [];
    }
    await _dao.transaction(() async {
      await _dao.markExpired(active.id, at);
      await _audit(
        active.id,
        PartnerAuditEvents.expired,
        'Sharing with ${active.displayName} expired.',
      );
    });
    return [active.id];
  }

  /// Renews an expired (or active) grant with a new expiry. Re-shows the
  /// current scope in the audit line — consent is re-affirmed against the
  /// CURRENT scope, not the original one. No auto-renewal exists.
  Future<void> renew(int id, DateTime? newExpiry) async {
    final conn = await _dao.getConnection(id);
    if (conn == null) return;
    final fields = await enabledFields(id);
    final names = fields
        .map((f) => PartnerFieldInfo.all[f]?.title ?? f)
        .join(', ');
    await _dao.transaction(() async {
      await _dao.updateConnection(
        id,
        PartnerConnectionsCompanion(
          expiresAt: Value(newExpiry),
          status: const Value('active'),
        ),
      );
      await _audit(
        id,
        PartnerAuditEvents.renewal,
        'Sharing renewed '
        '(${newExpiry == null ? 'until stopped' : 'until ${_fmtDate(newExpiry)}'}). '
        'Current scope: ${names.isEmpty ? 'nothing selected' : names}.',
      );
    });
  }

  // -- Revocation -----------------------------------------------------------

  /// One-tap "Stop sharing" for the currently active grant, if any.

  /// One-tap "Stop sharing": immediate local effect.
  ///
  /// Stamps the row revoked, deletes the private key from secure storage
  /// (no key = no future sync session, even if the partner tries), clears
  /// any ephemeral pairing key, and audits. Honest limitation, also shown
  /// in the UI: this stops FUTURE updates — anything already shown on the
  /// partner's phone can't be taken back.
  Future<void> revokeConnection(int id) async {
    final conn = await _dao.getConnection(id);
    // Unknown id: nothing to revoke and nothing honest to audit — a
    // phantom audit row would imply a grant that never existed.
    if (conn == null) return;
    // Keys first: the safety invariant is "no key = no future sync", so the
    // dangerous direction (keys survive a DB failure) must be impossible.
    // These are secure-storage writes, outside the DB transaction below.
    await _keys.delete(PartnerKeyStore.connectionKey(id));
    await _keys.delete(PartnerKeyStore.pairingKey());
    await _dao.transaction(() async {
      await _dao.revoke(id, DateTime.now());
      await _audit(
        id,
        PartnerAuditEvents.revoked,
        'Sharing with ${conn.displayName} stopped. Future updates blocked.',
      );
    });
  }

  /// One-tap "Stop sharing" for the currently active grant, if any.
  Future<void> revokeCurrent() async {
    final active = await _dao.getActive();
    if (active != null) await revokeConnection(active.id);
  }

  /// Manual renewal of the currently active grant. No auto-renewal exists.
  Future<void> renewCurrent({required DateTime? newExpiry}) async {
    final active = await _dao.getActive();
    if (active != null) await renew(active.id, newExpiry);
  }

  // -- Sync bookkeeping -----------------------------------------------------

  /// Records a successful sync: last-sync time + hash of what was sent.
  /// Stores the hash, never the content.
  Future<void> recordSync(int connectionId, String summaryJson) async {
    final hash = sha256.convert(utf8.encode(summaryJson)).toString();
    final now = DateTime.now();
    await _dao.transaction(() async {
      await _dao.updateConnection(
        connectionId,
        PartnerConnectionsCompanion(
          lastSyncedAt: Value(now),
          lastSummaryHash: Value<String?>(hash),
        ),
      );
      await _audit(
        connectionId,
        PartnerAuditEvents.summarySent,
        'Summary synced.',
        summaryHash: hash,
      );
    });
  }

  Future<void> recordPairing(int? connectionId, String detail) =>
      _audit(connectionId, PartnerAuditEvents.pairingStarted, detail);

  Future<void> recordPairingFailure(int? connectionId, String detail) =>
      _audit(connectionId, PartnerAuditEvents.pairingFailed, detail);

  /// Optimistic audit row written BEFORE the summary bytes leave the
  /// device. [recordSync] completes the pair afterwards; if the app dies
  /// in between, the trail still shows the attempt.
  Future<void> recordSummarySending(int? connectionId) => _audit(
    connectionId,
    PartnerAuditEvents.summarySending,
    'Sending summary…',
  );

  // -- Partner side ----------------------------------------------------------

  Future<int> saveReceivedShare({
    required String ownerDisplayName,
    required String ownerPublicKey,
    required String summaryJson,
    required DateTime? grantExpiresAt,
  }) {
    return _dao.replaceActiveShare(
      ReceivedSharesCompanion.insert(
        ownerDisplayName: ownerDisplayName,
        ownerPublicKey: ownerPublicKey,
        summaryJson: Value(summaryJson),
        grantExpiresAt: Value(grantExpiresAt),
      ),
    );
  }

  Future<void> updateReceivedShare(int id, String summaryJson) {
    return _dao.updateShare(
      id,
      ReceivedSharesCompanion(
        summaryJson: Value(summaryJson),
        receivedAt: Value(DateTime.now()),
      ),
    );
  }

  /// The owner revoked or the share otherwise ended on this device.
  Future<void> endReceivedShare(int id) => _dao.endShare(id, DateTime.now());

  // -- Audit -----------------------------------------------------------------

  Future<void> _audit(
    int? connectionId,
    String eventType,
    String detail, {
    String? summaryHash,
  }) {
    return _dao.logAudit(
      PartnerAuditLogCompanion.insert(
        connectionId: Value(connectionId),
        eventType: eventType,
        detail: detail,
        summaryHash: Value(summaryHash),
      ),
    );
  }

  Future<List<PartnerAuditLogData>> auditLog({int? connectionId}) =>
      _dao.getAudit(connectionId: connectionId);

  Stream<List<SharedScope>> watchScopes(int connectionId) =>
      _dao.watchScopes(connectionId);

  static String _fmtDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
