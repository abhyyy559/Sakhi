/// One pure, dependency-light home for the derived cycle math that used to
/// be recomputed independently in CycleStats, the irregularity flag engine,
/// the doctor-report PDF and the Home stats strip.
///
/// This module is deliberately free of Flutter, Drift and UI imports. Every
/// function is deterministic in its arguments, so all surfaces can share the
/// exact same arithmetic and tests can assert they agree. THE BEHAVIOUR IS
/// INTENTIONALLY UNCHANGED: these are the same formulas, moved to one place.
library;

import 'package:sakhi/core/utils/date_utils.dart';

/// Longest-minus-shortest cycle length (days) above which FIGO calls the
/// cycle irregular. Used by the flag engine, the regularity label and the
/// doctor PDF — one constant, so the three cannot silently diverge.
const int figoVariationThresholdDays = 9;

/// Regularity-label boundaries, matching the historical CycleStats labels.
const int veryRegularMaxVariationDays = 2;
const int fairlyRegularMaxVariationDays = 5;

/// A bleed longer than this many days is treated as corrupt input, not data.
const int maxSanePeriodDays = 14;

/// Window used for the average cycle length (most recent intervals).
const int averageCycleWindow = 3;

/// Window used for the variation / range / average-period computations.
const int variationWindow = 6;

/// Calendar-day difference a -> b, DST-safe. Delegates to the shared date
/// helper so there is a single definition of "one calendar day".
int cycleDaysBetween(DateTime a, DateTime b) => daysBetween(a, b);

/// Consecutive start-to-start intervals (days) from period starts.
///
/// Sorts the starts ascending for defensiveness, exactly as the flag engine
/// and the prediction helpers already did. With the already-ascending lists
/// passed by CycleStats and Home this is a no-op. Times are ignored by
/// [cycleDaysBetween], so two starts on the same day give a zero interval.
///
/// When [dropNonPositive] is true zero/negative gaps are omitted (the
/// prediction helper's guard against duplicate/out-of-order starts). Pass
/// false to keep every gap, as CycleStats and the flag engine do.
List<int> cycleIntervals(
  Iterable<DateTime> periodStarts, {
  bool dropNonPositive = false,
}) {
  final sorted = List<DateTime>.from(periodStarts)
    ..sort((a, b) => a.compareTo(b));
  final intervals = <int>[];
  for (var i = 1; i < sorted.length; i++) {
    final days = cycleDaysBetween(sorted[i - 1], sorted[i]);
    if (!dropNonPositive || days > 0) intervals.add(days);
  }
  return intervals;
}

/// A logged cycle reduced to the two fields the period-length math needs.
class PeriodSpan {
  const PeriodSpan({required this.start, this.end});

  final DateTime start;
  final DateTime? end;
}

/// Inclusive bleed lengths (start..end), keeping only sane values (1..14).
///
/// This is the exact filter CycleStats and the Home stats strip both applied
/// by hand: an end before the start, or an absurdly long bleed, is corrupt
/// input and is dropped. Cycles without an end date contribute nothing.
List<int> sanePeriodLengths(
  Iterable<PeriodSpan> cycles, {
  int maxDays = maxSanePeriodDays,
}) {
  final lengths = <int>[];
  for (final c in cycles) {
    final days = periodLengthForSpan(c, maxDays: maxDays);
    if (days != null) lengths.add(days);
  }
  return lengths;
}

/// Inclusive bleed length for one logged span, or null when the end date is
/// missing or corrupt (end before start, or longer than [maxDays]).
///
/// This is the single definition of "how long was that period" used by the
/// aggregate stats, the calendar's menstrual painting and the phase model.
/// Sharing it is what keeps a logged 2-day period from being painted as a
/// default 5-day bleed on the calendar.
int? periodLengthForSpan(
  PeriodSpan span, {
  int maxDays = maxSanePeriodDays,
}) {
  final end = span.end;
  if (end == null) return null;
  final days = cycleDaysBetween(span.start, end) + 1;
  return days > 0 && days <= maxDays ? days : null;
}

/// Arithmetic mean of the most recent [count] values, or null if empty.
double? recentAverage(List<int> values, int count) {
  if (values.isEmpty) return null;
  final window = values.length > count
      ? values.sublist(values.length - count)
      : values;
  return window.reduce((a, b) => a + b) / window.length;
}

/// Median of the most recent [count] values, or null if empty.
///
/// Unlike the mean, one anomalous interval cannot drag a prediction weeks
/// away from the user's real rhythm. That is exactly how a "55 day" estimate
/// happened when a single bad cycle was logged.
int? recentMedian(List<int> values, int count) {
  if (values.isEmpty) return null;
  final window = values.length > count
      ? values.sublist(values.length - count)
      : List<int>.from(values);
  window.sort();
  final mid = window.length ~/ 2;
  return window.length.isOdd
      ? window[mid]
      : (window[mid - 1] + window[mid]) ~/ 2;
}

/// Shortest/longest of the most recent [count] values, or null if empty.
({int shortest, int longest})? recentRange(List<int> values, int count) {
  if (values.isEmpty) return null;
  final window = values.length > count
      ? values.sublist(values.length - count)
      : values;
  var shortest = window.first;
  var longest = window.first;
  for (final value in window) {
    if (value < shortest) shortest = value;
    if (value > longest) longest = value;
  }
  return (shortest: shortest, longest: longest);
}

/// The FIGO-aligned regularity label for an observed [variation] (days).
String regularityLabelFor(int variation) {
  if (variation <= veryRegularMaxVariationDays) return 'Very regular';
  if (variation <= fairlyRegularMaxVariationDays) return 'Fairly regular';
  if (variation <= figoVariationThresholdDays) return 'Somewhat irregular';
  return 'Irregular';
}

/// True when an observed variation crosses the FIGO "irregular" threshold.
///
/// Shared by the doctor PDF's advisory flag and the flag engine so the two
/// surfaces always fire together.
bool isHighVariation(int? variation) =>
    variation != null && variation > figoVariationThresholdDays;
