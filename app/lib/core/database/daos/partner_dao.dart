import 'package:drift/drift.dart';

import '../../../features/mcp_bridge/data/tables/mcp_actions.dart';
import '../../../features/partner_mode/data/tables/partner_connections.dart';
import '../../../features/partner_mode/data/tables/shared_scopes.dart';
import '../app_database.dart';

/// Data access for [PartnerConnections], [SharedScopes] and [McpActions].
class PartnerDao {
  PartnerDao(this._db);

  final AppDatabase _db;

  // -- Connections --------------------------------------------------------

  /// Active (non-revoked) connections, newest first, as a live stream.
  Stream<List<PartnerConnection>> watchActive() {
    return (_db.select(_db.partnerConnections)
          ..where((c) => c.revokedAt.isNull())
          ..orderBy([
            (c) =>
                OrderingTerm(expression: c.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Future<int> createConnection(PartnerConnectionsCompanion entry) =>
      _db.into(_db.partnerConnections).insert(entry);

  /// Revocation is immediate and local: sets revokedAt, keeps the row for
  /// audit. Cascades to shared_scopes via the FK.
  Future<int> revoke(int id, DateTime revokedAt) {
    return (_db.update(_db.partnerConnections)..where((c) => c.id.equals(id)))
        .write(PartnerConnectionsCompanion(revokedAt: Value(revokedAt)));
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

  // -- Care-action audit log (append-only) ---------------------------------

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
