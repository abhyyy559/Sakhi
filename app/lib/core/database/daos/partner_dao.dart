import 'package:drift/drift.dart';

import '../../../features/mcp_bridge/data/tables/mcp_actions.dart';
import '../../../features/partner_mode/data/tables/partner_audit_log.dart';
import '../../../features/partner_mode/data/tables/partner_connections.dart';
import '../../../features/partner_mode/data/tables/received_shares.dart';
import '../../../features/partner_mode/data/tables/shared_scopes.dart';
import '../app_database.dart';

/// Data access for [PartnerConnections], [SharedScopes], [PartnerAuditLog]
/// and [ReceivedShares] (plus the legacy [McpActions] care-action log).
class PartnerDao {
  PartnerDao(this._db);

  final AppDatabase _db;

  /// Runs [action] in a single database transaction. Multi-step consent
  /// writes (grant, scope change, renew, revoke, sync bookkeeping, share
  /// replacement) must go through this so a crash mid-sequence can never
  /// leave consent half-applied — e.g. an ended share with no replacement
  /// inserted, or a grant row with no scope rows.
  Future<T> transaction<T>(Future<T> Function() action) =>
      _db.transaction(action);

  // -- Connections --------------------------------------------------------

  /// Active (non-revoked, non-expired-status) connections, newest first.
  Stream<List<PartnerConnection>> watchActive() {
    return (_db.select(_db.partnerConnections)
          ..where((c) => c.revokedAt.isNull() & c.status.equals('active'))
          ..orderBy([
            (c) =>
                OrderingTerm(expression: c.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Stream<PartnerConnection?> watchLatestConnection() {
    return (_db.select(_db.partnerConnections)
          ..orderBy([(c) => OrderingTerm.desc(c.id)])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<PartnerConnection?> getActive() async {
    final rows =
        await (_db.select(_db.partnerConnections)
              ..where((c) => c.revokedAt.isNull() & c.status.equals('active'))
              ..orderBy([
                (c) => OrderingTerm(
                  expression: c.createdAt,
                  mode: OrderingMode.desc,
                ),
              ])
              ..limit(1))
            .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<PartnerConnection?> getConnection(int id) {
    return (_db.select(
      _db.partnerConnections,
    )..where((c) => c.id.equals(id))).getSingleOrNull();
  }

  /// A connection that is STILL authorized right now: not revoked, status
  /// active, and not past its expiry. Pairing/sending must use this rather
  /// than [getConnection] so consent changes can never be ignored.
  Future<PartnerConnection?> getActiveConnection(int id, {DateTime? now}) {
    return (_db.select(_db.partnerConnections)
          ..where(
            (c) =>
                c.id.equals(id) &
                c.revokedAt.isNull() &
                c.status.equals('active') &
                (c.expiresAt.isNull() |
                    c.expiresAt.isBiggerThanValue(now ?? DateTime.now())),
          )
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> createConnection(PartnerConnectionsCompanion entry) =>
      _db.into(_db.partnerConnections).insert(entry);

  Future<int> updateConnection(int id, PartnerConnectionsCompanion entry) {
    return (_db.update(
      _db.partnerConnections,
    )..where((c) => c.id.equals(id))).write(entry);
  }

  /// Revocation is immediate and local: sets revokedAt + status, keeps the
  /// row for audit. Cascades to shared_scopes via the FK.
  Future<int> revoke(int id, DateTime revokedAt) {
    return (_db.update(
      _db.partnerConnections,
    )..where((c) => c.id.equals(id))).write(
      PartnerConnectionsCompanion(
        revokedAt: Value(revokedAt),
        status: const Value('revoked'),
      ),
    );
  }

  /// Marks a past-expiry connection. Sharing stops; the row stays for the
  /// audit trail and for one-tap renewal.
  Future<int> markExpired(int id, DateTime now) {
    return (_db.update(_db.partnerConnections)..where((c) => c.id.equals(id)))
        .write(PartnerConnectionsCompanion(status: const Value('expired')));
  }

  Future<int> deleteConnection(int id) {
    return (_db.delete(
      _db.partnerConnections,
    )..where((c) => c.id.equals(id))).go();
  }

  // -- Consent scopes -----------------------------------------------------

  Future<List<SharedScope>> getScopes(int connectionId) {
    return (_db.select(
      _db.sharedScopes,
    )..where((s) => s.connectionId.equals(connectionId))).get();
  }

  Stream<List<SharedScope>> watchScopes(int connectionId) {
    return (_db.select(
      _db.sharedScopes,
    )..where((s) => s.connectionId.equals(connectionId))).watch();
  }

  /// Seeds one row per canonical field, ALL disabled. Idempotent — skips
  /// fields that already have a row (never overwrites user consent).
  Future<void> seedScopes(int connectionId) async {
    final existing = (await getScopes(connectionId))
        .map((s) => s.fieldName)
        .toSet();
    for (final name in SharedScopeFields.all) {
      if (!existing.contains(name)) {
        await _db
            .into(_db.sharedScopes)
            .insert(
              SharedScopesCompanion.insert(
                connectionId: connectionId,
                fieldName: name,
              ),
            );
      }
    }
  }

  Future<int> setScope(int connectionId, String fieldName, bool enabled) {
    return (_db.update(_db.sharedScopes)..where(
          (s) =>
              s.connectionId.equals(connectionId) &
              s.fieldName.equals(fieldName),
        ))
        .write(SharedScopesCompanion(isEnabled: Value(enabled)));
  }

  /// Applies a preset: enables exactly the preset's fields, disables the
  /// rest. Never touches unknown field names.
  Future<void> applyPreset(int connectionId, List<String> enabledFields) async {
    for (final name in SharedScopeFields.all) {
      await setScope(connectionId, name, enabledFields.contains(name));
    }
  }

  // -- Audit log (append-only) --------------------------------------------

  Future<int> logAudit(PartnerAuditLogCompanion entry) =>
      _db.into(_db.partnerAuditLog).insert(entry);

  Stream<List<PartnerAuditLogData>> watchAudit({int? connectionId}) {
    final query = _db.select(_db.partnerAuditLog)
      ..orderBy([
        (a) => OrderingTerm(expression: a.createdAt, mode: OrderingMode.desc),
      ]);
    if (connectionId != null) {
      query.where((a) => a.connectionId.equals(connectionId));
    }
    return query.watch();
  }

  Future<List<PartnerAuditLogData>> getAudit({int? connectionId}) {
    final query = _db.select(_db.partnerAuditLog)
      ..orderBy([
        (a) => OrderingTerm(expression: a.createdAt, mode: OrderingMode.desc),
      ]);
    if (connectionId != null) {
      query.where((a) => a.connectionId.equals(connectionId));
    }
    return query.get();
  }

  // -- Received shares (partner side) -------------------------------------

  Stream<ReceivedShare?> watchActiveShare() {
    return (_db.select(_db.receivedShares)
          ..where((s) => s.endedAt.isNull())
          ..orderBy([
            (s) =>
                OrderingTerm(expression: s.receivedAt, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<ReceivedShare?> getActiveShare() {
    return (_db.select(_db.receivedShares)
          ..where((s) => s.endedAt.isNull())
          ..orderBy([
            (s) =>
                OrderingTerm(expression: s.receivedAt, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// One active share at a time: ends any existing share before inserting.
  /// Atomic: ending the old share and inserting the new one are one
  /// transaction, so a crash can't leave the partner with no active share.
  Future<int> replaceActiveShare(ReceivedSharesCompanion entry) {
    return _db.transaction(() async {
      await (_db.update(_db.receivedShares)..where((s) => s.endedAt.isNull()))
          .write(ReceivedSharesCompanion(endedAt: Value(DateTime.now())));
      return _db.into(_db.receivedShares).insert(entry);
    });
  }

  Future<int> updateShare(int id, ReceivedSharesCompanion entry) {
    return (_db.update(
      _db.receivedShares,
    )..where((s) => s.id.equals(id))).write(entry);
  }

  Future<int> deleteReceivedShares(String ownerPublicKey) {
    return (_db.delete(
      _db.receivedShares,
    )..where((s) => s.ownerPublicKey.equals(ownerPublicKey))).go();
  }

  // -- Care-action audit log (append-only, legacy mcp_bridge) -------------

  /// Appends a care-action row. History is never rewritten — retries and
  /// status changes are NEW rows.
  Future<int> logAction(McpActionsCompanion entry) =>
      _db.into(_db.mcpActions).insert(entry);

  Stream<List<McpAction>> watchActions({int? connectionId, int limit = 50}) {
    final query = _db.select(_db.mcpActions)
      ..orderBy([
        (a) => OrderingTerm(expression: a.createdAt, mode: OrderingMode.desc),
      ])
      ..limit(limit);
    if (connectionId != null) {
      query.where((a) => a.connectionId.equals(connectionId));
    }
    return query.watch();
  }
}
