import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// Regression tests for the prediction helpers.
///
/// This file guards the P0 that once lived here: a zero/negative average
/// cycle length sent [predictedNextPeriod] into an infinite loop. It also
/// pins the lateness contract — the true predicted date is returned even
/// when it lies in the past, because hiding lateness would defeat the
/// tracker's core job.
PeriodCycle _c(int year, int month, int day) =>
    PeriodCycle(startDate: DateTime(year, month, day));

void main() {
  group('averageCycleLength', () {
    test('empty list falls back', () {
      expect(averageCycleLength([]), 28);
      expect(averageCycleLength([], fallback: 30), 30);
    });

    test('single cycle falls back — no interval observed yet', () {
      expect(averageCycleLength([_c(2026, 9, 1)]), 28);
    });

    test('measures the observed interval', () {
      expect(averageCycleLength([_c(2026, 8, 4), _c(2026, 9, 1)]), 28);
    });

    test('sorts out-of-order starts defensively', () {
      expect(averageCycleLength([_c(2026, 9, 1), _c(2026, 8, 4)]), 28);
    });

    test('drops non-positive intervals instead of poisoning the mean', () {
      // Duplicate start + one real interval: the zero-day gap must not
      // drag the mean toward zero (the old P0).
      expect(
        averageCycleLength([_c(2026, 8, 4), _c(2026, 8, 4), _c(2026, 9, 1)]),
        28,
      );
    });

    test('implausibly short mean falls back', () {
      expect(averageCycleLength([_c(2026, 9, 20), _c(2026, 9, 25)]), 28);
    });

    test('implausibly long mean falls back', () {
      expect(averageCycleLength([_c(2026, 1, 1), _c(2026, 9, 1)]), 28);
    });

    test('uses a robust median of at most the last 3 plausible intervals', () {
      final cycles = [
        _c(2026, 1, 1),
        _c(2026, 1, 29), // 28
        _c(2026, 2, 26), // 28
        _c(2026, 4, 7), // 40 — plausible, still inside the window
        _c(2026, 5, 5), // 28
      ];
      // Last three intervals: 28, 40, 28 → median 28, not a skewed 32.
      expect(averageCycleLength(cycles), 28);
    });

    test('one implausible interval cannot produce a 55-day prediction', () {
      final cycles = [
        _c(2026, 1, 1),
        _c(2026, 3, 1), // 59 — outlier, ignored
        _c(2026, 3, 29), // 28
        _c(2026, 4, 26), // 28
      ];
      expect(averageCycleLength(cycles), 28);
      expect(
        predictedNextPeriod(cycles, from: DateTime(2026, 5, 1)),
        DateTime(2026, 5, 24), // last start + 28, not + 59
      );
    });
  });

  group('predictedNextPeriod', () {
    test('empty list: today + fallback', () {
      expect(
        predictedNextPeriod([], from: DateTime(2026, 9, 27)),
        DateTime(2026, 10, 25),
      );
    });

    test(
      'late user: the true past date is returned, never stepped forward',
      () {
        // Last start 40 days ago on a 28-day average → expected 12 days ago.
        // Advancing the prediction past today would hide lateness.
        final from = DateTime(2026, 9, 27);
        final predicted = predictedNextPeriod([_c(2026, 8, 18)], from: from);
        expect(predicted, DateTime(2026, 9, 15));
        expect(predicted.isBefore(from), isTrue);
      },
    );

    test('late across several cycles keeps the earliest missed date', () {
      final from = DateTime(2026, 9, 27);
      final predicted = predictedNextPeriod([
        _c(2026, 7, 21),
        _c(2026, 8, 18),
      ], from: from);
      // 28-day average from Aug 18 → Sep 15, still the past.
      expect(predicted, DateTime(2026, 9, 15));
    });

    test('on-time user: future date', () {
      expect(
        predictedNextPeriod([_c(2026, 9, 10)], from: DateTime(2026, 9, 27)),
        DateTime(2026, 10, 8),
      );
    });

    test('a duplicate start six days later does not shift the prediction', () {
      // Aug 31 is the real start; Sep 6 was entered twice. Predicting from
      // the duplicate would push the next period six days too late.
      final cycles = [
        _c(2026, 7, 6),
        _c(2026, 8, 3),
        _c(2026, 8, 31),
        _c(2026, 9, 6),
      ];
      expect(
        predictedNextPeriod(cycles, from: DateTime(2026, 9, 20)),
        DateTime(2026, 9, 28),
      );
    });

    test('result is date-normalized even with timed inputs', () {
      final predicted = predictedNextPeriod([
        PeriodCycle(startDate: DateTime(2026, 9, 10, 15, 30)),
      ], from: DateTime(2026, 9, 27, 8, 45));
      expect(predicted, DateTime(2026, 10, 8));
    });
  });

  group('collapsePeriodStarts', () {
    test('keeps the earliest start of a close cluster', () {
      // The real bug: onboarding (Oct 31) plus a seeded/late log (Nov 6)
      // painted Nov 1–10 as one long period. They are one episode.
      expect(
        collapsePeriodStarts([DateTime(2026, 11, 6), DateTime(2026, 10, 31)]),
        [DateTime(2026, 10, 31)],
      );
    });

    test('keeps starts ten or more days apart', () {
      expect(
        collapsePeriodStarts([
          DateTime(2026, 9, 1),
          DateTime(2026, 9, 11),
          DateTime(2026, 10, 9),
        ]),
        [DateTime(2026, 9, 1), DateTime(2026, 9, 11), DateTime(2026, 10, 9)],
      );
    });

    test('sorts, normalizes and drops duplicates', () {
      expect(
        collapsePeriodStarts([
          DateTime(2026, 10, 9, 20, 30),
          DateTime(2026, 9, 1),
          DateTime(2026, 9, 1),
        ]),
        [DateTime(2026, 9, 1), DateTime(2026, 10, 9)],
      );
    });
  });

  group('phaseForDay', () {
    test('day boundaries follow the product spec', () {
      final start = DateTime(2026, 9, 1);
      expect(
        phaseForDay(cycleStart: start, date: DateTime(2026, 9, 1)),
        CyclePhase.menstrual,
      );
      expect(
        phaseForDay(cycleStart: start, date: DateTime(2026, 9, 6)),
        CyclePhase.follicular,
      );
      expect(
        phaseForDay(cycleStart: start, date: DateTime(2026, 9, 14)),
        CyclePhase.ovulatory,
      );
      expect(
        phaseForDay(cycleStart: start, date: DateTime(2026, 9, 17)),
        CyclePhase.luteal,
      );
      // Late days past any cycle length stay luteal ("late").
      expect(
        phaseForDay(cycleStart: start, date: DateTime(2026, 10, 15)),
        CyclePhase.luteal,
      );
    });

    test('a logged short bleed ends the menstrual phase early', () {
      final start = DateTime(2026, 9, 1);
      // Someone who logs a 2-day period should see two red days, not five.
      expect(
        phaseForDay(
          cycleStart: start,
          date: DateTime(2026, 9, 2),
          periodLengthDays: 2,
        ),
        CyclePhase.menstrual,
      );
      expect(
        phaseForDay(
          cycleStart: start,
          date: DateTime(2026, 9, 3),
          periodLengthDays: 2,
        ),
        CyclePhase.follicular,
      );
    });

    test('a logged long bleed extends the menstrual phase', () {
      final start = DateTime(2026, 9, 1);
      expect(
        phaseForDay(
          cycleStart: start,
          date: DateTime(2026, 9, 7),
          periodLengthDays: 7,
        ),
        CyclePhase.menstrual,
      );
      expect(
        phaseForDay(
          cycleStart: start,
          date: DateTime(2026, 9, 8),
          periodLengthDays: 7,
        ),
        CyclePhase.follicular,
      );
    });

    test('period length is clamped to sane values', () {
      final start = DateTime(2026, 9, 1);
      // 0 is corrupt input: never hide the first day of bleeding.
      expect(
        phaseForDay(
          cycleStart: start,
          date: DateTime(2026, 9, 1),
          periodLengthDays: 0,
        ),
        CyclePhase.menstrual,
      );
      expect(
        phaseForDay(
          cycleStart: start,
          date: DateTime(2026, 9, 2),
          periodLengthDays: 0,
        ),
        CyclePhase.follicular,
      );
      // 99 is corrupt input: clamp to the shared sane maximum (14).
      expect(
        phaseForDay(
          cycleStart: start,
          date: DateTime(2026, 9, 14),
          periodLengthDays: 99,
        ),
        CyclePhase.menstrual,
      );
    });
  });
}
