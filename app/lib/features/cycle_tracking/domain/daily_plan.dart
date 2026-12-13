import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// On-device daily plan engine.
///
/// This is a small, honest recommender: it generates candidates from a
/// curated library, scores each one against the user's own signals (phase,
/// logged symptoms, sleep, energy, movement, cycle regularity, health
/// context), re-ranks for variety, and learns from what the user saves or
/// dismisses.
///
/// It is deliberately *not* a diagnosis, a risk score or a medical model.
/// Every suggestion is general everyday behaviour, and every card says why
/// it was picked. No network, no profile leaves the device.

enum PlanKind { move, eat, rest, soothe, track, care }

extension PlanKindLabel on PlanKind {
  String get label => switch (this) {
    PlanKind.move => 'Movement',
    PlanKind.eat => 'Food',
    PlanKind.rest => 'Rest',
    PlanKind.soothe => 'Comfort',
    PlanKind.track => 'Logging',
    PlanKind.care => 'Next step',
  };
}

/// One curated suggestion. `detail` is the action; `title` is the card line.
class PlanAction {
  const PlanAction({
    required this.id,
    required this.title,
    required this.detail,
    required this.kind,
    this.phaseFit = const <CyclePhase>{},
    this.symptoms = const <String>{},
    this.needsLowEnergy = false,
    this.needsShortSleep = false,
    this.needsLowSteps = false,
    this.needsIrregular = false,
    this.onlyPregnant = false,
    this.excludePregnant = false,
    this.excludeConditions = const <String>{},
    this.strength = 0.5,
  });

  final String id;
  final String title;
  final String detail;
  final PlanKind kind;
  final Set<CyclePhase> phaseFit;

  /// Canonical symptom keys (`cramps`, `fatigue`, `insomnia`, ...).
  final Set<String> symptoms;
  final bool needsLowEnergy;
  final bool needsShortSleep;
  final bool needsLowSteps;
  final bool needsIrregular;
  final bool onlyPregnant;
  final bool excludePregnant;
  final Set<String> excludeConditions;

  /// Editorial baseline 0..1. Higher = broadly useful, not "more medical".
  final double strength;
}

/// Everything the engine is allowed to look at. All local.
class PlanSignals {
  const PlanSignals({
    required this.phase,
    this.cycleDay,
    this.symptoms = const <String>{},
    this.mood,
    this.energy,
    this.sleepHours,
    this.steps,
    this.irregular = false,
    this.pregnant = false,
    this.conditions = const <String>{},
    this.savedCounts = const <String, int>{},
    this.dismissedCounts = const <String, int>{},
  });

  final CyclePhase phase;
  final int? cycleDay;
  final Set<String> symptoms;

  /// 1..5, latest log.
  final int? mood;
  final int? energy;
  final double? sleepHours;
  final int? steps;
  final bool irregular;
  final bool pregnant;
  final Set<String> conditions;

  /// Feedback loop: how often the user saved / dismissed each action id.
  final Map<String, int> savedCounts;
  final Map<String, int> dismissedCounts;
}

class PlanCandidate {
  const PlanCandidate({
    required this.action,
    required this.score,
    required this.reasons,
  });

  final PlanAction action;
  final double score;

  /// Short, user-facing explanations ("luteal phase", "you logged cramps").
  final List<String> reasons;

  String get why => reasons.isEmpty ? 'a general option' : reasons.join(' + ');
}

class DailyPlan {
  const DailyPlan({
    required this.items,
    required this.summary,
    required this.basis,
  });

  final List<PlanCandidate> items;

  /// One sentence about today, derived from phase + signals.
  final String summary;

  /// Plain-language note on what the ranking used. Shown on tap.
  final String basis;

  bool get isEmpty => items.isEmpty;
}

const _shortSleepHours = 6.5;
const _lowStepFloor = 3000;

/// Deterministic ranking. Same signals → same plan.
DailyPlan buildDailyPlan(PlanSignals s, {int limit = 3}) {
  final candidates = <PlanCandidate>[];
  for (final action in _library) {
    if (s.pregnant && action.excludePregnant) continue;
    if (action.needsIrregular && (!s.irregular || s.pregnant)) continue;
    if (!s.pregnant && action.onlyPregnant) continue;
    if (action.excludeConditions.any(s.conditions.contains)) continue;
    candidates.add(_score(action, s));
  }
  candidates.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    // Stable, explainable tie-break: editorial order, then id.
    return a.action.id.compareTo(b.action.id);
  });

  // Diversity re-rank: don't return three "rest" cards. Take the best of a
  // kind first, then fill from the remaining ranked list.
  final picked = <PlanCandidate>[];
  final usedKinds = <PlanKind>{};
  for (final c in candidates) {
    if (picked.length >= limit) break;
    if (usedKinds.contains(c.action.kind)) continue;
    picked.add(c);
    usedKinds.add(c.action.kind);
  }
  if (picked.length < limit) {
    for (final c in candidates) {
      if (picked.length >= limit) break;
      if (picked.contains(c)) continue;
      picked.add(c);
    }
  }

  return DailyPlan(items: picked, summary: _summary(s), basis: _basis(s));
}

