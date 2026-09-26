import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// How solid the evidence behind a "you might notice" bullet is.
enum EvidenceGrade {
  wellEstablished,
  commonlyReported,
  stillBeingStudied;

  /// Short UI label, e.g. "Well established".
  String get label {
    switch (this) {
      case EvidenceGrade.wellEstablished:
        return 'Well established';
      case EvidenceGrade.commonlyReported:
        return 'Commonly reported';
      case EvidenceGrade.stillBeingStudied:
        return 'Still being studied';
    }
  }
}

/// One "what you might notice" bullet: always a maybe, always graded.
class HormoneNotice {
  const HormoneNotice({required this.text, required this.grade});

  final String text;
  final EvidenceGrade grade;
}

/// The full education card for one cycle phase.
class PhaseHormoneContent {
  const PhaseHormoneContent({
    required this.phase,
    required this.whatsHappening,
    required this.notices,
  });

  final CyclePhase phase;

  /// 2–3 plain sentences on the hormone moves in this phase.
  final String whatsHappening;

  /// 2–4 graded "what you might notice" bullets.
  final List<HormoneNotice> notices;
}

/// Static content for all four phases. Keyed by [CyclePhase].
const Map<CyclePhase, PhaseHormoneContent> kPhaseHormoneContent = {
  CyclePhase.menstrual: PhaseHormoneContent(
    phase: CyclePhase.menstrual,
    whatsHappening:
        'Estrogen and progesterone fall to their lowest levels — that withdrawal '
        'is what triggers bleeding. Meanwhile FSH is already rising, starting '
        'to recruit follicles for the next cycle.',
    notices: [
      HormoneNotice(
        text:
            'Cramps, usually worst on days 1–2: as progesterone drops, the uterus '
            'releases prostaglandins that make it contract.',
        grade: EvidenceGrade.wellEstablished,
      ),
      HormoneNotice(
        text: 'Lower energy than usual while bleeding.',
        grade: EvidenceGrade.commonlyReported,
      ),
      HormoneNotice(
        text:
            'Some people who get migraines notice them around bleeding — estrogen '
            'withdrawal is a known trigger for a susceptible group.',
        grade: EvidenceGrade.wellEstablished,
      ),
    ],
  ),
  CyclePhase.follicular: PhaseHormoneContent(
    phase: CyclePhase.follicular,
    whatsHappening:
        'Estrogen climbs steadily and peaks just before ovulation, while FSH '
        'falls back as the follicles respond. One dominant follicle pulls ahead '
        'of the rest.',
    notices: [
      HormoneNotice(
        text: 'Steadier energy and mood for many as bleeding ends and estrogen rises.',
        grade: EvidenceGrade.commonlyReported,
      ),
      HormoneNotice(
        text: 'The uterine lining rebuilds under rising estrogen.',
        grade: EvidenceGrade.wellEstablished,
      ),
      HormoneNotice(
        text: 'LH starts rising near the end of this phase, building toward its surge.',
        grade: EvidenceGrade.wellEstablished,
      ),
    ],
  ),
  CyclePhase.ovulatory: PhaseHormoneContent(
    phase: CyclePhase.ovulatory,
    whatsHappening:
        'LH spikes in one dramatic surge — the trigger that releases the egg. '
        'Estrogen is near its peak, and testosterone also reaches its midcycle '
        'high (approximate curve).',
    notices: [
      HormoneNotice(
        text:
            'Many notice higher desire around ovulation — though it varies a lot '
            'between people and between cycles.',
        grade: EvidenceGrade.commonlyReported,
      ),
      HormoneNotice(
        text:
            'A day of light spotting or a brief mood wobble for some, as estrogen '
            'dips after its peak.',
        grade: EvidenceGrade.commonlyReported,
      ),
      HormoneNotice(
        text: 'Body temperature dips slightly just before ovulation, then starts climbing.',
        grade: EvidenceGrade.wellEstablished,
      ),
    ],
  ),
  CyclePhase.luteal: PhaseHormoneContent(
    phase: CyclePhase.luteal,
    whatsHappening:
        'Progesterone takes over after ovulation and dominates around day 21, '
        'with a smaller second estrogen rise. If there is no pregnancy, both '
        'hormones collapse — and bleeding begins.',
    notices: [
      HormoneNotice(
        text: 'Body temperature runs about 0.3–0.7 °C higher — progesterone is thermogenic.',
        grade: EvidenceGrade.wellEstablished,
      ),
      HormoneNotice(
        text:
            'Bloating, breast tenderness, irritability or low mood in the 7–10 days '
            'before bleeding — the PMS cluster.',
        grade: EvidenceGrade.wellEstablished,
      ),
      HormoneNotice(
        text:
            'Why PMS happens is still being studied — it may be sensitivity to '
            'hormone change rather than the hormone levels themselves.',
        grade: EvidenceGrade.stillBeingStudied,
      ),
      HormoneNotice(
        text: 'Appetite and food cravings may shift pre-menstrually for some.',
        grade: EvidenceGrade.commonlyReported,
      ),
    ],
  ),
};

/// Per-phase hormone education content for Sakhi.
///
/// Pure Dart, static, bundled — the same text for every user. Each
/// "what you might notice" bullet carries an [EvidenceGrade]:
/// - [EvidenceGrade.wellEstablished]: replicated physiology / reviews.
/// - [EvidenceGrade.commonlyReported]: widely experienced, evidence mixed.
/// - [EvidenceGrade.stillBeingStudied]: the honest "we don't fully know".
///
/// The grading is the differentiator — no competitor shows its uncertainty.
/// Every bullet is phrased as a maybe. Nothing here diagnoses, prescribes,
/// predicts symptoms, or makes fertility claims.
