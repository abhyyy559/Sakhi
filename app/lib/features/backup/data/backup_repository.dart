import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/date_utils.dart';
import '../domain/backup_payload.dart';

/// How an imported backup combines with what is already on the phone.
enum BackupImportMode {
  /// Keep existing entries; add days/cycles/symptoms that are missing.
  merge,

  /// Delete all cycle history and daily logs first, then restore the file.
  replace,
}

/// Counts shown before an import is confirmed.
class BackupPreview {
  const BackupPreview({
    required this.incomingCycles,
    required this.incomingDays,
    required this.incomingSymptoms,
    required this.alreadyCycles,
    required this.alreadyDays,
    required this.span,
  });

  final int incomingCycles;
  final int incomingDays;
  final int incomingSymptoms;
  final int alreadyCycles;
  final int alreadyDays;
  final ({DateTime? oldest, DateTime? newest}) span;
}

/// What an import actually changed.
class BackupImportResult {
  const BackupImportResult({
    required this.cycles,
    required this.days,
    required this.symptoms,
  });

  final int cycles;
  final int days;
  final int symptoms;

  int get total => cycles + days + symptoms;
}

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => BackupRepository(ref.watch(appDatabaseProvider)),
);

/// Reads and writes the portable backup payload against the encrypted DB.
///
/// Only user health data is included: period history, daily logs and
/// symptoms. Partner keys, Health Connect caches and device-bound secrets are
/// deliberately excluded.
class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  Future<BackupPayload> exportPayload() => _db.transaction(() async {
    final cycles = await _db.cycleDao.getAll();
    final logs = (await _db.select(_db.dailyLogs).get())
      ..sort((a, b) => a.date.compareTo(b.date));
    final symptoms = await _db.dailyLogDao.getAllSymptoms();
    final byLog = <int, List<BackupSymptom>>{};
    for (final s in symptoms) {
      byLog
          .putIfAbsent(s.dailyLogId, () => [])
          .add(BackupSymptom(type: s.symptomType, severity: s.severity));
    }

    return BackupPayload(
      exportedAt: DateTime.now(),
      cycles: [
        // Oldest first so a restore reads chronologically.
        for (final c in cycles.reversed)
          BackupCycle(
            startDate: normalizeDate(c.startDate),
            endDate: c.endDate == null ? null : normalizeDate(c.endDate!),
            flowIntensity: c.flowIntensity,
            notes: c.notes,
          ),
      ],
      days: [
        for (final l in logs)
          BackupDay(
            date: normalizeDate(l.date),
            mood: l.mood,
            energy: l.energy,
            sleepHours: l.sleepHours,
            notes: l.notes,
            symptoms: byLog[l.id] ?? const [],
          ),
      ],
    );
  });

  Future<BackupPreview> preview(BackupPayload payload) async {
    final existingStarts = (await _db.cycleDao.getAll())
        .map((c) => normalizeDate(c.startDate))
        .toSet();
    final existingDates = (await _db.select(_db.dailyLogs).get())
        .map((l) => normalizeDate(l.date))
        .toSet();

    final newCycles = payload.cycles
        .where((c) => !existingStarts.contains(normalizeDate(c.startDate)))
        .length;
    final newDays = payload.days
        .where((d) => !existingDates.contains(normalizeDate(d.date)))
        .length;

    return BackupPreview(
      incomingCycles: payload.cycles.length,
      incomingDays: payload.days.length,
      incomingSymptoms: payload.symptomCount,
      alreadyCycles: payload.cycles.length - newCycles,
      alreadyDays: payload.days.length - newDays,
      span: payload.span,
    );
  }

  Future<BackupImportResult> importPayload(
    BackupPayload payload, {
    required BackupImportMode mode,
  }) async {
    if (mode == BackupImportMode.replace &&
        payload.cycles.isEmpty &&
        payload.days.isEmpty) {
      throw const BackupFormatException(
        'An empty backup cannot replace your history.',
      );
    }
    var cycles = 0;
    var days = 0;
    var symptoms = 0;

    await _db.transaction(() async {
      if (mode == BackupImportMode.replace) {
        // Symptoms cascade from daily logs, but delete explicitly so the
        // order is obvious and does not depend on a pragma.
        await _db.delete(_db.symptoms).go();
        await _db.delete(_db.dailyLogs).go();
        await _db.delete(_db.cycles).go();
      }

      for (final c in payload.cycles) {
        final start = normalizeDate(c.startDate);
        final existing = await (_db.select(
          _db.cycles,
        )..where((t) => t.startDate.equals(start))).getSingleOrNull();
        if (existing == null) {
          await _db.cycleDao.insert(
            CyclesCompanion.insert(
              startDate: start,
              endDate: Value(
                c.endDate == null ? null : normalizeDate(c.endDate!),
              ),
              flowIntensity: Value(c.flowIntensity),
              notes: Value(c.notes),
            ),
          );
          cycles++;
        }
      }

      for (final d in payload.days) {
        final date = normalizeDate(d.date);
        final existingLog = await _db.dailyLogDao.getByDate(date);
        final int logId;
        if (existingLog == null) {
          logId = await _db.dailyLogDao.upsert(
            DailyLogsCompanion.insert(
              date: date,
              mood: Value(d.mood),
              energy: Value(d.energy),
              sleepHours: Value(d.sleepHours),
              notes: Value(d.notes),
            ),
          );
          days++;
        } else {
          logId = existingLog.id;
        }
        for (final s in d.symptoms) {
          final existing =
              await (_db.select(_db.symptoms)..where(
                    (t) =>
                        t.dailyLogId.equals(logId) &
                        t.symptomType.equals(s.type),
                  ))
                  .getSingleOrNull();
          if (existing == null) {
            await _db.dailyLogDao.upsertSymptom(
              SymptomsCompanion.insert(
                dailyLogId: logId,
                symptomType: s.type,
                severity: Value(s.severity),
              ),
            );
            symptoms++;
          }
        }
      }
    });

    return BackupImportResult(cycles: cycles, days: days, symptoms: symptoms);
  }
}