PlanCandidate _score(PlanAction a, PlanSignals s) {
  var score = a.strength;
  final reasons = <String>[];

  if (!s.pregnant && a.phaseFit.contains(s.phase)) {
    score += 1.2;
    reasons.add('${s.phase.displayName.toLowerCase()} phase');
  }
  final matchedSymptoms = a.symptoms.intersection(s.symptoms);
  if (matchedSymptoms.isNotEmpty) {
    score += (matchedSymptoms.length * 0.9).clamp(0.0, 2.0);
    reasons.add('you logged ${matchedSymptoms.map(_symptomLabel).join(', ')}');
  }
  if (a.needsLowEnergy && (s.energy ?? 5) <= 2) {
    score += 1.1;
    reasons.add('low energy in your latest log');
  }
  if (a.needsShortSleep &&
      s.sleepHours != null &&
      s.sleepHours! < _shortSleepHours) {
    score += 1.0;
    reasons.add('short sleep');
  }
  if (a.needsLowSteps && s.steps != null && s.steps! < _lowStepFloor) {
    score += 0.9;
    reasons.add('little movement so far');
  }
  if (a.needsIrregular && s.irregular) {
    score += 0.8;
    reasons.add('your cycles vary');
  }
  if ((s.mood ?? 5) <= 2 &&
      (a.kind == PlanKind.soothe || a.kind == PlanKind.care)) {
    score += 0.5;
    if (!reasons.contains('low mood')) reasons.add('low mood logged');
  }

  // Online learning from explicit feedback. Capped so one tap cannot turn
  // the whole plan into a single idea.
  final saved = (s.savedCounts[a.id] ?? 0).clamp(0, 4);
  final dismissed = (s.dismissedCounts[a.id] ?? 0).clamp(0, 4);
  score += saved * 0.35;
  score -= dismissed * 0.7;

  return PlanCandidate(action: a, score: score, reasons: reasons);
}

String _symptomLabel(String key) {
  const labels = <String, String>{
    'cramps': 'cramps',
    'headache': 'a headache',
    'bloating': 'bloating',
    'cravings': 'cravings',
    'acne': 'acne',
    'backache': 'backache',
    'nausea': 'nausea',
    'breast_tenderness': 'breast tenderness',
    'fatigue': 'fatigue',
    'insomnia': 'poor sleep',
    'discharge_change': 'a discharge change',
    'spotting': 'spotting',
  };
  return labels[key] ?? key.replaceAll('_', ' ');
}

String _summary(PlanSignals s) {
  if (s.pregnant) {
    return 'Pregnancy mode is on. Cycle predictions are paused.';
  }
  final day = s.cycleDay;
  final dayText = day == null ? '' : 'Day $day. ';
  switch (s.phase) {
    case CyclePhase.menstrual:
      return '${dayText}Bleed days are for the minimum, not the maximum. '
          'Heat, iron and permission to do less.';
    case CyclePhase.follicular:
      return '${dayText}Energy usually climbs in this window. A good day for '
          'the thing you keep postponing.';
    case CyclePhase.ovulatory:
      return '${dayText}Your model puts ovulation near here. More energy is '
          'typical; this is not a fertility test.';
    case CyclePhase.luteal:
      return '${dayText}Progesterone rises in the model. Steady meals, water '
          'and sleep tend to matter more than pushing harder.';
  }
}

String _basis(PlanSignals s) {
  final bits = <String>[if (!s.pregnant) 'cycle phase'];
  if (s.symptoms.isNotEmpty) bits.add('symptoms you logged in the last 3 days');
  if (s.energy != null) bits.add('your latest energy');
  if (s.sleepHours != null) bits.add('your latest sleep');
  if (s.steps != null) bits.add('imported steps');
  if (s.irregular && !s.pregnant) bits.add('your cycle variation');
  if (s.pregnant) bits.add('pregnancy mode');
  if (s.conditions.isNotEmpty) bits.add('self-reported conditions');
  bits.add('what you save or dismiss');
  return 'Ranked on this phone from ${bits.join(', ')}. '
      'General suggestions, not medical advice.';
}

