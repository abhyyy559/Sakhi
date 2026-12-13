import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';

/// Dev-only data seeder. Compiled into normal builds as a no-op constant;
/// enabled with `--dart-define=SAKHI_SEED=true` for emulator/QA builds only.
/// Never shown or callable in the shipped APK.
const bool devSeedEnabled = bool.fromEnvironment(
  'SAKHI_SEED',
  defaultValue: false,
);

const _symptoms = ['Cramps', 'Bloating', 'Fatigue', 'Headache'];

/// Adds four deterministic-but-varied cycles plus daily logs so Insights,
/// Cycle Echo and the flags can be exercised with real data.
Future<int> seedRandomData(Ref ref) async {
  final random = Random(42);
  final now = ref.read(nowProvider);
  final today = DateTime(now.year, now.month, now.day);
  final cycles = ref.read(cycleRepositoryProvider);
  final logs = ref.read(dailyLogRepositoryProvider);
  final existing = await cycles.getCycles();

  var added = 0;
  for (var c = 0; c < 4; c++) {
    final length = [26, 31, 28, 33][c];
    final start = today.subtract(Duration(days: 21 + (3 - c) * 29));
    // Skip a start date that already exists.
    if (existing.any(
      (e) =>
          e.startDate.year == start.year &&
          e.startDate.month == start.month &&
          e.startDate.day == start.day,
    )) {
      continue;
    }
    final id = await cycles.addCycle(startDate: start, flowIntensity: c % 4);
    await cycles.endCycle(id, start.add(const Duration(days: 4)));
    added++;

    for (var d = 0; d < length; d++) {
      final date = today.subtract(Duration(days: 21 + (3 - c) * 29 - d));
      if (date.isAfter(today)) continue;
      final mood = 2 + random.nextInt(4);
      final energy = 2 + random.nextInt(4);
      final sleep = 5.5 + random.nextDouble() * 3;
      // Keep a few days unlogged to exercise empty states.
      if (d % 5 == 4) continue;
      final log = await logs.upsertLog(
        date,
        mood: mood,
        energy: energy,
        sleepHours: double.parse(sleep.toStringAsFixed(1)),
        notes: d % 7 == 0 ? 'Seeded note' : null,
        clearNotes: d % 7 != 0,
      );
      // Symptoms cluster in the first five days.
      if (d < 5 && d % 2 == 0) {
        await logs.addSymptom(
          log.id,
          _symptoms[(c + d) % _symptoms.length],
          1 + random.nextInt(3),
        );
      }
    }
  }
  ref.invalidate(appDatabaseProvider);
  return added;
}
