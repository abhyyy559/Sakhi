import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/partner_dao.dart';
import '../../../../core/database/database_provider.dart';
import '../../domain/partner_summary.dart';
import '../../domain/pairing_crypto.dart';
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
  final repo = ref.watch(partnerRepositoryProvider);
  Timer? expiryTimer;
  ref.onDispose(() => expiryTimer?.cancel());
  return dao.watchActive().map((rows) {
    expiryTimer?.cancel();
    final grant = rows.firstOrNull;
    final expiry = grant?.expiresAt;
    if (expiry != null) {
      final remaining = expiry.difference(DateTime.now());
      expiryTimer = Timer(remaining, () => unawaited(repo.sweepExpired()));
      if (remaining <= Duration.zero) return null;
    }
    return grant;
  });
});

final expiredConnectionProvider = StreamProvider<PartnerConnection?>((ref) {
  return ref
      .watch(appDatabaseProvider)
      .partnerDao
      .watchLatestConnection()
      .map(
        (grant) => grant?.status == 'expired' && grant?.revokedAt == null
            ? grant
            : null,
      );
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

/// A received snapshot stays readable after expiry. Refresh the notice at
/// the actual deadline even if the recipient keeps the same screen open.
final receivedGrantExpiredProvider = Provider.autoDispose
    .family<bool, DateTime>((ref, expiry) {
      final remaining = expiry.difference(DateTime.now());
      if (remaining <= Duration.zero) return true;
      final timer = Timer(remaining, ref.invalidateSelf);
      ref.onDispose(timer.cancel);
      return false;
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
    return _dao.transaction(() async {
      if (await _dao.getActive() != null) {
        throw StateError('Stop the current share before starting another.');
      }
      if (await _dao.getActiveShare() != null) {
        throw StateError(
          'Remove the received share before sharing your own cycle.',
        );
      }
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
        'Sharing as $displayName started '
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

  Future<void> setCustomFields(int id, Set<String> fields) =>
      _dao.transaction(() async {
        if (await _dao.getActiveConnection(id) == null) {
          throw StateError('This share is no longer active.');
        }
        await _dao.updateConnection(
          id,
          PartnerConnectionsCompanion(
            scopePreset: Value(PartnerScopePreset.custom.storageKey),
          ),
        );
        await _applyFields(id, PartnerScopePreset.custom, fields);
        final titles = [
          for (final f in SharedScopeFields.all)
            if (fields.contains(f)) PartnerFieldInfo.all[f]!.title,
        ];
        await _audit(
          id,
          PartnerAuditEvents.scopeChange,
          'Shared fields: ${titles.isEmpty ? 'none' : titles.join(', ')}.',
        );
      });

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
    return _dao.transaction(() async {
      final at = now ?? DateTime.now();
      final active = await _dao.getActive();
      if (active == null ||
          active.expiresAt == null ||
          at.isBefore(active.expiresAt!)) {
        return <int>[];
      }
      await _dao.markExpired(active.id, at);
      await _audit(
        active.id,
        PartnerAuditEvents.expired,
        'Sharing as ${active.displayName} expired.',
      );
      return [active.id];
    });
  }

  /// Renews an expired (or active) grant with a new expiry. Re-shows the
  /// current scope in the audit line — consent is re-affirmed against the
  /// CURRENT scope, not the original one. No auto-renewal exists.
  Future<void> renew(int id, DateTime? newExpiry) async {
    await _dao.transaction(() async {
      final conn = await _dao.getConnection(id);
      if (conn == null || conn.revokedAt != null) {
        throw StateError('This share has been stopped.');
      }
      final active = await _dao.getActive();
      if ((active != null && active.id != id) ||
          await _dao.getActiveShare() != null) {
        throw StateError('Another share is already active.');
      }
      final fields = await enabledFields(id);
      final names = fields
          .map((f) => PartnerFieldInfo.all[f]?.title ?? f)
          .join(', ');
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

  /// One-tap "Stop sharing": immediate local effect.
  ///
  /// Stamps the row revoked, deletes the private key from secure storage
  /// (no key = no future sync session, even if the partner tries), clears
  /// any ephemeral pairing key, and audits. Honest limitation, also shown
  /// in the UI: this stops FUTURE updates — anything already shown on the
  /// partner's phone can't be taken back.
  Future<void> revokeConnection(int id) async {
    // Commit the end of consent before touching secure storage. Future
    // sessions must already be blocked if the device key store is offline.
    await _dao.transaction(() async {
      final conn = await _dao.getConnection(id);
      if (conn == null || conn.revokedAt != null) return;
      await _dao.revoke(id, DateTime.now());
      await _audit(
        id,
        PartnerAuditEvents.revoked,
        'Sharing as ${conn.displayName} stopped. Future updates blocked.',
      );
    });
    await _keys.delete(PartnerKeyStore.connectionKey(id));
    await _keys.delete(PartnerKeyStore.pairingKey());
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

  /// Read the current grant and scopes together and pin the verified device
  /// before writing any summary bytes. Revocation serializes with this write,
  /// so a late ACK cannot recreate a key belonging to a revoked grant.
  Future<PartnerSummary> prepareSnapshot({
    required int connectionId,
    required PartnerSummaryInput input,
    required String peerPublicKey,
    required List<int> ownerPrivateKey,
  }) => _dao.transaction(() async {
    final conn = await _dao.getActiveConnection(connectionId);
    if (conn == null) throw StateError('Sharing was stopped or expired.');
    if (conn.peerPublicKey != null && conn.peerPublicKey != peerPublicKey) {
      throw StateError(
        'This is a different device. Stop sharing and pair again to change devices.',
      );
    }
    final summary = buildPartnerSummary(
      input: input,
      enabledFields: await enabledFields(connectionId),
    ).withExpiry(conn.expiresAt);
    await _keys.write(
      PartnerKeyStore.connectionKey(connectionId),
      ownerPrivateKey,
    );
    await _dao.updateConnection(
      connectionId,
      PartnerConnectionsCompanion(peerPublicKey: Value(peerPublicKey)),
    );
    await _audit(
      connectionId,
      PartnerAuditEvents.summarySending,
      'Sending summary…',
    );
    return summary;
  });

  /// Repeat the consent check after encryption, immediately before the
  /// transport writes a frame. A scope reduction or expiry change while
  /// preparing the snapshot requires a fresh preview.
  Future<bool> authorizesSnapshot(
    int id,
    PartnerSummary summary,
    String peerKey,
  ) => _dao.transaction(() async {
    final grant = await _dao.getActiveConnection(id);
    if (grant == null ||
        grant.peerPublicKey != peerKey ||
        grant.expiresAt?.millisecondsSinceEpoch !=
            summary.expiresAt?.millisecondsSinceEpoch) {
      return false;
    }
    final enabled = await enabledFields(id);
    return enabled.containsAll(
      (summary.fields['fields'] as Map).keys.cast<String>(),
    );
  });

  // -- Partner side ----------------------------------------------------------

  /// Read the current recipient entry even when the dashboard is offstage.
  Future<ReceivedShare?> receivedShare() => _dao.getActiveShare();

  /// Save the receiver key before displaying their verbal confirmation
  /// code. If the first transfer is interrupted, the owner can retry with
  /// the same verified device. Keep just one unfinished session.
  Future<void> rememberIncomingPair(List<int> ownerKey, List<int> privateKey) =>
      _keys.write(PartnerKeyStore.incomingPairingKey(), [
        ...ownerKey,
        ...privateKey,
      ]);

  Future<List<int>?> pendingIncomingKey(String? ownerKey) async {
    final pending = await _keys.read(PartnerKeyStore.incomingPairingKey());
    if (pending == null || pending.length != 64) return null;
    if (ownerKey != null &&
        PairingCrypto.b64UrlEncode(pending.sublist(0, 32)) != ownerKey) {
      return null;
    }
    return pending.sublist(32);
  }

  /// A later snapshot replaces the same local row. Only an explicit removal
  /// permits pairing a different owner. ACK is sent after this commit.
  Future<int> saveReceivedShare({
    required String ownerDisplayName,
    required String ownerPublicKey,
    required String summaryJson,
    required DateTime? grantExpiresAt,
    required List<int> privateKey,
    required int? previousShareId,
  }) => _dao.transaction(() async {
    if (await _dao.getActive() != null) {
      throw StateError('Stop sharing your cycle before receiving a share.');
    }
    if (grantExpiresAt != null && !DateTime.now().isBefore(grantExpiresAt)) {
      throw StateError('This grant expired before the update was saved.');
    }
    final old = await _dao.getActiveShare();
    if (old?.id != previousShareId ||
        (old != null && old.ownerPublicKey != ownerPublicKey)) {
      throw StateError(
        'The pairing changed. Return to the shared cycle and try again.',
      );
    }
    final entry = ReceivedSharesCompanion.insert(
      ownerDisplayName: ownerDisplayName,
      ownerPublicKey: ownerPublicKey,
      summaryJson: Value(PartnerSummary.fromJson(summaryJson).toJson()),
      grantExpiresAt: Value(grantExpiresAt),
      receivedAt: Value(DateTime.now()),
    );
    final id = old?.id ?? await _dao.replaceActiveShare(entry);
    if (old != null) await _dao.updateShare(id, entry);
    await _keys.write(PartnerKeyStore.incomingKey(id), privateKey);
    await _keys.delete(PartnerKeyStore.incomingPairingKey());
    return id;
  });

  Future<void> forgetReceivedShare(int id) => _dao.transaction(() async {
    final current = await _dao.getActiveShare();
    if (current == null || current.id != id) return;
    await _keys.delete(PartnerKeyStore.incomingKey(id));
    await _keys.delete(PartnerKeyStore.incomingPairingKey());
    // Old app versions inserted one new row per transfer. Clear the
    // previous snapshots from the same owner as well.
    await _dao.deleteReceivedShares(current.ownerPublicKey);
  });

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
