import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/settings/health_context.dart';

part 'home_providers.g.dart';

/// Day number within the current cycle (1-based), or null when no cycle
/// is logged yet or the stream is still loading.
@riverpod
int? currentCycleDay(Ref ref) {
  final latest = ref.watch(latestDisplayCycleProvider).value;
  if (latest == null) return null;
  return daysBetween(latest.startDate, ref.watch(nowProvider)) + 1;
}

/// The current cycle phase, derived from the latest cycle start.
/// Null when no cycle is logged yet.
@riverpod
CyclePhase? currentPhase(Ref ref) {
  final latest = ref.watch(latestDisplayCycleProvider).value;
  if (latest == null) return null;
  return phaseForDay(
    cycleStart: latest.startDate,
    date: ref.watch(nowProvider),
    periodLengthDays: periodLengthForSpan(
      PeriodSpan(start: latest.startDate, end: latest.endDate),
    ),
  );
}

/// Predicted next period start (date-only), or null when no cycle logged.
@riverpod
DateTime? nextPeriodEta(Ref ref) {
  // Pregnancy mode pauses predictions: predicting a period while pregnant
  // would be dishonest, and a "late" banner would be actively misleading.
  if (ref.watch(healthContextProvider).pregnant) return null;
  final cycles = ref.watch(cyclesStreamProvider).value;
  if (cycles == null || cycles.isEmpty) return null;
  final periodCycles = cycles
      .map((c) => PeriodCycle(startDate: c.startDate, endDate: c.endDate))
      .toList();
  // Use the injected clock like the other home providers so a mocked "now"
  // cannot disagree with the displayed cycle day/phase.
  return predictedNextPeriod(periodCycles, from: ref.watch(nowProvider));
}

/// Average cycle length in days (last 3 intervals, fallback 28).
/// Used for the home ring progress and predictions.
@riverpod
int averageCycleLengthValue(Ref ref) {
  final cycles = ref.watch(cyclesStreamProvider).value;
  if (cycles == null || cycles.isEmpty) return 28;
  final periodCycles = cycles
      .map((c) => PeriodCycle(startDate: c.startDate, endDate: c.endDate))
      .toList();
  return averageCycleLength(periodCycles);
}
