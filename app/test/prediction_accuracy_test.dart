import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';

/// TODO #7 — prediction accuracy check.
///
/// Backtests the shipped predictor (`predictedNextPeriod`: last start +
/// median of the last 3 plausible intervals, 28-day fallback) against
/// fixture histories with known actual cycle lengths. At every real period
/// start we predict the next start using only starts up to that point —
/// exactly what the app knew at the time — and compare.
///
/// Error = predicted − actual (days). The patterns below are the honest
/// shapes real logs take: metronome-regular, mildly alternating, genuinely
/// variable (26–33 d), and one long outlier cycle. These bounds were
/// derived from the algorithm, then asserted — if the predictor changes,
/// this test is where the accuracy cost shows up.
void main() {
  DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Period starts produced by walking [lengths] from [start].
  List<DateTime> startsFromLengths(List<int> lengths, DateTime start) {
    final starts = <DateTime>[dateOnly(start)];
    for (final len in lengths) {
      starts.add(starts.last.add(Duration(days: len)));
    }
    return starts;
  }

  /// Errors (predicted − actual, days) for every prediction the app could
  /// have made along the fixture: predict start[i+1] from starts[0..i].
  List<int> backtestErrors(List<int> lengths, {DateTime? start}) {
    final starts = startsFromLengths(
      lengths,
      start ?? DateTime(2026, 1, 1),
    );
    final errors = <int>[];
    for (var i = 0; i < lengths.length; i++) {
      final known = [
        for (final s in starts.take(i + 1)) PeriodCycle(startDate: s),
      ];
      final predicted = predictedNextPeriod(known, from: starts[i]);
      errors.add(dateOnly(predicted).difference(starts[i + 1]).inDays);
    }
    return errors;
  }

  double mae(List<int> errors) =>
      errors.fold<int>(0, (sum, e) => sum + e.abs()) / errors.length;

  int maxAbs(List<int> errors) =>
      errors.fold<int>(0, (m, e) => e.abs() > m ? e.abs() : m);

  test('metronome-regular cycles predict exactly', () {
    for (final len in [24, 28, 35]) {
      final errors = backtestErrors(List.filled(9, len));
      // errors[0] is the no-history case: a single start has no interval,
      // so the app falls back to 28 days (covered by its own test below).
      // From the first known interval on, regular cycles are exact.
      final measured = errors.sublist(1);
      // ignore: avoid_print
      print('regular ${len}d: MAE ${mae(measured)}d, max ${maxAbs(measured)}d');
      expect(measured, everyElement(0), reason: 'cycle length $len');
    }
  });

  test('mildly alternating 27/29 stays within 2 days', () {
    final lengths = [for (var i = 0; i < 10; i++) i.isEven ? 27 : 29];
    final errors = backtestErrors(lengths);
    // ignore: avoid_print
    print('alternating 27/29: MAE ${mae(errors)}d, max ${maxAbs(errors)}d');
    expect(mae(errors), lessThanOrEqualTo(2.0));
    expect(maxAbs(errors), lessThanOrEqualTo(2));
  });

  test('genuinely variable 26-33d cycles stay honest (MAE <= 3d)', () {
    final errors = backtestErrors([26, 31, 28, 33, 27, 30, 29, 32]);
    // ignore: avoid_print
    print('variable 26-33: MAE ${mae(errors)}d, max ${maxAbs(errors)}d');
    expect(mae(errors), lessThanOrEqualTo(3.0));
    expect(maxAbs(errors), lessThanOrEqualTo(5));
  });

  test('one long outlier cycle does not poison later predictions', () {
    // The 55-day cycle itself is unpredictable from dates alone — no
    // date-only model can call it. What must hold: predictions made
    // *after* it recover immediately (it is outside the 20-45d plausible
    // band and drops out of the median window).
    final errors = backtestErrors([28, 28, 55, 28, 28, 28]);
    expect(errors.sublist(3), everyElement(0));
  });

  test('a near-duplicate start does not shift the prediction', () {
    final jan1 = DateTime(2026, 1, 1);
    final cycles = [
      PeriodCycle(startDate: jan1),
      PeriodCycle(startDate: DateTime(2026, 1, 4)), // same period, re-logged
      PeriodCycle(startDate: DateTime(2026, 1, 29)), // real next period
    ];
    final predicted = predictedNextPeriod(cycles, from: DateTime(2026, 1, 29));
    expect(predicted, DateTime(2026, 2, 26));
  });

  test('first-ever prediction uses the 28-day fallback', () {
    final start = DateTime(2026, 3, 10);
    final predicted = predictedNextPeriod(
      [PeriodCycle(startDate: start)],
      from: start,
    );
    expect(predicted, DateTime(2026, 4, 7));
  });

  test('fertile window is consistent with the same cycle estimate', () {
    // For a regular-28 history the estimated length is 28, so the window
    // must bracket ovulation (start + 28 - 14) and end before the
    // predicted next period.
    final start = DateTime(2026, 1, 1);
    final starts = startsFromLengths(List.filled(4, 28), start);
    final known = [for (final s in starts) PeriodCycle(startDate: s)];
    final avg = averageCycleLength(known);
    expect(avg, 28);

    final window = predictedFertileWindow(
      periodStart: starts.last,
      cycleLength: avg,
    );
    final ovulation = starts.last.add(const Duration(days: 14));
    expect(window.start.isBefore(ovulation) || window.start == ovulation, isTrue);
    expect(window.end.isAfter(ovulation) || window.end == ovulation, isTrue);

    final next = predictedNextPeriod(known, from: starts.last);
    expect(window.end.isBefore(next), isTrue);
    expect(next, starts.last.add(const Duration(days: 28)));
  });
}
