import 'dart:async';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';

/// Regression tests for the P0 upsert crash: saving a daily log twice for
/// the same date (double-tap, concurrent saves) used to throw a
/// UNIQUE-constraint error because drift's default conflict target is the
/// primary key, not the unique date column. Same story for symptoms.
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    // Mirror the app's open path: foreign keys are enforced via PRAGMA.
    await db.customStatement('PRAGMA foreign_keys = ON;');
    addTearDown(db.close);
  });

  DailyLogsCompanion logOn(DateTime date, {int? mood}) =>
      DailyLogsCompanion.insert(date: date, mood: Value(mood));

  test('double save for the same date converges instead of crashing', () async {
    final date = DateTime(2026, 9, 27);
    await db.dailyLogDao.upsert(logOn(date, mood: 2));
    // Second save for the same day — e.g. a double-tap or a concurrent
    // write racing the first.
    await db.dailyLogDao.upsert(logOn(date, mood: 4));

    final logs = await db.dailyLogDao.watchByDate(date).first;
    expect(logs, isNotNull);
    expect(logs!.mood, 4);
  });

  test('repository save can clear notes, mood, energy and sleep', () async {
    // The screen loads existing values into its form, so a second save with
    // empty fields means "erase", not "leave untouched". Sensitive notes in
    // particular must be removable.
    final repo = DailyLogRepository(db.dailyLogDao);
    final date = DateTime(2026, 9, 27);
    await repo.upsertLog(
      date,
      mood: 3,
      energy: 2,
      sleepHours: 7.5,
      notes: 'private note',
    );
    await repo.upsertLog(date, clearNotes: true);

    final log = await repo.getLogForDate(date);
    expect(log, isNotNull);
    expect(log!.notes == null, isTrue);
    expect(log.mood == null, isTrue);
    expect(log.energy == null, isTrue);
    expect(log.sleepHours == null, isTrue);
  });

  test('future check-ins cannot create a row', () async {
    final repo = DailyLogRepository(
      db.dailyLogDao,
      clock: () => DateTime(2026, 11, 30),
    );
    final future = DateTime(2026, 12, 17);
    await expectLater(
      repo.upsertLog(future, mood: 4, notes: 'planned check-in'),
      throwsArgumentError,
    );
    expect(await repo.getLogForDate(future), isNull);
  });

  test('a failed symptom save rolls back the entire check-in', () async {
    final repo = DailyLogRepository(db.dailyLogDao);
    final day = DateTime(2026, 2, 12);
    final log = await repo.upsertLog(day, mood: 2, symptoms: {'cramps': 2});
    await db.customStatement("""
      CREATE TRIGGER fail_symptom BEFORE INSERT ON symptoms
      BEGIN SELECT RAISE(ABORT, 'simulated write failure'); END;
    """);

    await expectLater(
      repo.upsertLog(day, mood: 5, symptoms: {'fatigue': 3}),
      throwsA(anything),
    );
    expect((await repo.getLogForDate(day))?.mood, 2);
    final symptoms = await repo.getSymptomsForLog(log.id);
    expect(symptoms.single.symptomType, 'cramps');
    expect(symptoms.single.severity, 2);
  });

  test(
    'historical symptom counts update live and exclude planned days',
    () async {
      final repo = DailyLogRepository(db.dailyLogDao);
      final now = DateTime(2026, 2, 12, 12);
      await repo.upsertLog(DateTime(2026, 2, 13), symptoms: {'future': 1});
      final counts = StreamIterator(
        db.dailyLogDao.watchSymptomCountsThrough(now),
      );
      addTearDown(counts.cancel);
      expect(await counts.moveNext(), true);
      expect(counts.current, isEmpty);

      await repo.upsertLog(now, symptoms: {'cramps': 2});
      expect(await counts.moveNext(), true);
      expect(counts.current, {'cramps': 1});

      await repo.upsertLog(now, symptoms: {});
      expect(await counts.moveNext(), true);
      expect(counts.current, isEmpty);
    },
  );

  test('duplicate symptom upsert updates instead of crashing', () async {
    final date = DateTime(2026, 9, 27);
    final logId = await db.dailyLogDao.upsert(logOn(date));

    SymptomsCompanion symptom(int severity) => SymptomsCompanion.insert(
      dailyLogId: logId,
      symptomType: 'cramps',
      severity: Value(severity),
    );

    await db.dailyLogDao.upsertSymptom(symptom(2));
    await db.dailyLogDao.upsertSymptom(symptom(5));

    final symptoms = await db.dailyLogDao.getSymptoms(logId);
    expect(symptoms, hasLength(1));
    expect(symptoms.single.severity, 5);
  });

  test('deleting a daily log cascades to its symptoms', () async {
    final date = DateTime(2026, 9, 27);
    final logId = await db.dailyLogDao.upsert(logOn(date));
    await db.dailyLogDao.upsertSymptom(
      SymptomsCompanion.insert(dailyLogId: logId, symptomType: 'cramps'),
    );

    await (db.delete(db.dailyLogs)..where((l) => l.id.equals(logId))).go();

    expect(await db.dailyLogDao.getSymptoms(logId), isEmpty);
  });
}
