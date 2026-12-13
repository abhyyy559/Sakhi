import 'package:flutter_test/flutter_test.dart';

import 'package:sakhi/features/cycle_tracking/domain/cycle_echo.dart';

EchoLog log(
  int day,
  int month, {
  int? mood,
  int? energy,
  double? sleep,
  List<String> symptoms = const <String>[],
}) => EchoLog(
  date: DateTime(2026, month, day),
  mood: mood,
  energy: energy,
  sleepHours: sleep,
  symptoms: symptoms,
);

void main() {
  final starts = [
    DateTime(2026, 1, 1),
    DateTime(2026, 1, 29),
    DateTime(2026, 2, 26),
  ];

  test('insufficient data says so and invents nothing', () {
    final report = buildEchoReport(
      periodStarts: [starts.first],
      logs: [log(2, 1, mood: 3), log(3, 1, mood: 4), log(4, 1, mood: 2)],
      now: DateTime(2026, 3, 1),
    );
    expect(report.hasEnoughData, isFalse);
    expect(report.insights, isEmpty);
    expect(report.summary, contains('6 days'));
  });

  test('reports explainable patterns with the exact logged evidence', () {
    final logs = <EchoLog>[
      log(1, 1, mood: 2, energy: 5, sleep: 5, symptoms: ['Cramps']),
      log(2, 1, mood: 2, energy: 5, sleep: 5, symptoms: ['Cramps']),
      log(3, 1, mood: 2, energy: 5, sleep: 5),
      log(4, 1, mood: 2, energy: 5, sleep: 5),
      log(10, 1, mood: 5, energy: 3, sleep: 8),
      log(11, 1, mood: 5, energy: 3, sleep: 8),
      log(12, 1, mood: 5, energy: 3, sleep: 8),
      log(13, 1, mood: 5, energy: 3, sleep: 8),
      log(1, 2, mood: 2, energy: 5, sleep: 5, symptoms: ['Cramps']),
    ];
    final report = buildEchoReport(
      periodStarts: starts,
      logs: logs,
      now: DateTime(2026, 3, 1),
    );

    expect(report.hasEnoughData, isTrue);
    final ids = report.insights.map((i) => i.id).toList();
    expect(ids, contains('mood_follicular'));
    expect(ids, contains('mood_menstrual'));
    expect(ids, contains('sleep_mood'));
    expect(ids, contains('symptom_Cramps_menstrual'));
    for (final insight in report.insights) {
      expect(insight.evidence, isNotEmpty);
      expect(
        insight.confidence == 'clear' || insight.confidence == 'possible',
        isTrue,
      );
    }
  });

  test('only historical signal days across distinct episodes count', () {
    final report = buildEchoReport(
      periodStarts: [
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 5),
        DateTime(2026, 2, 1),
      ],
      logs: [
        log(31, 12, mood: 2),
        for (var day = 1; day <= 6; day++) log(day, 1, mood: 3),
        log(1, 2),
        log(4, 2, mood: 2),
      ],
      now: DateTime(2026, 2, 2),
    );
    expect(report.hasEnoughData, isFalse);
  });

  test(
    'evidence uses actual cycle days, complete samples and logged bleed length',
    () {
      final report = buildEchoReport(
        periodStarts: starts,
        periodLengthByStart: {starts.first: 2, starts[1]: 2},
        logs: [
          log(1, 1, mood: 1),
          log(2, 1, mood: 1),
          log(3, 1, mood: 5, symptoms: ['Headache']),
          log(4, 1, mood: 5),
          log(29, 1, mood: 1),
          log(31, 1, mood: 5, symptoms: ['Headache']),
          log(1, 2, mood: 5),
          log(15, 2, mood: 1),
        ],
        now: DateTime(2026, 2, 2),
      );
      final evidence = report.insights
          .singleWhere((i) => i.id == 'mood_follicular')
          .evidence;
      expect(evidence, hasLength(7));
      expect(
        evidence.singleWhere((e) => e.date == DateTime(2026, 1, 31)).detail,
        contains('day 3 · Follicular'),
      );
      expect(
        report.insights.map((i) => i.id),
        contains('symptom_Headache_follicular'),
      );
    },
  );

  test('copy never claims diagnosis, risk score or a hormone measurement', () {
    final logs = <EchoLog>[
      for (var i = 10; i <= 13; i++)
        log(i, 1, mood: 5, sleep: 8, symptoms: ['Cramps']),
      for (var i = 1; i <= 4; i++)
        log(i, 2, mood: 2, sleep: 5, symptoms: ['Cramps']),
    ];
    final report = buildEchoReport(
      periodStarts: starts,
      logs: logs,
      now: DateTime(2026, 3, 1),
    );
    final all = report.insights
        .map((i) => '${i.title} ${i.body} ${i.suggestion}')
        .join('\n')
        .toLowerCase();
    for (final banned in [
      'pcos score',
      'risk score',
      'probability',
      'your estrogen',
      'your progesterone',
      'you have pcos',
      'diagnose you',
      'guaranteed',
    ]) {
      expect(all.contains(banned), isFalse, reason: 'banned phrase: $banned');
    }
  });

  test('same input gives the same report', () {
    final logs = [
      log(10, 1, mood: 5, sleep: 8),
      log(11, 1, mood: 5, sleep: 8),
      log(12, 1, mood: 5, sleep: 8),
      log(1, 2, mood: 2, sleep: 5),
      log(2, 2, mood: 2, sleep: 5),
      log(3, 2, mood: 2, sleep: 5),
    ];
    final a = buildEchoReport(
      periodStarts: starts,
      logs: logs,
      now: DateTime(2026, 3, 1),
    );
    final b = buildEchoReport(
      periodStarts: starts,
      logs: logs,
      now: DateTime(2026, 3, 1),
    );
    expect(a.summary, b.summary);
    expect(a.insights.map((i) => i.id), b.insights.map((i) => i.id));
  });
}
