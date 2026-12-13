/// On-device, explainable insight ranking for Sakhi.
///
/// This is deliberately **not** a cloud recommendation model, not a medical
/// engine, and not a cross-user algorithm. It reads only the user's own
/// on-device logs, applies deterministic rules, and ranks what it finds with
/// a transparent score:
///
///     score = relevance × novelty × confidence × recency
///
/// - **relevance** — how much this observation matters for this person
///   (safety/context outranks a restated average).
/// - **novelty** — how much it adds beyond a number the user already sees
///   on the stats strip. A plain "your average is 28 days" scores low.
/// - **confidence** — how much evidence backs it: `early` (1–2 points),
///   `emerging` (3–4), `clear` (5+ or a rule with a data gate).
/// - **recency** — exponential-ish decay from the observation date, so a
///   stale pattern sinks instead of repeating forever.
///
/// A diversity cap keeps the feed from becoming six variations of the same
/// cycle-length card. Every insight carries its evidence string, and every
/// card is labelled **not medical advice**. Nothing is uploaded, and no
/// statement claims a diagnosis, a probability, or a measured hormone level.
library;

import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';

/// A period record reduced to what the insight engine needs.
///
/// Deliberately not the Drift `Cycle` type: keeping the domain layer free of
/// database imports is what lets this engine run in plain Dart tests.
class InsightCycle {
  const InsightCycle({required this.start, this.end});

  final DateTime start;
  final DateTime? end;
}

/// User-declared context that changes what is safe or relevant to show.
///
/// Everything here is optional and local. Sakhi never interprets a condition
/// and never turns it into a diagnosis; the engine only uses it to adjust
/// copy and to avoid unsafe movement suggestions elsewhere in the app.
class HealthContext {
  const HealthContext({
    this.ready = true,
    this.pregnant = false,
    this.conditions = const <String>{},
  });

  final bool ready;
  final bool pregnant;

  /// Human-readable self-reported labels, e.g. `{'PCOS', 'Endometriosis'}`.
  final Set<String> conditions;

  HealthContext copyWith({bool? pregnant, Set<String>? conditions}) =>
      HealthContext(
        pregnant: pregnant ?? this.pregnant,
        conditions: conditions ?? this.conditions,
      );
}

/// What kind of card this is. Used for ordering and for the diversity cap.
enum InsightCategory { safety, context, cycle, symptom, phase, logging }

/// Evidence strength. Never a probability or a risk score.
enum InsightConfidence { early, emerging, clear }

extension InsightConfidenceWeight on InsightConfidence {
  double get weight => switch (this) {
    InsightConfidence.early => 0.45,
    InsightConfidence.emerging => 0.70,
    InsightConfidence.clear => 0.90,
  };

  String get label => switch (this) {
    InsightConfidence.early => 'Early signal',
    InsightConfidence.emerging => 'Emerging pattern',
    InsightConfidence.clear => 'Clear pattern',
  };
}

/// One ranked, explainable observation.
class Insight {
  const Insight({
    required this.id,
    required this.category,
    required this.title,
    required this.body,
    required this.evidence,
    required this.confidence,
    required this.relevance,
    required this.novelty,
    required this.ageDays,
    required this.priority,
    this.actionLabel,
    this.actionRoute,
  });

  final String id;
  final InsightCategory category;
  final String title;
  final String body;

  /// The exact basis, e.g. "3 logged periods · 6 check-ins".
  final String evidence;
  final InsightConfidence confidence;

  /// 0..1, how much this matters for this person.
  final double relevance;

  /// 0..1, how much this adds beyond the raw stats.
  final double novelty;

  /// Days between the observation and "now"; drives [recencyWeight].
  final int ageDays;

  /// Tie-breaker and safety ordering (higher = shown first when scores tie).
  final int priority;

  final String? actionLabel;
  final String? actionRoute;

  /// Decay from 1.0 (today) towards 0.2 (very old).
  double get recencyWeight {
    final raw = 1 / (1 + ageDays / 45);
    return raw.clamp(0.2, 1.0);
  }

  /// The documented ranking score. Exposed so tests and the UI can explain it.
  double get score => relevance * novelty * confidence.weight * recencyWeight;
}

/// The ranked feed plus the counts used to build it.
class InsightFeed {
  const InsightFeed({
    required this.insights,
    required this.loggedCycles,
    required this.loggedSymptomDays,
  });

  final List<Insight> insights;
  final int loggedCycles;
  final int loggedSymptomDays;

  bool get isEmpty => insights.isEmpty;

