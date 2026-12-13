/// Cycle Echo — explainable patterns from the user's OWN logged days.
///
/// Hard rules for this module:
/// - no diagnosis, no risk score, no probability, no hormone claim;
/// - every statement carries the exact logged days it came from;
/// - weak evidence is labelled, and missing data says so;
/// - pure Dart: no Flutter, no Drift, no network, no clock reads.
library;

import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// One day of user-entered data, already mapped from the database layer.
class EchoLog {
  const EchoLog({
    required this.date,
    this.mood,
    this.energy,
    this.sleepHours,
    this.symptoms = const <String>[],
  });

  final DateTime date;
  final int? mood;
  final int? energy;
  final double? sleepHours;
  final List<String> symptoms;
}

/// A single piece of evidence: the logged date and what was logged.
class EchoEvidence {
  const EchoEvidence(this.date, this.detail);

  final DateTime date;
  final String detail;
}

/// One explainable observation.
class EchoInsight {
  const EchoInsight({
    required this.id,
    required this.title,
    required this.body,
    required this.confidence,
    required this.evidence,
    required this.suggestion,
  });

  final String id;
  final String title;
  final String body;

  /// 'clear' (4+ days) or 'possible' (2–3 days). Never a probability.
  final String confidence;
  final List<EchoEvidence> evidence;
  final String suggestion;
}

class EchoReport {
  const EchoReport({
    required this.hasEnoughData,
    required this.summary,
    required this.insights,
  });

  final bool hasEnoughData;
  final String summary;
  final List<EchoInsight> insights;
}

double _mean(Iterable<double> values) =>
    values.reduce((a, b) => a + b) / values.length;

/// Builds the report. [periodStarts] may be unsorted; duplicates and
/// out-of-order starts are discarded before phase assignment.
EchoReport buildEchoReport({
  required List<DateTime> periodStarts,
  required List<EchoLog> logs,
  required DateTime now,
  Map<DateTime, int> periodLengthByStart = const {},
}) {
  final today = dateOnly(now);
  final starts = collapsePeriodStarts(
    periodStarts.where((d) => daysBetween(d, today) >= 0),
  );
  final length = averageCycleLength([
    for (final s in starts) PeriodCycle(startDate: s),
  ]);
  final byDay = {
    for (final log in logs)
      if (daysBetween(log.date, today) >= 0) dateOnly(log.date): log,
  };
  final days = byDay.keys.toList()..sort();
  final records = <_Record>[];
  var cycle = -1;
  for (final day in days) {
    while (cycle + 1 < starts.length && !starts[cycle + 1].isAfter(day)) {
      cycle++;
    }
    if (cycle < 0) continue;
    final log = byDay[day]!;
    if (log.mood == null &&
        log.energy == null &&
        log.sleepHours == null &&
        log.symptoms.isEmpty) {
      continue;
    }
    final start = starts[cycle];
    final phase = phaseForDay(
      cycleStart: start,
      date: day,
      cycleLength: length,
      periodLengthDays: periodLengthByStart[start],
    );
    records.add(_Record(log, phase, cycle, daysBetween(start, day) + 1));
  }

  if (records.length < 6 ||
      records.first.cycleIndex == records.last.cycleIndex) {
    return const EchoReport(
      hasEnoughData: false,
      summary:
          'Log at least 6 days across 2 periods. Echo needs your own entries '
          'before it can show a pattern — it invents nothing.',
      insights: <EchoInsight>[],
    );
  }

  final insights = <EchoInsight>[
    ..._moodByPhase(records),
    ..._sleepAndMood(records),
    ..._symptomByPhase(records),
    ..._energyTrend(records),
  ];

  return EchoReport(
    hasEnoughData: true,
    summary: insights.isEmpty
        ? 'No clear pattern yet from ${records.length} logged days. Keep logging — '
              'Echo only reports what is actually in your entries.'
        : '${insights.length} pattern${insights.length == 1 ? '' : 's'} from '
              '${records.length} of your own logged days.',
    insights: insights,
  );
}

class _Record {
  const _Record(this.log, this.phase, this.cycleIndex, this.day);

  final EchoLog log;
  final CyclePhase phase;
  final int cycleIndex;
  final int day;
}

String _confidence(int days) => days >= 4 ? 'clear' : 'possible';

