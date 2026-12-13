import 'package:sakhi/core/utils/date_utils.dart';

import 'cycle_math.dart';
import 'cycle_phase.dart';

/// Describes evidence behind a date estimate, never a probability.
enum ForecastEvidence { learning, variable, consistent }

/// One as-of snapshot for all surfaces. Only information already logged by
/// that date can affect the result, even after restoring an old backup.
class CycleForecast {
  const CycleForecast._({
    required this.start,
    required this.loggedBleed,
    required this.length,
    required this.bleedDays,
    required this.samples,
    required this.excluded,
    required this.spread,
    required this.meanError,
    required this.halfWidth,
  });

  final DateTime start;
  final int? loggedBleed;
  final int length, bleedDays, excluded, spread, halfWidth;
  final List<int> samples;

  /// Mean absolute error of up to six rolling, one-step-ahead predictions.
  /// The initial default and intervals outside the model are excluded.
  final double? meanError;
  DateTime get expected => calendarOffset(start, length);
  DateTime get earliest => calendarOffset(expected, -halfWidth);
  DateTime get latest => calendarOffset(expected, halfWidth);
  ForecastEvidence get evidence {
    if (samples.length < 3) return ForecastEvidence.learning;
    if (excluded > 0 || spread > fairlyRegularMaxVariationDays) {
      return ForecastEvidence.variable;
    }
    return ForecastEvidence.consistent;
  }

  static CycleForecast? from(Iterable<PeriodCycle> history, DateTime asOf) {
    final today = dateOnly(asOf);
    final rows =
        history.where((c) => !dateOnly(c.startDate).isAfter(today)).toList()
          ..sort((a, b) => a.startDate.compareTo(b.startDate));
    if (rows.isEmpty) return null;
    final starts = collapsePeriodStarts(rows.map((c) => c.startDate));
    final ends = <DateTime, int>{};
    final keys = starts.toSet();
    for (final row in rows) {
      final start = dateOnly(row.startDate);
      if (!keys.contains(start) ||
          row.endDate == null ||
          dateOnly(row.endDate!).isAfter(today)) {
        continue;
      }
      final days = periodLengthForSpan(
        PeriodSpan(start: start, end: row.endDate),
      );
      if (days != null && days > (ends[start] ?? 0)) ends[start] = days;
    }
    final lengths = cycleIntervals(starts);
    final recent = lengths.reversed.take(variationWindow).toList().reversed;
    final sample = recent.where(isModelInterval).toList();
    final excluded = recent.length - sample.length;
    final length = averageCycleLength(rows);
    final range = recentRange(sample, variationWindow);
    final spread = range == null ? 0 : range.longest - range.shortest;
    final prior = <int>[];
    final errors = <int>[];
    for (final gap in lengths.where(isModelInterval)) {
      final guess = recentMedian(prior, averageCycleWindow);
      if (guess != null) errors.add((guess - gap).abs());
      prior.add(gap);
    }
    final error = recentAverage(errors, variationWindow);
    // Heuristic planning band. Widen for sparse or excluded history and
    // recent variability. It has no clinical coverage interpretation.
    final width = [
      2,
      if (sample.length < 3 || excluded > 0) 5,
      (spread / 2).ceil(),
      (error ?? 0).ceil(),
    ].reduce((a, b) => a > b ? a : b);
    return CycleForecast._(
      start: starts.last,
      loggedBleed: ends[starts.last],
      length: length,
      bleedDays:
          recentAverage(ends.values.toList(), variationWindow)?.round() ?? 5,
      samples: List.unmodifiable(sample),
      excluded: excluded,
      spread: spread,
      meanError: error,
      halfWidth: width,
    );
  }
}
