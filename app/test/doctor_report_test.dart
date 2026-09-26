import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_stats.dart';
import 'package:sakhi/features/cycle_tracking/domain/doctor_report.dart';

DoctorReportData _sampleData({int variation = 6}) {
  final stats = CycleStats(
    avgCycle: 28,
    avgPeriod: 5.0,
    shortest: 26,
    longest: 26 + variation,
    regularityLabel: variation > 8 ? 'Irregular' : 'Fairly regular',
    regularityDetail: '±$variation days',
    cycleCount: 4,
    variation: variation,
  );
  return DoctorReportData(
    generatedAt: DateTime(2026, 9, 26),
    stats: stats,
    history: [
      CycleHistoryRow(
        startDate: DateTime(2026, 9, 1),
        cycleLengthDays: null,
        periodDays: 5,
        isLatest: true,
      ),
      CycleHistoryRow(
        startDate: DateTime(2026, 8, 4),
        cycleLengthDays: 28,
        periodDays: 5,
        isLatest: false,
      ),
      CycleHistoryRow(
        startDate: DateTime(2026, 7, 7),
        cycleLengthDays: 28,
        periodDays: 4,
        isLatest: false,
      ),
    ],
    symptomCounts: {'Cramps': 6, 'Headache': 3, 'Fatigue': 2},
  );
}

void main() {
  group('buildDoctorReportPdf', () {
    test('produces a valid PDF', () async {
      final bytes = await buildDoctorReportPdf(_sampleData());
      expect(bytes.length, greaterThan(2000));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });

    test('works with no symptoms and a single cycle', () async {
      final data = DoctorReportData(
        generatedAt: DateTime(2026, 9, 26),
        stats: CycleStats(
          avgCycle: null,
          avgPeriod: null,
          shortest: null,
          longest: null,
          regularityLabel: 'Not enough data',
          regularityDetail: 'Log 2+ periods',
          cycleCount: 1,
          variation: null,
        ),
        history: [
          CycleHistoryRow(
            startDate: DateTime(2026, 9, 1),
            cycleLengthDays: null,
            periodDays: null,
            isLatest: true,
          ),
        ],
        symptomCounts: const {},
      );
      final bytes = await buildDoctorReportPdf(data);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });

    test('high variation still generates (talk-to-doctor flag path)', () async {
      final bytes = await buildDoctorReportPdf(_sampleData(variation: 12));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(2000));
    });
  });

  group('cycleHistoryRows', () {
    test('newest-first with derived lengths', () {
      final rows = cycleHistoryRows([
        Cycle(
          id: 1,
          startDate: DateTime(2026, 7, 7),
          createdAt: DateTime(2026, 7, 7),
          updatedAt: DateTime(2026, 7, 7),
        ),
        Cycle(
          id: 2,
          startDate: DateTime(2026, 8, 4),
          endDate: DateTime(2026, 8, 8),
          createdAt: DateTime(2026, 8, 4),
          updatedAt: DateTime(2026, 8, 4),
        ),
      ]);
      expect(rows.length, 2);
      expect(rows.first.startDate, DateTime(2026, 8, 4));
      expect(rows.first.isLatest, isTrue);
      expect(rows.first.cycleLengthDays, isNull); // newest has no next start
      expect(rows.first.periodDays, 5);
      expect(rows.last.cycleLengthDays, 28);
    });
  });
}