List<EchoInsight> _moodByPhase(List<_Record> records) {
  final allMoods = records
      .where((r) => r.log.mood != null)
      .map((r) => r.log.mood!.toDouble())
      .toList();
  if (allMoods.length < 6) return const [];
  final overall = _mean(allMoods);
  final out = <EchoInsight>[];
  for (final phase in CyclePhase.values) {
    final rows = records
        .where((r) => r.phase == phase && r.log.mood != null)
        .toList();
    if (rows.length < 3) continue;
    final avg = _mean(rows.map((r) => r.log.mood!.toDouble()));
    if ((avg - overall).abs() < 0.6) continue;
    out.add(
      EchoInsight(
        id: 'mood_${phase.name}',
        title: 'Mood and ${phase.displayName.toLowerCase()} phase',
        body:
            'In your logged ${phase.displayName.toLowerCase()} days, your mood '
            'rating averaged ${avg.toStringAsFixed(1)} of 5, versus '
            '${overall.toStringAsFixed(1)} across all your logged days. '
            'That is a pattern in your entries, not a prediction.',
        confidence: _confidence(rows.length),
        evidence: [
          for (final r in records.where((r) => r.log.mood != null))
            EchoEvidence(
              r.log.date,
              'mood ${r.log.mood}/5, day ${r.day} · ${r.phase.displayName}',
            ),
        ],
        suggestion: 'Notice it if it matters to you — it is not a diagnosis.',
      ),
    );
  }
  return out;
}

List<EchoInsight> _sleepAndMood(List<_Record> records) {
  final rows = records
      .where((r) => r.log.sleepHours != null && r.log.mood != null)
      .toList();
  final long = rows.where((r) => r.log.sleepHours! >= 7).toList();
  final short = rows.where((r) => r.log.sleepHours! < 7).toList();
  if (long.length < 3 || short.length < 3) return const [];
  final longAvg = _mean(long.map((r) => r.log.mood!.toDouble()));
  final shortAvg = _mean(short.map((r) => r.log.mood!.toDouble()));
  if ((longAvg - shortAvg).abs() < 0.6) return const [];
  return [
    EchoInsight(
      id: 'sleep_mood',
      title: 'Sleep and your mood ratings',
      body:
          'On days you logged 7 hours or more, your mood averaged '
          '${longAvg.toStringAsFixed(1)} of 5; on shorter-sleep days it '
          'averaged ${shortAvg.toStringAsFixed(1)}. '
          'This is an association in your log, not proof of cause.',
      confidence: _confidence(long.length + short.length),
      evidence: [
        for (final r in rows)
          EchoEvidence(
            r.log.date,
            '${r.log.sleepHours!.toStringAsFixed(1)}h · mood ${r.log.mood}/5',
          ),
      ],
      suggestion: 'You decide what, if anything, to do with that.',
    ),
  ];
}

List<EchoInsight> _symptomByPhase(List<_Record> records) {
  final bySymptom = <String, List<_Record>>{};
  for (final r in records) {
    for (final s in r.log.symptoms) {
      bySymptom.putIfAbsent(s, () => <_Record>[]).add(r);
    }
  }
  final out = <EchoInsight>[];
  for (final entry in bySymptom.entries) {
    for (final phase in CyclePhase.values) {
      final phaseRows = entry.value.where((r) => r.phase == phase).toList();
      final cycles = phaseRows.map((r) => r.cycleIndex).toSet().length;
      if (phaseRows.length < 2 || cycles < 2) continue;
      if (phaseRows.length * 2 <= entry.value.length) continue;
      out.add(
        EchoInsight(
          id: 'symptom_${entry.key}_${phase.name}',
          title: '${entry.key} in your ${phase.displayName.toLowerCase()} days',
          body:
              'You logged ${entry.key} on ${phaseRows.length} '
              '${phase.displayName.toLowerCase()} days across $cycles cycles. '
              'That is how it showed up in your own history — not a symptom '
              'prediction or a medical finding.',
          confidence: _confidence(phaseRows.length),
          evidence: [
            for (final r in phaseRows) EchoEvidence(r.log.date, entry.key),
          ],
          suggestion:
              'Bring these dates to a clinician if you want to discuss them.',
        ),
      );
    }
  }
  return out;
}

List<EchoInsight> _energyTrend(List<_Record> records) {
  final early = records
      .where((r) => r.cycleIndex == 0 && r.log.energy != null)
      .toList();
  final later = records
      .where((r) => r.cycleIndex > 0 && r.log.energy != null)
      .toList();
  if (early.length < 3 || later.length < 3) return const [];
  final a = _mean(early.map((r) => r.log.energy!.toDouble()));
  final b = _mean(later.map((r) => r.log.energy!.toDouble()));
  if ((a - b).abs() < 0.7) return const [];
  return [
    EchoInsight(
      id: 'energy_trend',
      title: 'Energy across your logged cycles',
      body:
          'Your energy rating averaged ${a.toStringAsFixed(1)} of 5 in your '
          'first logged cycle and ${b.toStringAsFixed(1)} in later ones. '
          'Only your own entries were used.',
      confidence: _confidence(early.length + later.length),
      evidence: [
        for (final r in [...early, ...later])
          EchoEvidence(r.log.date, 'energy ${r.log.energy}/5'),
      ],
      suggestion: 'Treat this as a note about your log, not a health verdict.',
    ),
  ];
}
