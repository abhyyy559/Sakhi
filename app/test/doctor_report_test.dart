import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_stats.dart';
import 'package:sakhi/features/cycle_tracking/domain/doctor_report.dart';

/// pdftotext is a system binary, not a Dart dependency: skip the
/// text-extraction tests gracefully where it is unavailable (e.g. CI
/// without poppler-utils). Locally it verifies the rendered glyphs.
final bool _hasPdftotext = (() {
  try {
    return Process.runSync('which', ['pdftotext']).exitCode == 0;
  } catch (_) {
    return false;
  }
})();

Future<String> _pdfText(List<int> bytes) async {
  final dir = await Directory.systemTemp.createTemp('sakhi_pdf_test');
  addTearDown(() => dir.delete(recursive: true));
  final file = File('${dir.path}/report.pdf');
  await file.writeAsBytes(bytes, flush: true);
  final result = await Process.run('pdftotext', [file.path, '-']);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return result.stdout as String;
}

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

    test('empty stats render a plain-text message, not dash cells', () async {
      final data = DoctorReportData(
        generatedAt: DateTime(2026, 9, 26),
        stats: CycleStats(
          avgCycle: null,
          avgPeriod: null,
          shortest: null,
          longest: null,
          regularityLabel: 'Not enough data',
          regularityDetail: 'Log 2+ periods',
          cycleCount: 0,
          variation: null,
        ),
        history: const [],
        symptomCounts: const {},
      );
      final bytes = await buildDoctorReportPdf(data);
      final text = await _pdfText(bytes);
      expect(text, contains('Not enough data yet'));
      expect(text, contains('log 2-3 cycles'));
    }, skip: !_hasPdftotext);

    test('ongoing latest period shows days-so-far label', () async {
      final data = DoctorReportData(
        generatedAt: DateTime(2026, 9, 26),
        stats: CycleStats(
          avgCycle: null,
          avgPeriod: 5.0,
          shortest: null,
          longest: null,
          regularityLabel: 'Not enough data',
          regularityDetail: 'Log 2+ periods',
          cycleCount: 1,
          variation: null,
        ),
        history: [
          CycleHistoryRow(
            startDate: DateTime(2026, 9, 24),
            cycleLengthDays: null,
            periodDays: null,
            isLatest: true,
          ),
        ],
        symptomCounts: const {},
      );
      final bytes = await buildDoctorReportPdf(data);
      final text = await _pdfText(bytes);
      expect(text, contains('ongoing (3 days so far)'));
    }, skip: !_hasPdftotext);

    test('generates a valid summary with high variation', () async {
      final bytes = await buildDoctorReportPdf(_sampleData(variation: 12));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(2000));
    });

    test(
      'shares observed numbers and keeps irregularity flags in Insights',
      () async {
        final bytes = await buildDoctorReportPdf(_sampleData(variation: 12));
        final text = await _pdfText(bytes);
        expect(text, contains('26-38 days'));
        expect(text, isNot(contains('Irregular')));
        expect(text, isNot(contains('across the last 6 cycles')));
        expect(text, isNot(contains('Consider discussing')));
        expect(text, contains('not medical advice'));
        expect(text, isNot(contains('more than 8 days')));
      },
      skip: !_hasPdftotext,
    );

    test('variation of exactly 9 days shows no irregularity note', () async {
      final bytes = await buildDoctorReportPdf(_sampleData(variation: 9));
      final text = await _pdfText(bytes);
      expect(text, isNot(contains('more than 9 days')));
      expect(text, isNot(contains('observed range')));
    }, skip: !_hasPdftotext);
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
