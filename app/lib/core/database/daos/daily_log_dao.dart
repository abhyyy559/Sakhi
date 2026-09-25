import 'package:drift/drift.dart';

import '../../../core/utils/date_utils.dart';
import '../app_database.dart';

/// Data access for [DailyLogs] and [Symptoms]. Plain Dart.
class DailyLogDao {
  DailyLogDao(this._db);

  final AppDatabase _db;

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

  /// Insert or update the log for its date (date column is unique).
  Future<int> upsert(DailyLogsCompanion entry) {
    return _db.into(_db.dailyLogs).insertOnConflictUpdate(entry);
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

  /// Insert or update severity for a (log, symptom) pair.
  Future<int> upsertSymptom(SymptomsCompanion entry) {
    return _db.into(_db.symptoms).insertOnConflictUpdate(entry);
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
