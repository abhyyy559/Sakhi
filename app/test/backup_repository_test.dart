import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/backup/data/backup_repository.dart';
import 'package:sakhi/features/backup/domain/backup_payload.dart';

void main() {
  late AppDatabase db;
  late BackupRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = BackupRepository(db);
    addTearDown(db.close);
  });

  DateTime day(int month, int dayOfMonth) => DateTime(2026, month, dayOfMonth);

  Future<void> seed(AppDatabase target) async {
    await target.cycleDao.insert(
      CyclesCompanion.insert(
        startDate: day(10, 1),
        endDate: Value(day(10, 5)),
        flowIntensity: const Value(2),
        notes: const Value('first'),
      ),
    );
    await target.cycleDao.insert(CyclesCompanion.insert(startDate: day(11, 1)));
    await target.dailyLogDao.upsert(
      DailyLogsCompanion.insert(
        date: day(10, 2),
        mood: const Value(4),
        energy: const Value(3),
        sleepHours: const Value(7.5),
        notes: const Value('slept well'),
      ),
    );
    final log = await target.dailyLogDao.getByDate(day(10, 2));
    await target.dailyLogDao.upsertSymptom(
      SymptomsCompanion.insert(
        dailyLogId: log!.id,
        symptomType: 'cramps',
        severity: const Value(2),
      ),
    );
    await target.dailyLogDao.upsertSymptom(
      SymptomsCompanion.insert(dailyLogId: log.id, symptomType: 'headache'),
    );
  }

  test('a backup restores every row into an empty install', () async {
    await seed(db);
    final payload = await repo.exportPayload();
    expect(payload.cycles.length, 2);
    expect(payload.days.length, 1);
    expect(payload.symptomCount, 2);

    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    final result = await BackupRepository(fresh)
        .importPayload(payload, mode: BackupImportMode.merge);

    expect(result.cycles, 2);
    expect(result.days, 1);
    expect(result.symptoms, 2);
    final cycles = await fresh.cycleDao.getAll();
    expect(cycles.length, 2);
    final restored = await fresh.dailyLogDao.getByDate(day(10, 2));
    expect(restored!.mood, 4);
    expect(restored.energy, 3);
    expect(restored.sleepHours, 7.5);
    expect(restored.notes, 'slept well');
    final symptoms = await fresh.dailyLogDao.getSymptoms(restored.id);
    expect(
      symptoms.map((s) => s.symptomType),
      containsAll(['cramps', 'headache']),
    );
  });

  test('merge keeps existing entries and does not duplicate', () async {
    await seed(db);
    final payload = await repo.exportPayload();

    // User changed their mood after the backup was made.
    final log = await db.dailyLogDao.getByDate(day(10, 2));
    await db.dailyLogDao.replace(
      log!.copyWith(mood: const Value(1)).toCompanion(false),
    );

    final preview = await repo.preview(payload);
    expect(preview.alreadyCycles, 2);
    expect(preview.alreadyDays, 1);

    final result = await repo.importPayload(
      payload,
      mode: BackupImportMode.merge,
    );
    expect(result.total, 0);
    expect((await db.cycleDao.getAll()).length, 2);
    expect((await db.dailyLogDao.getByDate(day(10, 2)))!.mood, 1);
  });

  test('replace clears stale history before restoring', () async {
    await seed(db);
    final payload = await repo.exportPayload();

    await db.cycleDao.insert(CyclesCompanion.insert(startDate: day(12, 1)));
    await db.dailyLogDao.upsert(
      DailyLogsCompanion.insert(date: day(12, 2), mood: const Value(5)),
    );

    await repo.importPayload(payload, mode: BackupImportMode.replace);

    final cycles = await db.cycleDao.getAll();
    expect(cycles.map((c) => normalizeDate(c.startDate)), [
      day(11, 1),
      day(10, 1),
    ]);
    expect(await db.dailyLogDao.getByDate(day(12, 2)), isNull);
    expect((await db.select(db.symptoms).get()).length, 2);
  });

  test('malformed payloads never reach the database', () {
    expect(
      () => BackupPayload.fromJson({'format': 'sakhi-backup', 'version': 1}),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => BackupPayload.fromJson({'format': 'something-else', 'version': 1}),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => BackupPayload.fromJson({
        'format': 'sakhi-backup',
        'version': 99,
        'cycles': [],
        'dailyLogs': [],
      }),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => BackupPayload.fromJson({
        'format': 'sakhi-backup',
        'version': 1,
        'cycles': [
          {'startDate': 'not-a-date'},
        ],
        'dailyLogs': [],
      }),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test(
    'invalid logged values are rejected before replacing existing data',
    () async {
      await seed(db);
      final original = await repo.exportPayload();
      for (final invalidDay in [
        {'date': '2026-02-30'},
        {'date': '2026-10-02', 'mood': 42},
        {'date': '2026-10-02', 'sleepHours': -3},
        {'date': '2026-10-02', 'symptoms': 'cramps'},
        {
          'date': '2026-10-02',
          'symptoms': [
            {'type': 'cramps', 'severity': 99},
          ],
        },
      ]) {
        await expectLater(
          () async => repo.importPayload(
            BackupPayload.fromJson({
              ...original.toJson(),
              'dailyLogs': [invalidDay],
            }),
            mode: BackupImportMode.replace,
          ),
          throwsA(isA<BackupFormatException>()),
        );
      }
      expect((await repo.exportPayload()).symptomCount, original.symptomCount);
      expect((await db.cycleDao.getAll()).length, 2);
    },
  );

  test('an empty archive cannot erase an existing history', () async {
    await seed(db);
    const empty = BackupPayload(exportedAt: null, cycles: [], days: []);
    await expectLater(
      repo.importPayload(empty, mode: BackupImportMode.replace),
      throwsA(isA<BackupFormatException>()),
    );
    expect((await repo.exportPayload()).symptomCount, 2);
    expect(
      (await repo.importPayload(empty, mode: BackupImportMode.merge)).total,
      0,
    );
  });

  test('a failed insert rolls the entire replacement back', () async {
    await seed(db);
    final original = await repo.exportPayload();
    await db.customStatement(
      "CREATE TRIGGER simulated_failure BEFORE INSERT ON symptoms "
      "BEGIN SELECT RAISE(ABORT, 'simulated write failure'); END",
    );
    await expectLater(
      repo.importPayload(original, mode: BackupImportMode.replace),
      throwsA(isA<Exception>()),
    );
    final restored = await repo.exportPayload();
    expect(restored.toJson()['cycles'], original.toJson()['cycles']);
    expect(restored.toJson()['dailyLogs'], original.toJson()['dailyLogs']);
  });

  test('duplicate rows cannot silently overwrite a daily entry', () {
    expect(
      () => BackupPayload.fromJson({
        'format': 'sakhi-backup',
        'version': 1,
        'cycles': [],
        'dailyLogs': [
          {'date': '2026-10-02', 'mood': 2},
          {'date': '2026-10-02T00:00:00.000', 'mood': 4},
        ],
      }),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('backup days preserve the written date across timezone offsets', () {
    final payload = BackupPayload.fromJson({
      'format': 'sakhi-backup',
      'version': 1,
      'cycles': [],
      'dailyLogs': [
        {'date': '2026-10-02T00:00:00+05:30'},
      ],
    });
    expect(payload.days.single.date, day(10, 2));
  });
}
