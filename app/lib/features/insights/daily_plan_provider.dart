import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_math.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/age_range_provider.dart';
import 'package:sakhi/features/cycle_tracking/domain/daily_plan.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/echo_providers.dart';
import 'package:sakhi/features/health_connect/presentation/providers/health_connect_providers.dart';
import 'package:sakhi/features/insights/plan_feedback.dart';
import 'package:sakhi/features/settings/health_context.dart';

/// Assembles today's plan from local streams only.
///
/// Everything here is read-only except the feedback counts, which are stored
/// in SharedPreferences by [PlanFeedbackNotifier].
final dailyPlanProvider = Provider<DailyPlan>((ref) {
  final now = ref.watch(nowProvider);
  final today = DateTime(now.year, now.month, now.day);
  final cycles = ref.watch(cyclesStreamProvider).value ?? const <Cycle>[];
  final logs = ref.watch(echoDailyLogsProvider).value ?? const <DailyLog>[];
  final symptoms = ref.watch(echoSymptomsProvider).value ?? const <Symptom>[];
  final health = ref.watch(healthContextProvider);
  final feedback = ref.watch(planFeedbackProvider);
  final imported = ref.watch(healthConnectDayContextProvider(today)).value;

  final sortedAsc = collapseCycleEpisodes(
    cycles.where((cycle) => !dateOnly(cycle.startDate).isAfter(today)),
    (cycle) => cycle.startDate,
  );
  if (sortedAsc.isEmpty) {
    return DailyPlan(
      summary:
          'No period logged yet. The plan starts general and becomes yours '
          'after two cycles.',
      basis:
          'General suggestions until there is a cycle and a few logs to '
          'rank against. Nothing medical.',
      items: const [
        PlanCandidate(
          action: PlanAction(
            id: 'walk_10',
            title: 'Take a 10-minute walk after a meal',
            detail:
                'Easy pace. Daylight if you can. Stop earlier if you feel '
                'dizzy.',
            kind: PlanKind.move,
            strength: 0.7,
          ),
          score: 0.7,
          reasons: ['a low-effort start'],
        ),
        PlanCandidate(
          action: PlanAction(
            id: 'log_mood',
            title: 'Log mood and energy once today',
            detail:
                'Ten seconds. Two weeks of this is what makes the pattern '
                'personal instead of generic.',
            kind: PlanKind.track,
            strength: 0.64,
          ),
          score: 0.64,
          reasons: ['it makes the next plan personal'],
        ),
        PlanCandidate(
          action: PlanAction(
            id: 'water_bottle',
            title: 'Keep water within reach',
            detail: 'Fill a bottle now and finish it before evening.',
            kind: PlanKind.eat,
            strength: 0.55,
          ),
          score: 0.55,
          reasons: ['a general baseline'],
        ),
      ],
    );
  }

  final latest = sortedAsc.last;
  final day = daysBetween(latest.startDate, today) + 1;
  final periodLength = periodLengthForSpan(
    PeriodSpan(start: latest.startDate, end: latest.endDate),
  );
  final forecast = ref.watch(forecastProvider);
  final phase = phaseForDay(
    cycleStart: latest.startDate,
    date: today,
    cycleLength: forecast?.length,
    periodLengthDays: periodLength ?? forecast?.bleedDays,
  );

  // Symptoms that belong to a log from the last three calendar days.
  final cutoff = DateTime(today.year, today.month, today.day - 2);
  final dateByLogId = <int, DateTime>{
    for (final log in logs)
      if (!dateOnly(log.date).isAfter(today)) log.id: dateOnly(log.date),
  };
  final recentSymptoms = <String>{
    for (final s in symptoms)
      if (dateByLogId[s.dailyLogId] != null &&
          !dateByLogId[s.dailyLogId]!.isBefore(cutoff))
        s.symptomType,
  };

  DailyLog? latestLog;
  for (final l in logs) {
    final d = dateOnly(l.date);
    if (d.isAfter(today)) continue;
    if (latestLog == null || d.isAfter(dateOnly(latestLog.date))) {
      latestLog = l;
    }
  }

  final flags = evaluateIrregularity(
    periodStartsAsc: [for (final c in sortedAsc) c.startDate],
    ageRange: ref.watch(ageRangeProvider).value,
    now: today,
  ).flags;

  final steps = imported?.steps?.total.round();
  final signals = PlanSignals(
    phase: phase,
    cycleDay: day,
    symptoms: recentSymptoms,
    mood: latestLog?.mood,
    energy: latestLog?.energy,
    sleepHours: latestLog?.sleepHours,
    steps: steps,
    irregular:
        !health.pregnant &&
        flags.any((flag) => flag.kind == IrregularityFlagKind.highlyVariable),
    pregnant: health.pregnant,
    conditions: health.conditions,
    savedCounts: feedback.saved,
    dismissedCounts: feedback.dismissed,
  );

  return buildDailyPlan(signals);
});

/// Convenience for the Home card: the single best action, or null.
final topPlanActionProvider = Provider<PlanCandidate?>((ref) {
  final plan = ref.watch(dailyPlanProvider);
  return plan.items.isEmpty ? null : plan.items.first;
});
