/// Pure-Dart cycle phase logic for Sakhi.
///
/// This file deliberately has **no Flutter imports** so it can be unit-tested
/// with plain `dart test` / `flutter test` without widget bindings.
///
/// Phase model (from the product spec):
/// - day 1–5:   menstrual
/// - day 6–13:  follicular
/// - day 14–16: ovulatory
/// - day 17+:   luteal (including late days past the expected cycle length)
///
/// where day = daysBetween(cycleStart, date) + 1, both date-normalized.
library;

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

int _daysBetween(DateTime a, DateTime b) =>
    _dateOnly(b).difference(_dateOnly(a)).inDays;

/// Returns the cycle phase for [date] given the [cycleStart] date.
///
/// [cycleLength] is accepted for future use (e.g. clamping predictions) —
/// days past it are still reported as [CyclePhase.luteal] ("late").
/// Dates before [cycleStart] are treated as the previous cycle's tail
/// ([CyclePhase.luteal]).
CyclePhase phaseForDay({
  required DateTime cycleStart,
  required DateTime date,
  int? cycleLength,
}) {
  final day = _daysBetween(cycleStart, date) + 1;
  if (day < 1) return CyclePhase.luteal;
  if (day <= 5) return CyclePhase.menstrual;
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

/// Average cycle length in days from consecutive period starts.
///
/// Uses at most the last 3 observed intervals; falls back to [fallback]
/// (default 28) when fewer than 2 period starts are known.
int averageCycleLength(List<PeriodCycle> cycles, {int fallback = 28}) {
  final sorted = List<PeriodCycle>.from(cycles)
    ..sort((a, b) => a.startDate.compareTo(b.startDate));
  final intervals = <int>[];
  for (var i = 1; i < sorted.length; i++) {
    intervals.add(_daysBetween(sorted[i - 1].startDate, sorted[i].startDate));
  }
  if (intervals.isEmpty) return fallback;
  final recent = intervals.length > 3
      ? intervals.sublist(intervals.length - 3)
      : intervals;
  return (recent.reduce((a, b) => a + b) / recent.length).round();
}

/// Predicted next period start date (date-normalized).
///
/// Based on the last known period start + [averageCycleLength]. If the
/// prediction falls before [from] (defaults to today) the user is late, so
/// whole average-length steps are added until the date is today or later.
DateTime predictedNextPeriod(
  List<PeriodCycle> cycles, {
  DateTime? from,
  int fallback = 28,
}) {
  final today = _dateOnly(from ?? DateTime.now());
  if (cycles.isEmpty) {
    return today.add(Duration(days: fallback));
  }
  final sorted = List<PeriodCycle>.from(cycles)
    ..sort((a, b) => a.startDate.compareTo(b.startDate));
  final avg = averageCycleLength(sorted, fallback: fallback);
  var predicted = _dateOnly(sorted.last.startDate).add(Duration(days: avg));
  while (predicted.isBefore(today)) {
    predicted = predicted.add(Duration(days: avg));
  }
  return predicted;
}
