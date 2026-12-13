import 'package:drift/drift.dart';

import '../../features/cycle_tracking/data/tables/cycles.dart';
import '../../features/cycle_tracking/data/tables/daily_logs.dart';
import '../../features/cycle_tracking/data/tables/symptoms.dart';
import '../../features/health_connect/data/tables/health_connect_records.dart';
import '../../features/mcp_bridge/data/tables/mcp_actions.dart';
import '../../features/partner_mode/data/tables/partner_audit_log.dart';
import '../../features/partner_mode/data/tables/partner_connections.dart';
import '../../features/partner_mode/data/tables/received_shares.dart';
import '../../features/partner_mode/data/tables/shared_scopes.dart';
import 'daos/cycle_dao.dart';
import 'daos/daily_log_dao.dart';
import 'daos/health_connect_dao.dart';
import 'daos/partner_dao.dart';

part 'app_database.g.dart';

/// Sakhi's local-first database. Nine tables, zero network calls.
///
/// Encryption: the file is opened via [openEncryptedDatabase]
/// (see `encrypted_database.dart`): SQLCipher v4-compatible encryption
/// (SQLite3MultipleCiphers) with a per-install 256-bit key from secure
/// storage. The bundled SQLite is verified cipher-capable on every open —
/// the app fails closed rather than writing plaintext.
///
/// Derived data (cycle phase, partner "weather" copy) is NEVER stored —
/// it is recomputed at read/render time so consent revocation takes
/// effect instantly.
@DriftDatabase(
  tables: [
    Cycles,
    DailyLogs,
    Symptoms,
    PartnerConnections,
    SharedScopes,
    PartnerAuditLog,
    ReceivedShares,
    McpActions,
    HealthConnectRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  // Drift defers stopping a query stream by one event-loop tick via
  // `Timer.run`. Widget tests that assert no timers remain after the tree is
  // disposed (the screenshot goldens) trip "A Timer is still pending even
  // after the widget tree was disposed" when a Riverpod StreamProvider is
  // torn down. Closing query streams synchronously removes that timer with
  // no change to rendered output — drift documents this flag for exactly
  // this scenario. Connections that are already a DatabaseConnection (the
  // production delayed/encrypted path) are passed through untouched.
  AppDatabase(QueryExecutor executor)
    : super(
        executor is DatabaseConnection
            ? executor
            : DatabaseConnection(executor, closeStreamsSynchronously: true),
      );

  // Provider disposal and a confirmed erase can both request shutdown.
  // Both callers must wait on the same close before removing SQLite files.
  Future<void>? _closing;
  @override
  Future<void> close() => _closing ??= super.close();

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      // NOTE: drift has no `customIndexes` API — the four indexes from
      // docs/drift-schema.md are created explicitly here so a missing
      // index can never silently pass review.
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_daily_logs_date '
        'ON daily_logs (date);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_symptoms_log '
        'ON symptoms (daily_log_id);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_scopes_conn '
        'ON shared_scopes (connection_id);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_actions_conn '
        'ON mcp_actions (connection_id);',
      );
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // Every schema change gets an explicit step here — never a
      // destructive recreate of health data.
      if (from < 2) {
        // Partner mode consent model: new columns on partner_connections.
        await m.alterTable(
          TableMigration(
            partnerConnections,
            newColumns: [
              partnerConnections.displayName,
              partnerConnections.scopePreset,
              partnerConnections.expiresAt,
              partnerConnections.status,
              partnerConnections.peerPublicKey,
              partnerConnections.lastSyncedAt,
              partnerConnections.lastSummaryHash,
            ],
          ),
        );
        // Audit log + partner-side received shares.
        await m.createTable(partnerAuditLog);
        await m.createTable(receivedShares);
        // v1 seeded 'phase', 'symptoms', 'mood_energy' scope rows. Those
        // were never shareable under the safety model — drop them so no
        // legacy row can ever enable raw health data sharing.
        await customStatement(
          "DELETE FROM shared_scopes WHERE field_name NOT IN "
          "('period_dates', 'fertile_window', 'ovulation_day', "
          "'pms_window', 'next_period_eta')",
        );
        // v1 databases predate the explicit indexes created in onCreate —
        // upgraded installs must get them too, or query plans diverge
        // between fresh and upgraded devices.
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_daily_logs_date '
          'ON daily_logs (date);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_symptoms_log '
          'ON symptoms (daily_log_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_scopes_conn '
          'ON shared_scopes (connection_id);',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_actions_conn '
          'ON mcp_actions (connection_id);',
        );
      }
      if (from < 3) {
        // Health Connect (Android) read-only cache: steps, sleep,
        // hydration, exercise as display-only context. Fresh installs get
        // it from onCreate/createAll; upgraded installs get it here.
        await m.createTable(healthConnectRecords);
      }
    },
  );

  // DAOs — the only way repositories touch tables.
  late final cycleDao = CycleDao(this);
  late final dailyLogDao = DailyLogDao(this);
  late final healthConnectDao = HealthConnectDao(this);
  late final partnerDao = PartnerDao(this);
}
