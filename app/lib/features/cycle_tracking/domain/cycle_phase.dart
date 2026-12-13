/// Pure-Dart cycle phase logic for Sakhi.
///
/// This file deliberately has **no Flutter imports** so it can be unit-tested
/// with plain `dart test` / `flutter test` without widget bindings.
///
/// Phase model (from the product spec, with one honest refinement):
/// - day 1..bleed: menstrual, where `bleed` is the user's own logged period
///   length when known, otherwise 5 (typical bleeding is 2–7 days, ~4–5)
/// - after the bleed .. day 13: follicular
/// - day 14–16: ovulatory
/// - day 17+:   luteal (including late days past the expected cycle length)
///
/// where day = daysBetween(cycleStart, date) + 1, both date-normalized.
///
/// Why the bleed length is a parameter: the old model always painted days
/// 1–5 as menstrual, so someone who logged a 1–2 day period still saw a
/// five-day bleed on the calendar. Passing the logged length makes the
/// calendar match the user's own data; omitting it keeps the previous
/// default for surfaces that genuinely have no end date.
library;

import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';

/// The four phases of the menstrual cycle.
enum CyclePhase { menstrual, follicular, ovulatory, luteal }

extension CyclePhaseLabel on CyclePhase {
  /// Human-readable name ("Menstrual", "Follicular", ...).
  String get displayName {
    switch (this) {
      case CyclePhase.menstrual:
        return 'Menstrual';
      case CyclePhase.follicular:
        return 'Follicular';
      case CyclePhase.ovulatory:
        return 'Ovulatory';
      case CyclePhase.luteal:
        return 'Luteal';
    }
  }
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Calendar-day difference, DST-safe.
///
/// Uses UTC construction so a 23/25-hour local day (spring-forward /
/// fall-back) still counts as exactly one calendar day. The old
/// `difference(...).inDays` approach truncated those to 0 on spring-forward.
int _daysBetween(DateTime a, DateTime b) => cycleDaysBetween(a, b);

/// Returns the cycle phase for [date] given the [cycleStart] date.
///
/// [periodLengthDays] is the user's own logged bleed length for this cycle
/// (see [periodLengthForSpan]). When supplied, the menstrual phase lasts
/// exactly that many days instead of the default five. Values are clamped to
/// 1..[maxSanePeriodDays], so corrupt input can neither hide a period nor
/// paint a 200-day bleed.
///
/// [cycleLength] is accepted for future use (e.g. clamping predictions) —
/// days past it are still reported as [CyclePhase.luteal] ("late").
/// Dates before [cycleStart] are treated as the previous cycle's tail
/// ([CyclePhase.luteal]).
CyclePhase phaseForDay({
  required DateTime cycleStart,
  required DateTime date,
  int? cycleLength,
  int? periodLengthDays,
}) {
  final day = _daysBetween(cycleStart, date) + 1;
  if (day < 1) return CyclePhase.luteal;
  final bleedDays = (periodLengthDays ?? 5).clamp(1, maxSanePeriodDays);
  if (day <= bleedDays) return CyclePhase.menstrual;
  if (day <= 13) return CyclePhase.follicular;
  if (day <= 16) return CyclePhase.ovulatory;
  return CyclePhase.luteal; // day 17+, including late days past cycleLength
}

/// Minimal cycle record used by the prediction helpers.
///
/// This is intentionally a plain view type, NOT the Drift-generated `Cycle`
/// class (which lives in the data layer). Map from the Drift row when calling
/// these helpers.
class PeriodCycle {
  const PeriodCycle({required this.startDate, this.endDate});

  /// First day of bleeding (date-normalized by callers).
  final DateTime startDate;