/// Curated candidates. Everyday, low-risk, non-medical. Conditions only
/// *remove* options; they never unlock a diagnosis or a special claim.
const List<PlanAction> _library = [
  // ---- Movement -----------------------------------------------------------
  PlanAction(
    id: 'walk_10',
    title: 'Take a 10-minute walk after a meal',
    detail: 'Easy pace. Daylight if you can. Stop earlier if you feel dizzy.',
    kind: PlanKind.move,
    phaseFit: {CyclePhase.follicular, CyclePhase.ovulatory},
    needsLowSteps: true,
    strength: 0.72,
  ),
  PlanAction(
    id: 'mobility_5',
    title: 'Five minutes of gentle mobility',
    detail: 'Hips, lower back and shoulders. Slow breathing, no forcing.',
    kind: PlanKind.move,
    phaseFit: {CyclePhase.menstrual, CyclePhase.luteal},
    symptoms: {'cramps', 'backache', 'bloating'},
    strength: 0.7,
  ),
  PlanAction(
    id: 'strength_short',
    title: 'One short strength session',
    detail: 'Two sets of a familiar movement. Leave two reps in reserve.',
    kind: PlanKind.move,
    phaseFit: {CyclePhase.follicular},
    strength: 0.62,
  ),
  PlanAction(
    id: 'stretch_luteal',
    title: 'Loosen up before bed',
    detail: 'A slow stretch or a warm shower, ten minutes earlier than usual.',
    kind: PlanKind.move,
    phaseFit: {CyclePhase.luteal},
    symptoms: {'bloating', 'backache'},
    strength: 0.58,
  ),
  PlanAction(
    id: 'pregnancy_move',
    title: 'Keep today’s movement comfortable',
    detail:
        'Short, easy movement and rest when needed. Ask your clinician '
        'what is right for your pregnancy.',
    kind: PlanKind.move,
    onlyPregnant: true,
    strength: 0.45,
  ),
  PlanAction(
    id: 'pelvic_rest',
    title: 'Skip high-impact training today',
    detail:
        'Swap jumping or heavy lifting for walking or mobility if you are '
        'bleeding heavily or in pain.',
    kind: PlanKind.move,
    phaseFit: {CyclePhase.menstrual},
    excludePregnant: true,
    strength: 0.5,
  ),

  // ---- Food ---------------------------------------------------------------
  PlanAction(
    id: 'iron_vitc',
    title: 'Put iron and vitamin C on the plate',
    detail:
        'Lentils, beans or leafy greens with citrus, peppers or tomato. '
        'Food only; supplements are a clinician question.',
    kind: PlanKind.eat,
    phaseFit: {CyclePhase.menstrual},
    strength: 0.78,
  ),
  PlanAction(
    id: 'steady_meals',
    title: 'Eat at steady times today',
    detail:
        'Three meals, a protein at each. This is the simplest buffer '
        'against cravings and energy dips.',
    kind: PlanKind.eat,
    phaseFit: {CyclePhase.luteal},
    symptoms: {'cravings'},
    strength: 0.74,
  ),
  PlanAction(
    id: 'water_bottle',
    title: 'Keep water within reach',
    detail:
        'Fill a bottle now and finish it before evening. More if you are '
        'bleeding, hot or active.',
    kind: PlanKind.eat,
    symptoms: {'headache', 'bloating', 'fatigue'},
    strength: 0.55,
  ),
  PlanAction(
    id: 'fibre_plate',
    title: 'Add a fibre source to one meal',
    detail:
        'Fruit, vegetables, whole grains or beans. Helpful for the '
        'sluggish, bloated days.',
    kind: PlanKind.eat,
    symptoms: {'bloating'},
    strength: 0.52,
  ),
  PlanAction(
    id: 'caffeine_cut',
    title: 'Last coffee before 2pm',
    detail:
        'If sleep has been patchy, move caffeine earlier rather than '
        'adding more.',
    kind: PlanKind.eat,
    symptoms: {'insomnia'},
    needsShortSleep: true,
    strength: 0.56,
  ),

  // ---- Rest ---------------------------------------------------------------
  PlanAction(
    id: 'lights_out',
    title: 'Lights out 30 minutes earlier',
    detail:
        'Set an alarm for wind-down, not just wake-up. Screens down, '
        'room dark.',
    kind: PlanKind.rest,
    needsShortSleep: true,
    needsLowEnergy: true,
    symptoms: {'insomnia', 'fatigue'},
    phaseFit: {CyclePhase.luteal},
    strength: 0.76,
  ),
  PlanAction(
    id: 'nap_short',
    title: 'A 20-minute nap, before 3pm',
    detail:
        'Short and early. Longer or late naps tend to make the night worse.',
    kind: PlanKind.rest,
    needsLowEnergy: true,
    symptoms: {'fatigue'},
    strength: 0.66,
  ),
  PlanAction(
    id: 'say_no',
    title: 'Drop one optional thing',
    detail:
        'Pick the least important item on today’s list and move it. '
        'Rest is an action, not a reward.',
    kind: PlanKind.rest,
    needsLowEnergy: true,
    phaseFit: {CyclePhase.menstrual},
    strength: 0.7,
  ),

  // ---- Comfort ------------------------------------------------------------
  PlanAction(
    id: 'heat_pad',
    title: 'Heat on the lower belly',
    detail:
        'A heat pack or warm bath for 20 minutes. Many people find this '
        'eases period pain; it is comfort, not treatment.',
    kind: PlanKind.soothe,
    phaseFit: {CyclePhase.menstrual},
    symptoms: {'cramps', 'backache'},
    strength: 0.85,
  ),
  PlanAction(
    id: 'breathe_2',
    title: 'Two minutes of slow breathing',
    detail:
        'In for four, out for six. Do it before the thing you are dreading, '
        'not after.',
    kind: PlanKind.soothe,
    symptoms: {'headache', 'fatigue'},
    needsLowEnergy: true,
    strength: 0.6,
  ),
  PlanAction(
    id: 'headache_dark',
    title: 'Give a headache a dark, quiet ten',
    detail:
        'Water, a dim room, no screen. If headaches are new, severe or '
        'keep returning, that is a clinician conversation.',
    kind: PlanKind.soothe,
    symptoms: {'headache'},
    strength: 0.68,
  ),
  PlanAction(
    id: 'breast_support',
    title: 'Wear a supportive, soft bra',
    detail: 'Less pressure and less movement can take the edge off tenderness.',
    kind: PlanKind.soothe,
    symptoms: {'breast_tenderness'},
    strength: 0.6,
  ),
  PlanAction(
    id: 'skin_simple',
    title: 'Keep skincare simple today',
    detail:
        'Gentle cleanser, moisturiser, no new actives. Less is more on a '
        'flare-prone week.',
    kind: PlanKind.soothe,
    symptoms: {'acne'},
    strength: 0.5,
  ),

  // ---- Track --------------------------------------------------------------
  PlanAction(
    id: 'log_mood',
    title: 'Log mood and energy once today',
    detail:
        'Ten seconds. Two weeks of this is what makes the pattern '
        'personal instead of generic.',
    kind: PlanKind.track,
    strength: 0.64,
  ),
  PlanAction(
    id: 'log_symptom',
    title: 'Name the symptom you are feeling',
    detail: 'One chip is enough. Severity helps more than a note.',
    kind: PlanKind.track,
    strength: 0.55,
  ),
  PlanAction(
    id: 'log_bleed_end',
    excludePregnant: true,
    title: 'Close out this bleed when it ends',
    detail:
        'An end date keeps the calendar honest and stops a two-day bleed '
        'being painted as five.',
    kind: PlanKind.track,
    phaseFit: {CyclePhase.menstrual},
    strength: 0.6,
  ),
  PlanAction(
    id: 'note_trigger',
    title: 'Note one thing that helped',
    detail: 'Heat, a walk, an early night — keep the thing that worked.',
    kind: PlanKind.track,
    phaseFit: {CyclePhase.menstrual, CyclePhase.luteal},
    strength: 0.48,
  ),

  // ---- Care ---------------------------------------------------------------
  PlanAction(
    id: 'care_variation',
    title: 'If the variation continues, book a check-in',
    detail:
        'Bring the export from Insights. Sakhi can show the pattern; only '
        'a clinician can assess it.',
    kind: PlanKind.care,
    needsIrregular: true,
    strength: 0.66,
  ),
  PlanAction(
    id: 'care_pain',
    title: 'Pain that stops your day is worth raising',
    detail:
        'Not a diagnosis. If pain repeatedly interferes with work, school '
        'or sleep, that deserves a proper appointment.',
    kind: PlanKind.care,
    symptoms: {'cramps'},
    phaseFit: {CyclePhase.menstrual},
    strength: 0.58,
  ),
  PlanAction(
    id: 'care_pregnancy',
    title: 'Keep pregnancy questions with your clinician',
    detail:
        'Sakhi pauses cycle predictions in pregnancy mode. It cannot '
        'check you or your baby.',
    kind: PlanKind.care,
    onlyPregnant: true,
    strength: 0.3,
  ),
];
