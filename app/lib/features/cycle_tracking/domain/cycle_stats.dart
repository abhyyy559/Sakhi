import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/utils/date_utils.dart';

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
    final intervals = <int>[];
    for (var i = 1; i < sortedAsc.length; i++) {
      intervals.add(
        daysBetween(sortedAsc[i - 1].startDate, sortedAsc[i].startDate),
      );
    }

    final periodLengths = <int>[];
    for (final c in sortedAsc) {
      if (c.endDate != null) {
        final days = daysBetween(c.startDate, c.endDate!) + 1;
        // Sane range only: an end date before the start (or an absurdly long
        // bleed) is corrupt input, not data. Home's stats apply the same
        // filter so both surfaces always agree.
        if (days > 0 && days <= 14) periodLengths.add(days);
      }
    }

    int? avgCycle;
    int? shortest;
    int? longest;
    int? variation;
    String regularityLabel = 'Not enough data';
    String regularityDetail = 'Log 2+ periods';
    if (intervals.isNotEmpty) {
      final recent = intervals.length > 3
          ? intervals.sublist(intervals.length - 3)
          : intervals;
      avgCycle = (recent.reduce((a, b) => a + b) / recent.length).round();
      final window = intervals.length > 6
          ? intervals.sublist(intervals.length - 6)
          : intervals;
      shortest = window.reduce((a, b) => a < b ? a : b);
      longest = window.reduce((a, b) => a > b ? a : b);
      variation = longest - shortest;
      if (variation <= 2) {
        regularityLabel = 'Very regular';
      } else if (variation <= 5) {
        regularityLabel = 'Fairly regular';
      } else if (variation <= 9) {
        // FIGO threshold used by the flag engine and the doctor PDF is
        // "variation > 9 days = irregular" — the label must agree with it,
        // otherwise Insights says "Irregular" while no flag fires.
        regularityLabel = 'Somewhat irregular';
      } else {
        regularityLabel = 'Irregular';
      }
      regularityDetail = '±$variation days';
    }

    double? avgPeriod;
    if (periodLengths.isNotEmpty) {
      final recent = periodLengths.length > 6
          ? periodLengths.sublist(periodLengths.length - 6)
          : periodLengths;
      avgPeriod = recent.reduce((a, b) => a + b) / recent.length;
    }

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
            : daysBetween(
                dateOnly(recent[i].startDate),
                dateOnly(recent[i - 1].startDate),
              ),
        periodDays: recent[i].endDate == null
            ? null
            : daysBetween(
                    dateOnly(recent[i].startDate),
                    dateOnly(recent[i].endDate!),
                  ) +
                  1,
        isLatest: i == 0,
      ),
  ];
}
