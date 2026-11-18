import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';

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
    final intervals = cycleIntervals(sortedAsc.map((c) => c.startDate));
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
      cycleCount: sortedAsc.length,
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
  final recent = sortedAsc.reversed.take(limit).toList();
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
        periodDays: recent[i].endDate == null
            ? null
            : cycleDaysBetween(
                    dateOnly(recent[i].startDate),
                    dateOnly(recent[i].endDate!),
                  ) +
                1,
        isLatest: i == 0,
      ),
  ];
}