  /// Last day of bleeding, null when not logged.
  final DateTime? endDate;
}

/// Two period starts closer than this are treated as one bleeding episode.
///
/// Typical bleeding lasts 3–7 days; a "new" start inside ten days is either
/// the same period logged twice or a mistyped date. Rendering both as day 1
/// painted a ten-day menstrual smear on the calendar.
const int minPeriodStartGapDays = 10;

/// Collapses implausibly close period starts into single episodes.
///
/// Returns ascending, date-normalized starts. For each cluster the *earliest*
/// start is kept — it is the one that best explains bleeding already shown.
/// The list may be unsorted and may contain duplicates.
List<DateTime> collapsePeriodStarts(
  Iterable<DateTime> starts, {
  int minGapDays = minPeriodStartGapDays,
}) {
  return collapseCycleEpisodes(
    starts.map(_dateOnly),
    (d) => d,
    minGapDays: minGapDays,
  );
}

/// Keeps one complete record per episode, sorted by its earliest start.
/// This preserves the matching end date when two legacy starts are close.
List<T> collapseCycleEpisodes<T>(
  Iterable<T> cycles,
  DateTime Function(T) startDate, {
  int minGapDays = minPeriodStartGapDays,
}) {
  final sorted = cycles.toList()
    ..sort((a, b) => startDate(a).compareTo(startDate(b)));
  final kept = <T>[];
  for (final cycle in sorted) {
    if (kept.isEmpty ||
        _daysBetween(startDate(kept.last), startDate(cycle)) >= minGapDays) {
      kept.add(cycle);
    }
  }
  return kept;
}

/// Median of the last three observed 20–45 day intervals. Falls back to
/// [fallback] (default 28) when there is no eligible interval.
int averageCycleLength(List<PeriodCycle> cycles, {int fallback = 28}) {
  // Starts less than [minPeriodStartGapDays] apart are one bleeding episode;
  // collapsing first stops a repeated "day 1" from reading as a 6-day cycle.
  // Shared interval math (sorted ascending, non-positive gaps dropped)
  // keeps Home's average/prediction in step with CycleStats and the flags.
  final intervals = cycleIntervals(
    collapsePeriodStarts(cycles.map((c) => c.startDate)),
    dropNonPositive: true,
  );
  // Only plausible cycle lengths inform a prediction. FIGO calls >38 days
  // infrequent; 45 is a generous upper bound for prediction purposes. A
  // single bad/logged-wrong interval must not produce a "55 days" estimate.
  const minPlausible = 20;
  const maxPlausible = 45;
  final plausible = intervals
      .where((d) => d >= minPlausible && d <= maxPlausible)
      .toList();
  if (plausible.isEmpty) return fallback;
  // Median of the last few intervals is robust to one outlier.
  return recentMedian(plausible, averageCycleWindow)!;
}

/// Predicted next period start date (date-normalized).
///
/// Based on the last known period start + [averageCycleLength]. The true
/// predicted date is returned even when it lies before [from] (defaults to
/// today) — that is exactly how the UI knows the user is late (the Home
/// "N days late" copy and the partner summary both key off a past date).
/// Stepping the prediction forward past today would hide lateness, the
/// single most important state for a period tracker.
DateTime predictedNextPeriod(
  List<PeriodCycle> cycles, {
  DateTime? from,
  int fallback = 28,
}) {
  final today = _dateOnly(from ?? DateTime.now());
  // A duplicate start close to the real one must not shift the prediction:
  // it is the same period, so the earliest start of the cluster wins.
  final starts = collapsePeriodStarts(cycles.map((c) => c.startDate));
  if (starts.isEmpty) {
    return DateTime(today.year, today.month, today.day + fallback);
  }
  var avg = averageCycleLength(cycles, fallback: fallback);
  if (avg <= 0) avg = fallback;
  // Calendar-day arithmetic in UTC: adding Duration(days:) to a local
  // DateTime crosses a DST boundary as 23/25 hours and can land on the
  // previous/next calendar date. UTC keeps the day count exact.
  final start = starts.last;
  final utc = DateTime.utc(start.year, start.month, start.day + avg);
  return DateTime(utc.year, utc.month, utc.day);
}
