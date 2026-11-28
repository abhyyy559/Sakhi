import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_stats.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';

/// Builds ascending period starts from oldest-first [intervals], anchored so
/// the newest start is [anchor].
List<DateTime> startsFrom(List<int> intervals, DateTime anchor) {
  final starts = <DateTime>[anchor];
  for (final len in intervals.reversed) {
    starts.add(starts.last.subtract(Duration(days: len)));
  }
  return starts.reversed.toList();
}

Cycle _cycle(int id, DateTime start, {int bleedDays = 5}) => Cycle(
  id: id,
  startDate: start,
  endDate: start.add(Duration(days: bleedDays - 1)),
  createdAt: start,
  updatedAt: start,
);

void main() {
  group('cycle_math primitives', () {
    test('cycleIntervals is DST-safe and sorts defensively', () {
      final starts = [
        DateTime(2026, 9, 29),
        DateTime(2026, 8, 1),
        DateTime(2026, 9, 1),
      ];
      expect(cycleIntervals(starts), [31, 28]);
    });

    test('cycleIntervals can drop non-positive gaps', () {
      final starts = [
        DateTime(2026, 8, 4),
        DateTime(2026, 8, 4), // duplicate -> zero
        DateTime(2026, 9, 1),
      ];
      expect(cycleIntervals(starts), [0, 28]);
      expect(cycleIntervals(starts, dropNonPositive: true), [28]);
    });

    test('CycleStats ignores duplicate starts and corrupt bleed lengths', () {
      final anchor = DateTime(2026, 9, 29);
      final starts = startsFrom([28, 28, 28, 28, 28], anchor);
      final cycles = <Cycle>[
        for (var i = 0; i < starts.length; i++)
          _cycle(i + 1, starts[i], bleedDays: i == starts.length - 1 ? 200 : 5),
        _cycle(99, starts.first), // duplicate start -> 0-day gap
      ]..sort((a, b) => a.startDate.compareTo(b.startDate));

      final stats = CycleStats.from(cycles);
      expect(stats.shortest, 28);
      expect(stats.longest, 28);
      expect(stats.variation, 0);
      expect(stats.regularityLabel, 'Very regular');
      expect(stats.avgPeriod, 5.0);

      final history = cycleHistoryRows(cycles, limit: 20);
      expect(history.first.periodDays, isNull); // corrupt 200-day bleed
    });

    test('CycleStats ignores a start inside the same bleeding episode', () {
      final starts = startsFrom([28, 28, 28], DateTime(2026, 9, 29));
      final cycles = <Cycle>[
        for (var i = 0; i < starts.length; i++) _cycle(i + 1, starts[i]),
        // Six days after Sep 1: one episode, not a six-day cycle. Without
        // collapsing, the range becomes 22 days and the label "Irregular".
        _cycle(99, DateTime(2026, 9, 7)),
      ]..sort((a, b) => a.startDate.compareTo(b.startDate));

      final stats = CycleStats.from(cycles);
      expect(stats.cycleCount, 4);
      expect(stats.avgCycle, 28);
      expect(stats.shortest, 28);
      expect(stats.longest, 28);
      expect(stats.regularityLabel, 'Very regular');

      final history = cycleHistoryRows(cycles);
      expect(history.first.startDate, DateTime(2026, 9, 29));
      expect(
        history.map((r) => r.startDate),
        isNot(contains(DateTime(2026, 9, 7))),
      );
    });

    test('sanePeriodLengths keeps only 1..14 day bleeds', () {
      final spans = [
        PeriodSpan(start: DateTime(2026, 9, 1), end: DateTime(2026, 9, 5)), // 5
        PeriodSpan(
          start: DateTime(2026, 8, 1),
          end: DateTime(2026, 8, 20),
        ), // 20 -> corrupt
        PeriodSpan(
          start: DateTime(2026, 7, 1),
          end: DateTime(2026, 6, 28),
        ), // negative -> corrupt
        PeriodSpan(start: DateTime(2026, 6, 1)), // ongoing -> skipped
      ];
      expect(sanePeriodLengths(spans), [5]);
      expect(recentAverage(sanePeriodLengths(spans), 6), 5.0);
    });

    test('recentAverage / recentRange use only the last N values', () {
      final values = [20, 21, 22, 23, 24, 34];
      expect(recentAverage(values, 3), 27.0);
      expect(recentRange(values, 6), (shortest: 20, longest: 34));
      expect(recentAverage(<int>[], 3), isNull);
      expect(recentRange(<int>[], 3), isNull);
    });

    test('regularity labels and the FIGO flag share one threshold', () {
      expect(regularityLabelFor(2), 'Very regular');
      expect(regularityLabelFor(5), 'Fairly regular');
      expect(regularityLabelFor(9), 'Somewhat irregular');
      expect(regularityLabelFor(10), 'Irregular');
      expect(isHighVariation(null), isFalse);
      expect(isHighVariation(figoVariationThresholdDays), isFalse);
      expect(isHighVariation(figoVariationThresholdDays + 1), isTrue);
    });
  });

  group('cross-surface agreement', () {
    // 6 intervals, last-6 spread 10 days (> 9): every surface should fire.
    final anchor = DateTime(2026, 10, 1);
    final starts = startsFrom([24, 24, 24, 24, 24, 34], anchor);
    final cycles = [
      for (var i = 0; i < starts.length; i++) _cycle(i + 1, starts[i]),
    ];

    test('CycleStats, flags, doctor threshold and Home math agree', () {
      final stats = CycleStats.from(cycles);
      expect(stats.variation, 10);
      expect(stats.regularityLabel, regularityLabelFor(stats.variation!));
      expect(stats.regularityLabel, 'Irregular');
      expect(stats.avgPeriod, 5.0);

      // Flag engine uses the same interval list and the same threshold.
      final eval = evaluateIrregularity(
        periodStartsAsc: starts,
        ageRange: AgeRange.adult,
        now: anchor,
      );
      expect(
        eval.flags.where((f) => f.kind == IrregularityFlagKind.highlyVariable),
        hasLength(1),
      );
      expect(isHighVariation(stats.variation), isTrue);

      // Home's average/prediction helper uses the same interval math.
      final periods = [for (final s in starts) PeriodCycle(startDate: s)];
      final plausible = cycleIntervals(
        starts,
        dropNonPositive: true,
      ).where((d) => d >= 20 && d <= 45).toList();
      expect(
        averageCycleLength(periods),
        recentMedian(plausible, averageCycleWindow),
      );

      // The last-6 window is the one the flag engine and doctor PDF cite.
      final range = recentRange(cycleIntervals(starts), variationWindow)!;
      expect(range.longest - range.shortest, stats.variation);
    });

    test('boundary of exactly 9 days: no surface raises the flag', () {
      final boundaryStarts = startsFrom([24, 24, 24, 24, 24, 33], anchor);
      final boundaryCycles = [
        for (var i = 0; i < boundaryStarts.length; i++)
          _cycle(i + 1, boundaryStarts[i]),
      ];
      final stats = CycleStats.from(boundaryCycles);
      expect(stats.variation, figoVariationThresholdDays);
      expect(stats.regularityLabel, 'Somewhat irregular');
      expect(isHighVariation(stats.variation), isFalse);
      final eval = evaluateIrregularity(
        periodStartsAsc: boundaryStarts,
        ageRange: AgeRange.adult,
        now: anchor,
      );
      expect(
        eval.flags.where((f) => f.kind == IrregularityFlagKind.highlyVariable),
        isEmpty,
      );
    });
  });
}
