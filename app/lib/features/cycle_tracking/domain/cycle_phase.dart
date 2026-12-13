/// Date-based educational phase estimates. The 28-day reference remains
/// available for illustrations. A known cycle length shifts the estimate.
library;

import 'package:sakhi/core/utils/date_utils.dart';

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
/// A logged bleeding span takes priority over the estimated phase.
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
  // Centre the illustrative three-day band at the same offset as reminders.
  final centre = ovulationOffset(cycleLength ?? 28) + 1;
  if (day < centre - 1) return CyclePhase.follicular;
  if (day <= centre + 1) return CyclePhase.ovulatory;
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

// Model bounds are product heuristics. Keep outlying intervals in the
// history and irregularity checks, even when they cannot inform a forecast.
bool isModelInterval(int days) => days >= 20 && days <= 45;
int ovulationOffset(int length) => (length.clamp(0, 90) - 14).clamp(0, 76);

/// Median of the last three usable start-to-start intervals.
int averageCycleLength(List<PeriodCycle> cycles, {int fallback = 28}) {
  final intervals = cycleIntervals(
    collapsePeriodStarts(cycles.map((c) => c.startDate)),
  );
  return recentMedian(
        intervals.where(isModelInterval).toList(),
        averageCycleWindow,
      ) ??
      (isModelInterval(fallback) ? fallback : 28);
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
  final known = cycles
      .where((c) => !_dateOnly(c.startDate).isAfter(today))
      .toList();
  final starts = collapsePeriodStarts(known.map((c) => c.startDate));
  final avg = averageCycleLength(known, fallback: fallback);
  return calendarOffset(starts.isEmpty ? today : starts.last, avg);
}
