import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// Cycle statistics computed from consecutive period starts.
///
/// Shared by the Insights screen and the doctor-visit PDF export so both
/// always agree on the numbers.
class CycleStats {
  CycleStats({
    required this.avgCycle,
    required this.avgPeriod,
    required this.shortest,
    required this.longest,
    required this.regularityLabel,
    required this.regularityDetail,
    required this.cycleCount,
    required this.variation,
  });

  final int? avgCycle;
  final double? avgPeriod;
  final int? shortest;
  final int? longest;
  final String regularityLabel;
  final String regularityDetail;
  final int cycleCount;

  /// Longest minus shortest cycle length (days) in the recent window.
  final int? variation;

  static CycleStats from(List<Cycle> sortedAsc) {
    // All derived arithmetic lives in cycle_math so this surface cannot
    // drift from the flag engine, the doctor PDF or the Home stats strip.
    // Duplicate starts and starts inside one bleeding episode (e.g. Oct 31 +
    // Nov 6) are corrupt input, not a 6-day cycle: keep the flag engine and
    // this stats surface on the same cleaned gaps.
    final starts = collapsePeriodStarts(sortedAsc.map((c) => c.startDate));
    final intervals = cycleIntervals(starts, dropNonPositive: true);
    final periodLengths = sanePeriodLengths(
      sortedAsc.map((c) => PeriodSpan(start: c.startDate, end: c.endDate)),
    );

    int? avgCycle;
    int? shortest;
    int? longest;
    int? variation;
    String regularityLabel = 'Not enough data';
    String regularityDetail = 'Log 2+ periods';
    final avg = recentAverage(intervals, averageCycleWindow);
    if (avg != null) {
      avgCycle = avg.round();
      final range = recentRange(intervals, variationWindow)!;
      shortest = range.shortest;
      longest = range.longest;
      variation = longest - shortest;
      // FIGO threshold is defined once in cycle_math; the label therefore
      // always agrees with the flag engine and the doctor PDF.
      regularityLabel = regularityLabelFor(variation);
      regularityDetail = '±$variation days';
    }

    final avgPeriod = recentAverage(periodLengths, variationWindow);

    return CycleStats(
      avgCycle: avgCycle,
      avgPeriod: avgPeriod,
      shortest: shortest,
      longest: longest,
      regularityLabel: regularityLabel,
      regularityDetail: regularityDetail,
      cycleCount: starts.length,
      variation: variation,
    );
  }
}

/// One row of the cycle-history table: a logged period and the lengths
/// derived from it and the next (newer) period start.
class CycleHistoryRow {
  CycleHistoryRow({
    required this.startDate,
    required this.cycleLengthDays,
    required this.periodDays,
    required this.isLatest,
  });

  final DateTime startDate;
  final int? cycleLengthDays;
  final int? periodDays;
  final bool isLatest;
}

/// Builds newest-first history rows (up to [limit]) from ascending cycles.
List<CycleHistoryRow> cycleHistoryRows(
  List<Cycle> sortedAsc, {
  int limit = 12,
}) {
  // Hide starts that belong to an existing bleeding episode (duplicate or
  // mistyped), otherwise the table shows a six-day "cycle" row.
  final keptStarts = collapsePeriodStarts(sortedAsc.map((c) => c.startDate))
      .toSet();
  final cycles = sortedAsc
      .where((c) => keptStarts.contains(dateOnly(c.startDate)))
      .toList();
  final recent = cycles.reversed.take(limit).toList();
  return [
    for (var i = 0; i < recent.length; i++)
      CycleHistoryRow(
        startDate: dateOnly(recent[i].startDate),
        cycleLengthDays: i == 0
            ? null
            : cycleDaysBetween(
                dateOnly(recent[i].startDate),
                dateOnly(recent[i - 1].startDate),
              ),
        periodDays: _saneHistoryPeriodDays(
          recent[i].startDate,
          recent[i].endDate,
        ),
        isLatest: i == 0,
      ),
  ];
}

/// Inclusive bleed length for the history table, or null when the end date
/// is missing or corrupt. Uses the same 1..[maxSanePeriodDays] cap as the
/// aggregate stats so a bad `endDate` cannot render "2000 days" in the
/// history table or the doctor PDF.
int? _saneHistoryPeriodDays(DateTime start, DateTime? end) {
  if (end == null) return null;
  final days = cycleDaysBetween(dateOnly(start), dateOnly(end)) + 1;
  return days > 0 && days <= maxSanePeriodDays ? days : null;
}