  Insight? get top => insights.isEmpty ? null : insights.first;
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

int _daysSince(DateTime date, DateTime now) {
  final a = _dateOnly(date);
  final b = _dateOnly(now);
  return cycleDaysBetween(a, b);
}

/// Builds the ranked feed from on-device data only.
///
/// [cycles] may be unsorted and may contain duplicate starts; they are
/// cleaned with the same helpers the stats, calendar and flags use, so the
/// feed can never disagree with the numbers shown elsewhere.
///
/// [symptomCounts] maps canonical symptom ids to the number of logged days.
/// [lastLogDate] is the most recent daily check-in, when known.
InsightFeed buildInsightFeed({
  required List<InsightCycle> cycles,
  required Map<String, int> symptomCounts,
  required DateTime now,
  AgeRange? ageRange,
  HealthContext health = const HealthContext(),
  DateTime? lastLogDate,
}) {
  final sorted =
      cycles.where((c) => !_dateOnly(c.start).isAfter(_dateOnly(now))).toList()
        ..sort((a, b) => a.start.compareTo(b.start));
  final spans = sorted
      .map((c) => PeriodSpan(start: c.start, end: c.end))
      .toList();
  final starts = collapsePeriodStarts(sorted.map((c) => c.start));
  final intervals = cycleIntervals(starts, dropNonPositive: true);
  final periodLengths = sanePeriodLengths(spans);
  final avgPeriod = recentAverage(periodLengths, variationWindow);
  final latestStart = starts.isEmpty ? null : starts.last;
  final latestCycle = starts.isEmpty
      ? null
      : sorted.firstWhere((c) => _dateOnly(c.start) == starts.last);

  final insights = <Insight>[];

  void add(Insight insight) => insights.add(insight);

  // 1. Pregnancy mode. Pausing predictions is the honest behaviour; the
  //    card also explains why the movement library changes.
  if (health.pregnant) {
    add(
      Insight(
        id: 'pregnancy_mode',
        category: InsightCategory.context,
        title: 'Pregnancy mode is on',
        body:
            'Sakhi has paused period and fertile-window predictions while '
            'you are pregnant. Keep logging how you feel — your history is '
            'still useful at appointments. The movement library also hides '
            'positions that are usually avoided in pregnancy. This is '
            'general information, not medical advice.',
        evidence: 'You told Sakhi you are pregnant.',
        confidence: InsightConfidence.clear,
        relevance: 1,
        novelty: 0.9,
        ageDays: 0,
        priority: 100,
        actionLabel: 'Open movement library',
        actionRoute: '/wellness',
      ),
    );
  }

  // 2. Self-reported conditions: context, never interpretation.
  if (health.conditions.isNotEmpty) {
    final names = (health.conditions.toList()..sort()).join(', ');
    add(
      Insight(
        id: 'condition_context',
        category: InsightCategory.context,
        title: 'Your condition is context, not a diagnosis',
        body:
            'You shared $names. Sakhi does not interpret or diagnose '
            'conditions. What it can do is keep your logged patterns and a '
            'one-page summary ready for a clinician. Nothing here is medical '
            'advice, and nothing is uploaded.',
        evidence: 'Self-reported in Sakhi.',
        confidence: InsightConfidence.clear,
        relevance: 0.95,
        novelty: 0.8,
        ageDays: 0,
        priority: 98,
      ),
    );
  }

  // 3. Adolescent guard: early cycles vary, and flagging them would
  //    overdiagnose. This is education plus a clear "when to ask" line.
  if (ageRange == AgeRange.under18) {
    add(
      Insight(
        id: 'adolescent_rhythm',
        category: InsightCategory.context,
        title: 'Early cycles are still finding their rhythm',
        body:
            'In the first few years after your first period, cycle length '
            'can vary a lot — that is common. Keep logging. If a cycle goes '
            'past 90 days, or bleeding is very heavy, it is worth talking to '
            'a doctor. Sakhi is not medical advice.',
        evidence: 'You shared that you are under 18.',
        confidence: InsightConfidence.clear,
        relevance: 0.9,
        novelty: 0.7,
        ageDays: 0,
        priority: 96,
      ),
    );
  }

  // 4. FIGO-aligned irregularity flags (already conservative and gated).
  final evaluation = evaluateIrregularity(
    periodStartsAsc: starts,
    ageRange: ageRange,
    now: now,
  );
  for (final flag in evaluation.flags) {
    add(
      Insight(
        id: 'flag_${flag.kind.name}',
        category: InsightCategory.safety,
        title: flag.title,
        body: flag.body,
        evidence: '${evaluation.completeCycles} complete cycles in your logs.',
        confidence: InsightConfidence.clear,
        relevance: 0.95,
        novelty: 0.85,
        ageDays: latestStart == null ? 0 : _daysSince(latestStart, now),
        priority: 92,
      ),
    );
  }

  // 5. Bleeding length, compared with the sourced typical range (2–7 days).
  if (avgPeriod != null && periodLengths.length >= 2) {
    final n = periodLengths.length;
    final rounded = avgPeriod.toStringAsFixed(1);
    if (avgPeriod > 7) {
      add(
        Insight(
          id: 'long_bleed',
          category: InsightCategory.safety,
          title: 'Your logged bleeds run longer than typical',
          body:
              'Typical bleeding is about 2–7 days. Yours averages $rounded '
              'days across $n logged periods. Longer bleeding is worth '
              'mentioning to a clinician — it is not a diagnosis, and Sakhi '
              'cannot tell you the cause. This is not medical advice.',
          evidence: '$n logged periods · average $rounded days.',
          confidence: InsightConfidence.clear,
          relevance: 0.95,
          novelty: 0.9,
          ageDays: latestStart == null ? 0 : _daysSince(latestStart, now),
          priority: 91,
        ),
      );
    } else if (avgPeriod < 2.5) {
      add(
        Insight(
          id: 'short_bleed',
          category: InsightCategory.cycle,
          title: 'Your logged bleeds are short',
          body:
              'Your bleeds average $rounded days across $n logged periods. '
              'Short bleeds can simply be your normal. If they are new, much '
              'lighter than usual, or come with pain, mention it to a '
              'clinician. Sakhi is not medical advice.',
          evidence: '$n logged periods · average $rounded days.',
          confidence: n >= 3
              ? InsightConfidence.clear
              : InsightConfidence.emerging,
          relevance: 0.75,
          novelty: 0.8,
          ageDays: latestStart == null ? 0 : _daysSince(latestStart, now),
          priority: 74,
        ),
      );
    }
  }

  // 6. A real trend, only when there are enough intervals to compare.
  if (intervals.length >= 6) {
    final recent = intervals.sublist(intervals.length - 3);
    final previous = intervals.sublist(
      intervals.length - 6,
      intervals.length - 3,
    );
    final recentAvg = recent.reduce((a, b) => a + b) / recent.length;
    final previousAvg = previous.reduce((a, b) => a + b) / previous.length;
    final shift = recentAvg - previousAvg;
    if (shift.abs() >= 3) {
      final longer = shift > 0;
      add(
        Insight(
          id: 'cycle_trend',
          category: InsightCategory.cycle,
          title:
              'Your recent cycles are running ${longer ? 'longer' : 'shorter'}',
          body:
              'Your last three cycles averaged ${recentAvg.toStringAsFixed(1)} '
              'days, compared with ${previousAvg.toStringAsFixed(1)} days '
              'before that. Bodies shift for many reasons — stress, illness, '
              'travel, or a contraception change. Keep logging; if the change '
              'persists, bring the history to a clinician. Not medical advice.',
          evidence: '6+ logged cycles · 3 vs 3 comparison.',
          confidence: InsightConfidence.emerging,
          relevance: 0.8,
          novelty: 0.8,
          ageDays: latestStart == null ? 0 : _daysSince(latestStart, now),
          priority: 60,
        ),
      );
    }
  }

  // 7. Most-logged symptom. Counts are evidence, not a cause.
  if (symptomCounts.isNotEmpty) {
    final sortedSymptoms = symptomCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top = sortedSymptoms.first;
    final count = top.value;
    if (count >= 2) {
      add(
        Insight(
          id: 'top_symptom_${top.key}',
          category: InsightCategory.symptom,
          title: '${top.key} is your most-logged symptom',
          body:
              'You have logged ${top.key.toLowerCase()} on $count '
              'day${count == 1 ? '' : 's'}. Patterns are more useful than '
              'single days — Sakhi shows what is in your logs, not a cause. '
              'If a symptom is severe or changes your daily life, talk to a '
              'clinician. This is not medical advice.',
          evidence: '$count daily check-ins.',
          confidence: count >= 5
              ? InsightConfidence.clear
              : count >= 3
              ? InsightConfidence.emerging
              : InsightConfidence.early,
          relevance: 0.65,
          novelty: 0.7,
          ageDays: lastLogDate == null ? 0 : _daysSince(lastLogDate, now),
          priority: 50,
        ),
      );
    }
  }

  // 8. Today's phase, with honest hormone wording ("typical", not measured).
  if (health.ready &&
      !health.pregnant &&
      latestStart != null &&
      latestCycle != null) {
    final bleed = periodLengthForSpan(
      PeriodSpan(start: latestCycle.start, end: latestCycle.end),
    );
    final phase = phaseForDay(
      cycleStart: latestStart,
      cycleLength: averageCycleLength(
        sorted.map((c) => PeriodCycle(startDate: c.start)).toList(),
      ),
      date: now,
      periodLengthDays: bleed ?? avgPeriod?.round(),
    );
    final day = _daysSince(latestStart, now) + 1;
    add(
      Insight(
        id: 'phase_${phase.name}',
        category: InsightCategory.phase,
        title: 'Estimated phase · ${phase.displayName}',
        body: _phaseEducation(phase),
        evidence: 'Day $day, counted from your last logged period.',
        confidence: InsightConfidence.clear,
        relevance: 0.6,
        novelty: 0.45,
        ageDays: 0,
        priority: 40,
        actionLabel: 'See the typical hormone curve',
        actionRoute: '/hormones?phase=${phase.name}',
      ),
    );
  }

  // 9. A gentle check-in nudge. No streak shaming, no "you missed" language.
  if (lastLogDate == null) {
    add(
      Insight(
        id: 'first_log',
        category: InsightCategory.logging,
        title: 'Your first check-in takes about 20 seconds',
        body:
            'Log how you feel today — mood, energy, sleep, symptoms. You can '
            'skip anything you do not want to answer, and nothing leaves your '
            'phone. A few days of entries is enough for Sakhi to start '
            'showing your own patterns. This is not medical advice.',
        evidence: 'No daily check-ins yet.',
        confidence: InsightConfidence.clear,
        relevance: 0.85,
        novelty: 0.9,
        ageDays: 0,
        priority: 80,
        actionLabel: 'Log today',
        actionRoute: '/log',
      ),
    );
  } else {
    final gap = _daysSince(lastLogDate, now);
    if (gap >= 3) {
      add(
        Insight(
          id: 'log_gap',
          category: InsightCategory.logging,
          title: 'Your log is waiting — no pressure',
          body:
              'It has been $gap days since your last check-in. A 20-second '
              'entry keeps your predictions honest, and you can skip any '
              'question you do not feel like answering. Everything stays on '
              'this phone. This is not medical advice.',
          evidence: 'Last check-in: ${_shortDate(lastLogDate)}.',
          confidence: InsightConfidence.clear,
          relevance: 0.8,
          novelty: 0.85,
          ageDays: 0,
          priority: 78,
          actionLabel: 'Log today',
          actionRoute: '/log',
        ),
      );
    }
  }

  // Rank by the documented score, then apply a diversity cap: at most two
  // cards per category, so the feed does not repeat one theme six times.
  insights.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    return b.priority.compareTo(a.priority);
  });

  final picked = <Insight>[];
  final perCategory = <InsightCategory, int>{};
  for (final insight in insights) {
    final used = perCategory[insight.category] ?? 0;
    if (used >= 2) continue;
    perCategory[insight.category] = used + 1;
    picked.add(insight);
    if (picked.length == 6) break;
  }

  return InsightFeed(
    insights: picked,
    loggedCycles: starts.length,
    loggedSymptomDays: symptomCounts.values.fold(0, (a, b) => a + b),
  );
}

String _shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]}';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _phaseEducation(CyclePhase phase) => switch (phase) {
  CyclePhase.menstrual =>
    'Bleeding is the visible part of the cycle. Energy often feels lower for '
        'some people; rest and iron-rich food can help you feel steadier. '
        'Hormone levels here are typical patterns, not measurements. This is '
        'general information, not medical advice.',
  CyclePhase.follicular =>
    'Estrogen typically rises after bleeding, and many people notice more '
        'energy. It is a common time to schedule harder workouts if that feels '
        'good. Sakhi does not measure your hormones — this is a typical '
        'pattern, not medical advice.',
  CyclePhase.ovulatory =>
    'An LH surge typically triggers ovulation around the middle of the cycle. '
        'Sakhi estimates this window from your dates; it does not measure '
        'hormones or confirm ovulation. This is not medical advice.',
  CyclePhase.luteal =>
    'Progesterone typically rises in the second half of the cycle. Some '
        'people notice PMS-type changes in mood, appetite, or sleep. If '
        'symptoms are severe, that is worth discussing with a clinician. '
        'Hormone levels here are typical patterns, not measurements. This is '
        'general information, not medical advice.',
};
