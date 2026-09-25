import 'package:drift/drift.dart';

import '../../features/cycle_tracking/data/tables/cycles.dart';
import '../../features/cycle_tracking/data/tables/daily_logs.dart';
import '../../features/cycle_tracking/data/tables/symptoms.dart';
import '../../features/mcp_bridge/data/tables/mcp_actions.dart';
import '../../features/partner_mode/data/tables/partner_connections.dart';
import '../../features/partner_mode/data/tables/shared_scopes.dart';
import 'daos/cycle_dao.dart';
import 'daos/daily_log_dao.dart';
import 'daos/partner_dao.dart';

part 'app_database.g.dart';

/// Sakhi's local-first database. Six tables, zero network calls.
///
/// Encryption: the file is opened via [openEncryptedDatabase]
/// (see `encrypted_database.dart`). MVP preview runs on stock sqlite;
/// SQLCipher replaces it before any store submission — the key plumbing
/// is already in place.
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
    McpActions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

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
      // v1 is the first schema. Every later change gets an explicit
      // migration step here — never a destructive recreate of health data.
    },
  );

  // DAOs — the only way repositories touch tables.
  late final cycleDao = CycleDao(this);
  late final dailyLogDao = DailyLogDao(this);
  late final partnerDao = PartnerDao(this);
}
