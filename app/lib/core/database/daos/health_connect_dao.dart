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
        inserted += await _insertIfNew(record);
      }
    });
    return inserted;
  }

  Future<int> _insertIfNew(HealthConnectRecordsCompanion record) async {
    final inserted = await _db
        .into(_db.healthConnectRecords)
        .insertReturningOrNull(record, mode: InsertMode.insertOrIgnore);
    return inserted == null ? 0 : 1;
  }

  /// Apply a successful provider snapshot atomically. A source may correct
  /// a value or delete a record between foreground reads. Rows outside the
  /// queried interval remain historical data.
  ///
  /// A null result means the Android health plugin returned an ambiguous
  /// empty list for an interval with cached records. Its native reader also
  /// returns [] on platform failure. Preserve those values as stale.
  Future<int?> reconcileWindow(
    String type,
    DateTime start,
    DateTime end,
    List<HealthConnectRecordsCompanion> records,
  ) => _db.transaction(() async {
    final stored =
        await (_db.select(_db.healthConnectRecords)..where(
              (r) =>
                  r.dataType.equals(type) &
                  r.startTimeUtcMs.isBiggerOrEqualValue(
                    start.millisecondsSinceEpoch,
                  ) &
                  r.endTimeUtcMs.isSmallerOrEqualValue(
                    end.millisecondsSinceEpoch,
                  ),
            ))
            .get();
    if (records.isEmpty && stored.isNotEmpty) return null;
    final existing = {
      for (final row in stored)
        (row.sourcePackage, row.startTimeUtcMs, row.endTimeUtcMs): row,
    };
    final incoming = {
      for (final record in records)
        (
          record.sourcePackage.value,
          record.startTimeUtcMs.value,
          record.endTimeUtcMs.value,
        ): record,
    };
    var changed = 0;
    for (final entry in incoming.entries) {
      final previous = existing.remove(entry.key);
      final record = entry.value;
      if (previous == null) {
        changed += await _insertIfNew(record);
      } else if (previous.value != record.value.value ||
          previous.unit != record.unit.value ||
          (record.sourceAppName.present &&
              previous.sourceAppName != record.sourceAppName.value)) {
        changed += await (_db.update(
          _db.healthConnectRecords,
        )..where((r) => r.id.equals(previous.id))).write(record);
      }
    }
    for (final obsolete in existing.values) {
      await (_db.delete(
        _db.healthConnectRecords,
      )..where((r) => r.id.equals(obsolete.id))).go();
    }
    return changed;
  });

  /// Assign each whole source record to one local calendar day. Sleep
  /// belongs to its waking day; activity entries use the day they started.
  Future<List<HealthConnectRecord>> recordsForDay(
    String dataType,
    DateTime day, {
    bool byEnd = false,
  }) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    final startMs = start.toUtc().millisecondsSinceEpoch;
    final endMs = end.toUtc().millisecondsSinceEpoch;
    return (_db.select(_db.healthConnectRecords)
          ..where((r) {
            final time = byEnd ? r.endTimeUtcMs : r.startTimeUtcMs;
            return r.dataType.equals(dataType) &
                time.isBiggerOrEqualValue(startMs) &
                time.isSmallerThanValue(endMs);
          })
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
