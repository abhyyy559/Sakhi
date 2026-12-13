import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/daily_log_dao.dart';
import '../../../../core/database/database_provider.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/utils/clock.dart';

part 'daily_log_repository.g.dart';

@riverpod
DailyLogRepository dailyLogRepository(Ref ref) {
  return DailyLogRepository(
    ref.watch(appDatabaseProvider).dailyLogDao,
    clock: () => ref.read(nowProvider),
  );
}

/// The log for [date] (pass a normalized date — see [normalizeDate]),
/// as a live stream. Null when nothing logged that day.
///
/// Manual [StreamProvider] — see note in cycle_repository.dart about
/// riverpod_generator 4.x vs drift DataClass types.
final dailyLogStreamProvider = StreamProvider.family<DailyLog?, DateTime>((
  ref,
  date,
) {
  return ref
      .watch(appDatabaseProvider)
      .dailyLogDao
      .watchByDate(normalizeDate(date));
});

/// Symptoms for a daily log, as a live stream.
final symptomsStreamProvider = StreamProvider.family<List<Symptom>, int>((
  ref,
  dailyLogId,
) {
  return ref.watch(appDatabaseProvider).dailyLogDao.watchSymptoms(dailyLogId);
});

class DailyLogRepository {
  DailyLogRepository(this._dao, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  DateTime _writableDay(DateTime date) {
    final day = normalizeDate(date);
    if (day.isAfter(normalizeDate(_clock()))) {
      throw ArgumentError('A check-in cannot be in the future.');
    }
    return day;
  }

  final DailyLogDao _dao;

  Stream<DailyLog?> watchLogForDate(DateTime date) =>
      _dao.watchByDate(normalizeDate(date));

  Future<DailyLog?> getLogForDate(DateTime date) =>
      _dao.getByDate(normalizeDate(date));

  Future<({DailyLog? log, List<Symptom> symptoms})> readEntry(DateTime date) =>
      _dao.transaction(() async {
        final log = await getLogForDate(date);
        final symptoms = log == null
            ? <Symptom>[]
            : await getSymptomsForLog(log.id);
        return (log: log, symptoms: symptoms);
      });

  /// Returns the log for [date], creating an empty one if needed.
  Future<DailyLog> ensureLogForDate(DateTime date) async {
    final d = _writableDay(date);
    final existing = await _dao.getByDate(d);
    if (existing != null) return existing;
    await _dao.upsert(DailyLogsCompanion.insert(date: d));
    return (await _dao.getByDate(d))!;
  }

  /// Creates or replaces the log values for [date].
  ///
  /// The screen loads the existing values before saving, so a null here means
  /// "the user cleared this field" — it must be persisted as null, not silently
  /// treated as "leave untouched" (that made notes/mood impossible to erase).
  Future<DailyLog> upsertLog(
    DateTime date, {
    int? mood,
    int? energy,
    double? sleepHours,
    String? notes,
    bool clearNotes = false,
    Map<String, int>? symptoms,
  }) async {
    final day = _writableDay(date);
    if ((mood != null && (mood < 1 || mood > 5)) ||
        (energy != null && (energy < 1 || energy > 5)) ||
        (sleepHours != null &&
            (!sleepHours.isFinite || sleepHours < 0 || sleepHours > 24))) {
      throw ArgumentError('Invalid check-in values.');
    }
    final selected = symptoms == null ? null : Map<String, int>.of(symptoms);
    // Commit the fields and all selected symptoms together. Optional symptoms
    // retain the field-only contract of existing callers.
    return _dao.transaction(() async {
      await _dao.upsert(
        DailyLogsCompanion.insert(
          date: day,
          mood: Value(mood),
          energy: Value(energy),
          sleepHours: Value(sleepHours),
          notes: Value(clearNotes ? null : notes),
          updatedAt: Value(DateTime.now()),
        ),
      );
      final log = (await _dao.getByDate(day))!;
      if (selected != null) {
        if (selected.entries.any(
          (e) => e.key.trim().isEmpty || e.value < 1 || e.value > 4,
        )) {
          throw ArgumentError('Invalid symptom or severity.');
        }
        final existing = await _dao.getSymptoms(log.id);
        for (final symptom in existing) {
          final severity = selected.remove(symptom.symptomType);
          if (severity == null) {
            await removeSymptom(log.id, symptom.symptomType);
          } else if (severity != symptom.severity) {
            await addSymptom(log.id, symptom.symptomType, severity);
          }
        }
        for (final item in selected.entries) {
          await addSymptom(log.id, item.key, item.value);
        }
      }
      return log;
    });
  }

  Stream<List<Symptom>> watchSymptomsForLog(int dailyLogId) =>
      _dao.watchSymptoms(dailyLogId);

  Future<List<Symptom>> getSymptomsForLog(int dailyLogId) =>
      _dao.getSymptoms(dailyLogId);

  /// Adds (or updates the severity of) a symptom on a log.
  /// [severity]: 1 = mild … 4 = severe.
  Future<void> addSymptom(int dailyLogId, String symptomType, int severity) {
    return _dao.upsertSymptom(
      SymptomsCompanion.insert(
        dailyLogId: dailyLogId,
        symptomType: symptomType,
        severity: Value(severity),
      ),
    );
  }

  Future<void> removeSymptom(int dailyLogId, String symptomType) =>
      _dao.removeSymptom(dailyLogId, symptomType);

  /// Toggles a symptom chip: adds at [severity] when absent, removes when
  /// present.
  Future<void> toggleSymptom(
    int dailyLogId,
    String symptomType,
    int severity,
  ) async {
    final existing = await _dao.getSymptoms(dailyLogId);
    final present = existing
        .where((s) => s.symptomType == symptomType)
        .isNotEmpty;
    if (present) {
      await removeSymptom(dailyLogId, symptomType);
    } else {
      await addSymptom(dailyLogId, symptomType, severity);
    }
  }
}
