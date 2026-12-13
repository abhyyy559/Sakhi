import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;
import 'package:sakhi/features/cycle_tracking/domain/forecast.dart';

import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';

import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/settings/health_context.dart';

part 'home_providers.g.dart';

/// Gate every actionable forecast together, including on preference load.
final forecastProvider = Provider<CycleForecast?>((ref) {
  final health = ref.watch(healthContextProvider);
  if (!health.ready || health.pregnant) return null;
  final rows = ref.watch(cyclesStreamProvider).value;
  if (rows == null) return null;
  return CycleForecast.from(
    rows.map((c) => PeriodCycle(startDate: c.startDate, endDate: c.endDate)),
    ref.watch(nowProvider),
  );
});

/// Day number within the current cycle (1-based), or null when no cycle
/// is logged yet or the stream is still loading.
@riverpod
int? currentCycleDay(Ref ref) {
  final forecast = ref.watch(forecastProvider);
  return forecast == null
      ? null
      : daysBetween(forecast.start, ref.watch(nowProvider)) + 1;
}

@riverpod
CyclePhase? currentPhase(Ref ref) {
  final f = ref.watch(forecastProvider);
  if (f == null) return null;
  return phaseForDay(
    cycleStart: f.start,
    date: ref.watch(nowProvider),
    cycleLength: f.length,
    periodLengthDays: f.loggedBleed ?? f.bleedDays,
  );
}

/// Predicted next period start (date-only), or null when no cycle logged.
@riverpod
DateTime? nextPeriodEta(Ref ref) => ref.watch(forecastProvider)?.expected;

@riverpod
int averageCycleLengthValue(Ref ref) =>
    ref.watch(forecastProvider)?.length ?? 28;
