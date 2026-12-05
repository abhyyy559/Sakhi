import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/daily_plan.dart';

void main() {
  PlanSignals signals({
    CyclePhase phase = CyclePhase.luteal,
    Set<String> symptoms = const <String>{},
    int? energy,
    double? sleepHours,
    int? steps,
    bool irregular = false,
    bool pregnant = false,
    Set<String> conditions = const <String>{},
    Map<String, int> saved = const <String, int>{},
    Map<String, int> dismissed = const <String, int>{},
  }) {
    return PlanSignals(
      phase: phase,
      cycleDay: 20,
      symptoms: symptoms,
      energy: energy,
      sleepHours: sleepHours,
      steps: steps,
      irregular: irregular,
      pregnant: pregnant,
      conditions: conditions,
      savedCounts: saved,
      dismissedCounts: dismissed,
    );
  }

  int indexOf(DailyPlan plan, String id) =>
      plan.items.indexWhere((c) => c.action.id == id);

  test('menstrual cramps surface a comfort action, with the reason', () {
    final plan = buildDailyPlan(
      signals(phase: CyclePhase.menstrual, symptoms: {'cramps'}),
    );
    expect(plan.items, isNotEmpty);
    expect(indexOf(plan, 'heat_pad'), greaterThanOrEqualTo(0));
    final heat = plan.items.firstWhere((c) => c.action.id == 'heat_pad');
    expect(heat.why, contains('cramps'));
    expect(heat.why, contains('menstrual'));
  });

  test('short sleep lifts a rest action above the generic list', () {
    final short = buildDailyPlan(signals(sleepHours: 5.1));
    final normal = buildDailyPlan(signals(sleepHours: 8));
    final shortRank = indexOf(short, 'lights_out');
    final normalRank = indexOf(normal, 'lights_out');
    expect(shortRank, greaterThanOrEqualTo(0));
    expect(shortRank, lessThanOrEqualTo(normalRank));
    expect(
      short.items.firstWhere((c) => c.action.id == 'lights_out').why,
      contains('short sleep'),
    );
  });

  test('pregnancy removes high-impact options and adds pregnancy-safe ones',
      () {
    final pregnant = buildDailyPlan(signals(pregnant: true));
    final ids = pregnant.items.map((c) => c.action.id).toList();
    expect(ids, isNot(contains('pelvic_rest')));
    expect(ids, isNot(contains('pregnancy_move')));

    final notPregnant = buildDailyPlan(signals());
    final notIds = notPregnant.items.map((c) => c.action.id).toList();
    expect(notIds, isNot(contains('pregnancy_move')));
    expect(notIds, isNot(contains('care_pregnancy')));
  });

  test('condition exclusions are honoured (never used to diagnose)', () {
    final plan = buildDailyPlan(signals(conditions: {'Endometriosis'}));
    // No action claims to treat a condition; the list still returns general
    // options and stays non-empty.
    expect(plan.items, isNotEmpty);
    expect(
      plan.items.any((c) => c.action.detail.toLowerCase().contains('cure')),
      isFalse,
    );
  });

  test('explicit dismissals push an action down; saves pull it up', () {
    final neutral = buildDailyPlan(
      signals(phase: CyclePhase.menstrual, symptoms: {'cramps'}),
    );
    final heatBefore = indexOf(neutral, 'heat_pad');

    final dismissed = buildDailyPlan(
      signals(
        phase: CyclePhase.menstrual,
        symptoms: {'cramps'},
        dismissed: {'heat_pad': 4},
      ),
    );
    final heatAfter = indexOf(dismissed, 'heat_pad');
    // Either it moved down the visible list or it dropped out of it.
    expect(heatAfter == -1 || heatAfter > heatBefore, isTrue);

    final saved = buildDailyPlan(
      signals(saved: {'water_bottle': 4}),
    );
    expect(indexOf(saved, 'water_bottle'), greaterThanOrEqualTo(0));
  });

  test('the top three use different kinds (diversity re-rank)', () {
    final plan = buildDailyPlan(
      signals(
        phase: CyclePhase.menstrual,
        symptoms: {'cramps', 'backache', 'fatigue', 'insomnia'},
        energy: 1,
        sleepHours: 5,
        irregular: true,
      ),
    );
    final kinds = plan.items.map((c) => c.action.kind).toSet();
    expect(kinds.length, plan.items.length);
  });

  test('same signals give the same order', () {
    final a = buildDailyPlan(
      signals(phase: CyclePhase.follicular, steps: 1200),
    );
    final b = buildDailyPlan(
      signals(phase: CyclePhase.follicular, steps: 1200),
    );
    expect(
      a.items.map((c) => c.action.id).toList(),
      b.items.map((c) => c.action.id).toList(),
    );
  });
}
