import 'package:drift/drift.dart';

import '../../../core/utils/date_utils.dart';
import '../app_database.dart';

/// Data access for [DailyLogs] and [Symptoms]. Plain Dart.
class DailyLogDao {
  DailyLogDao(this._db);

  final AppDatabase _db;
  Future<T> atomic<T>(Future<T> Function() operation) =>
      _db.transaction(operation);

  Future<DailyLog?> getByDate(DateTime date) {
    final d = normalizeDate(date);
    return (_db.select(
      _db.dailyLogs,
    )..where((l) => l.date.equals(d))).getSingleOrNull();
  }

  Stream<DailyLog?> watchByDate(DateTime date) {
    final d = normalizeDate(date);
    return (_db.select(
      _db.dailyLogs,
    )..where((l) => l.date.equals(d))).watchSingleOrNull();
  }

  /// Every daily log, live — used by the on-device Cycle Echo engine.
  Stream<List<DailyLog>> watchAll() => (_db.select(
    _db.dailyLogs,
  )..orderBy([(l) => OrderingTerm(expression: l.date)])).watch();

  /// Insert or update the log for its date (date column is unique).
  ///
  /// The conflict target is explicit: drift's [insertOnConflictUpdate]
  /// defaults to the primary key, which would turn a duplicate *date* into
  /// a UNIQUE-constraint crash instead of an update.
  Future<int> upsert(DailyLogsCompanion entry) {
    return _db
        .into(_db.dailyLogs)
        .insert(
          entry,
          onConflict: DoUpdate((_) => entry, target: [_db.dailyLogs.date]),
        );
  }

  Future<bool> replace(DailyLogsCompanion entry) =>
      _db.update(_db.dailyLogs).replace(entry);

  // -- Symptoms -----------------------------------------------------------

  Stream<List<Symptom>> watchSymptoms(int dailyLogId) {
    return (_db.select(_db.symptoms)
          ..where((s) => s.dailyLogId.equals(dailyLogId))
          ..orderBy([(s) => OrderingTerm(expression: s.symptomType)]))
        .watch();
  }

  Future<List<Symptom>> getSymptoms(int dailyLogId) {
    return (_db.select(
      _db.symptoms,
    )..where((s) => s.dailyLogId.equals(dailyLogId))).get();
  }

  /// Every symptom row across all daily logs — used for aggregate
  /// pattern stats on the Insights screen.
  Future<List<Symptom>> getAllSymptoms() {
    return _db.select(_db.symptoms).get();
  }

  /// Every symptom row, live — Cycle Echo needs severity-free field names.
  Stream<List<Symptom>> watchAllSymptoms() => _db.select(_db.symptoms).watch();

  /// Insert or update severity for a (log, symptom) pair.
  ///
  /// Explicit conflict target on the (log, symptom) unique pair — the
  /// default PK target would crash on duplicates instead of updating.
  Future<int> upsertSymptom(SymptomsCompanion entry) {
    return _db
        .into(_db.symptoms)
        .insert(
          entry,
          onConflict: DoUpdate(
            (_) => entry,
            target: [_db.symptoms.dailyLogId, _db.symptoms.symptomType],
          ),
        );
  }

  Future<int> removeSymptom(int dailyLogId, String symptomType) {
    return (_db.delete(_db.symptoms)..where(
          (s) =>
              s.dailyLogId.equals(dailyLogId) &
              s.symptomType.equals(symptomType),
        ))
        .go();
  }
}
