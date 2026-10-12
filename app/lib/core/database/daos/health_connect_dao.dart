import 'package:drift/drift.dart';

import '../../../features/health_connect/data/tables/health_connect_records.dart';
import '../app_database.dart';

/// Data access for [HealthConnectRecords]. Plain Dart.
///
/// All writes go through [upsertAll], which relies on the table's unique key
/// (data_type, source_package, start_time, end_time): re-importing the same
/// records is a no-op, so foreground reconciliation can run as often as it
/// likes without ever creating duplicates.
class HealthConnectDao {
  HealthConnectDao(this._db);

  final AppDatabase _db;

  /// Insert imported records, silently ignoring exact duplicates.
  ///
  /// Returns the number of rows actually inserted.
  Future<int> upsertAll(List<HealthConnectRecordsCompanion> records) async {
    if (records.isEmpty) return 0;
    var inserted = 0;
    await _db.transaction(() async {
      for (final record in records) {
        await _db
            .into(_db.healthConnectRecords)
            .insert(record, mode: InsertMode.insertOrIgnore);
        // last_insert_rowid() goes stale on ignored inserts — changes()
        // is the honest count.
        final changes = await _db
            .customSelect('SELECT changes() AS c')
            .getSingle();
        inserted += changes.read<int>('c');
      }
    });
    return inserted;
  }

  /// Rows of [dataType] overlapping [day] (local calendar day).
  Future<List<HealthConnectRecord>> recordsForDay(
    String dataType,
    DateTime day,
  ) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final startMs = start.toUtc().millisecondsSinceEpoch;
    final endMs = end.toUtc().millisecondsSinceEpoch;
    return (_db.select(_db.healthConnectRecords)
          ..where(
            (r) =>
                r.dataType.equals(dataType) &
                r.startTimeUtcMs.isSmallerThanValue(endMs) &
                r.endTimeUtcMs.isBiggerThanValue(startMs),
          )
          ..orderBy([(r) => OrderingTerm(expression: r.startTimeUtcMs)]))
        .get();
  }

  /// Total row count — used by tests and the disconnect flow.
  Future<int> countAll() async {
    final row = await _db
        .customSelect('SELECT COUNT(*) AS c FROM health_connect_records')
        .getSingle();
    return row.read<int>('c');
  }

  /// Remove every imported row (user taps "Disconnect" in Settings).
  Future<int> clearAll() => _db.delete(_db.healthConnectRecords).go();
}
