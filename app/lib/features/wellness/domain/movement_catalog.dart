/// On-device movement suggestions, filtered for safety and cycle phase.
///
/// This is **general wellness information, not medical advice and not a
/// prescription**. It does not treat pain, diagnose anything, or replace a
/// clinician. Pregnancy filtering is deliberately conservative: when
/// pregnancy mode is on, only movements explicitly marked pregnancy-friendly
/// are offered, and the UI tells the user to check with their clinician.
///
/// Pure Dart: no Flutter, no network, no database.
library;

import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/insight_engine.dart';

enum MovementIntensity { gentle, moderate, strong }

extension MovementIntensityLabel on MovementIntensity {
  String get label => switch (this) {
    MovementIntensity.gentle => 'Gentle',
    MovementIntensity.moderate => 'Moderate',
    MovementIntensity.strong => 'Stronger',
  };
}

class Movement {
  const Movement({
    required this.id,
    required this.name,
    required this.description,
    required this.minutes,
    required this.intensity,
    required this.focuses,
    required this.pregnancySafe,
    this.pregnancyOnly = false,
  });

  final String id;
  final String name;
  final String description;
  final int minutes;
  final MovementIntensity intensity;

  /// Plain tags such as `cramps`, `energy`, `mobility`, `sleep`, `strength`.
  final Set<String> focuses;

  /// Conservative flag: shown in pregnancy mode only when true.
  final bool pregnancySafe;

  /// Only shown when pregnancy mode is on (e.g. side-lying mobility).
  final bool pregnancyOnly;
}

/// The bundled catalogue. Static content, no personal data involved.
const movementCatalog = <Movement>[
  Movement(
    id: 'walk',
    name: 'Easy walk',
    description:
        'A relaxed 10-minute walk. Keep the pace conversational and stop if '
        'you feel dizzy or unwell.',
    minutes: 10,
    intensity: MovementIntensity.gentle,
    focuses: {'energy', 'cramps'},
    pregnancySafe: true,
  ),
  Movement(
    id: 'cat_cow',
    name: 'Cat–cow mobility',
    description:
        'Slow spinal mobility on all fours. Move with your breath and keep '
        'the range comfortable.',
    minutes: 5,
    intensity: MovementIntensity.gentle,
    focuses: {'mobility', 'cramps'},
    pregnancySafe: true,
  ),
  Movement(
    id: 'breathing',
    name: 'Diaphragmatic breathing',
    description:
        'Four seconds in, six seconds out, for five minutes. A quiet reset '
        'for a busy day.',
    minutes: 5,
    intensity: MovementIntensity.gentle,
    focuses: {'sleep', 'stress'},
    pregnancySafe: true,
  ),
  Movement(
    id: 'side_lying',
    name: 'Side-lying stretch',
    description:
        'Lie on your side with a pillow between your knees and breathe. '
        'Comfortable support matters more than range.',
    minutes: 6,
    intensity: MovementIntensity.gentle,
    focuses: {'mobility', 'sleep'},
    pregnancySafe: true,
    pregnancyOnly: true,
  ),
  Movement(
    id: 'hip_flexor',
    name: 'Hip flexor stretch',
    description:
        'A half-kneeling stretch for the front of the hip. Hold 20–30 '
        'seconds per side, no bouncing.',
    minutes: 6,
    intensity: MovementIntensity.gentle,
    focuses: {'mobility'},
    pregnancySafe: true,
  ),
  Movement(
    id: 'low_impact_cardio',
    name: 'Low-impact cardio',
    description:
        'Cycling, swimming, or a brisk walk at a pace where you can still '
        'talk. Build gradually.',
    minutes: 15,
    intensity: MovementIntensity.moderate,
    focuses: {'energy', 'heart'},
    pregnancySafe: true,
  ),
  Movement(
    id: 'glute_bridge',
    name: 'Glute bridge',
    description:
        'Two sets of 10 slow bridges. Squeeze at the top, lower with control.',
    minutes: 8,
    intensity: MovementIntensity.moderate,
    focuses: {'strength', 'cramps'},
    pregnancySafe: false,
  ),
  Movement(
    id: 'squat',
    name: 'Bodyweight squat',
    description:
        'Two sets of 8 comfortable squats. Use a chair for support if you '
        'need it.',
    minutes: 8,
    intensity: MovementIntensity.moderate,
    focuses: {'strength', 'energy'},
    pregnancySafe: false,
  ),
  Movement(
    id: 'strength_circuit',
    name: 'Short strength circuit',
    description:
        'Squat, push, hinge, carry — two rounds at a pace that leaves you '
        'able to talk.',
    minutes: 20,
    intensity: MovementIntensity.strong,
    focuses: {'strength'},
    pregnancySafe: false,
  ),
  Movement(
    id: 'intervals',
    name: 'Gentle intervals',
    description:
        'Six rounds of one minute brisk, one minute easy. Only if you already '
        'train regularly.',
    minutes: 12,
    intensity: MovementIntensity.strong,
    focuses: {'energy', 'heart'},
    pregnancySafe: false,
  ),
];

int _phaseScore(Movement m, CyclePhase? phase) {
  if (phase == null) return 0;
  var score = 0;
  switch (phase) {
    case CyclePhase.menstrual:
      if (m.intensity == MovementIntensity.gentle) score += 3;
      if (m.focuses.contains('cramps')) score += 2;
      if (m.focuses.contains('mobility')) score += 1;
    case CyclePhase.follicular:
      if (m.intensity == MovementIntensity.moderate) score += 3;
      if (m.focuses.contains('strength')) score += 2;
      if (m.focuses.contains('energy')) score += 1;
    case CyclePhase.ovulatory:
      if (m.intensity == MovementIntensity.strong) score += 3;
      if (m.focuses.contains('heart')) score += 2;
      if (m.focuses.contains('energy')) score += 1;
    case CyclePhase.luteal:
      if (m.intensity == MovementIntensity.gentle) score += 3;
      if (m.focuses.contains('sleep')) score += 2;
      if (m.focuses.contains('mobility')) score += 1;
  }
  return score;
}

/// Returns up to [limit] movements ordered for [phase] and filtered for
/// safety. Pregnancy mode keeps only pregnancy-friendly entries; a
/// self-reported condition does **not** silently filter the catalogue
/// (Sakhi cannot tailor exercise to a condition), the UI shows a note
/// instead.
List<Movement> recommendMovements({
  CyclePhase? phase,
  HealthContext health = const HealthContext(),
  int limit = 4,
}) {
  final eligible = movementCatalog.where((m) {
    if (health.pregnant) return m.pregnancySafe;
    return !m.pregnancyOnly;
  }).toList();

  final scored = <({Movement movement, int score, int order})>[];
  for (var i = 0; i < eligible.length; i++) {
    scored.add((
      movement: eligible[i],
      score: _phaseScore(eligible[i], phase),
      order: i,
    ));
  }
  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    return a.order.compareTo(b.order);
  });
  return scored.take(limit).map((e) => e.movement).toList();
}
