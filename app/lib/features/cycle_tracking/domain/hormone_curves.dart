import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// A hormone shown in the phase hormone views.
enum HormoneId {
  estrogen,
  progesterone,
  lh,
  fsh,
  testosterone;

  /// Display name used in the UI.
  String get displayName {
    switch (this) {
      case HormoneId.estrogen:
        return 'Estrogen';
      case HormoneId.progesterone:
        return 'Progesterone';
      case HormoneId.lh:
        return 'LH';
      case HormoneId.fsh:
        return 'FSH';
      case HormoneId.testosterone:
        return 'Testosterone';
    }
  }

  /// Testosterone's day-by-day shape is interpolated from phase-level
  /// measurements, not measured daily — the UI labels it "approximate".
  bool get isApproximate => this == HormoneId.testosterone;

  /// One plain-language line on what the hormone does. Deliberately
  /// general and non-diagnostic: "is linked with", never "causes".
  String get roleLine {
    switch (this) {
      case HormoneId.estrogen:
        return 'Builds the uterine lining and helps trigger the mid-cycle LH '
            'surge. Rising estrogen is often linked with steadier energy — '
            'it is not a mood switch.';
      case HormoneId.progesterone:
        return 'Rises after ovulation and helps calm the uterus. When it falls '
            'before bleeding, some people notice irritability, low mood or '
            'PMS — not everyone, and not from one hormone alone.';
      case HormoneId.lh:
        return 'The sharp mid-cycle surge that triggers ovulation. You do not '
            'feel it directly; it is the timing signal.';
      case HormoneId.fsh:
        return 'Recruits and matures follicles early in the cycle, then steps '
            'back as one follicle takes the lead.';
      case HormoneId.testosterone:
        return 'Rises around ovulation and is loosely linked with libido and '
            'drive. This curve is approximate, not measured daily.';
    }
  }

  /// Relative level (0–100, own-peak normalized) on [sampleDay].
  int levelOn(int sampleDay) {
    final point = kHormoneCurvePoints.firstWhere(
      (p) => p.day == sampleDay,
      orElse: () => throw ArgumentError('No sample point for day $sampleDay'),
    );
    switch (this) {
      case HormoneId.estrogen:
        return point.estrogen;
      case HormoneId.progesterone:
        return point.progesterone;
      case HormoneId.lh:
        return point.lh;
      case HormoneId.fsh:
        return point.fsh;
      case HormoneId.testosterone:
        return point.testosterone;
    }
  }
}

/// One sample point of the textbook hormone table.
///
/// All levels are integers (0–100, own-peak normalized) — deliberately no
/// decimals, to avoid implying measured precision.
class HormoneSamplePoint {
  const HormoneSamplePoint({
    required this.day,
    required this.estrogen,
    required this.progesterone,
    required this.lh,
    required this.fsh,
    required this.testosterone,
  });

  /// Cycle day (day 1 = first day of bleeding).
  final int day;
  final int estrogen;
  final int progesterone;
  final int lh;
  final int fsh;
  final int testosterone;
}

/// The 10 textbook sample points (days 1, 4, 7, 10, 12, 13, 14, 17, 21, 28).
const List<HormoneSamplePoint> kHormoneCurvePoints = [
  HormoneSamplePoint(
    day: 1,
    estrogen: 13,
    progesterone: 5,
    lh: 12,
    fsh: 50,
    testosterone: 20,
  ),
  HormoneSamplePoint(
    day: 4,
    estrogen: 30,
    progesterone: 8,
    lh: 24,
    fsh: 78,
    testosterone: 35,
  ),
  HormoneSamplePoint(
    day: 7,
    estrogen: 57,
    progesterone: 10,
    lh: 16,
    fsh: 78,
    testosterone: 50,
  ),
  HormoneSamplePoint(
    day: 10,
    estrogen: 87,
    progesterone: 13,
    lh: 21,
    fsh: 61,
    testosterone: 70,
  ),
  HormoneSamplePoint(
    day: 12,
    estrogen: 100,
    progesterone: 13,
    lh: 40,
    fsh: 100,
    testosterone: 90,
  ),
  HormoneSamplePoint(
    day: 13,
    estrogen: 96,
    progesterone: 15,
    lh: 100,
    fsh: 72,
    testosterone: 100,
  ),
  HormoneSamplePoint(
    day: 14,
    estrogen: 87,
    progesterone: 17,
    lh: 77,
    fsh: 50,
    testosterone: 95,
  ),
  HormoneSamplePoint(
    day: 17,
    estrogen: 52,
    progesterone: 48,
    lh: 13,
    fsh: 44,
    testosterone: 70,
  ),
  HormoneSamplePoint(
    day: 21,
    estrogen: 11,
    progesterone: 100,
    lh: 4,
    fsh: 39,
    testosterone: 55,
  ),
  HormoneSamplePoint(
    day: 28,
    estrogen: 11,
    progesterone: 7,
    lh: 9,
    fsh: 44,
    testosterone: 30,
  ),
];

/// Typical day window for [phase], matching the app's phase model
/// (see [phaseForDay]): menstrual 1–5, follicular 6–13, ovulatory 14–16,
/// luteal 17–28. Used to shade the current-phase window on the mini-curves.
({int start, int end}) phaseDayWindow(CyclePhase phase) {
  switch (phase) {
    case CyclePhase.menstrual:
      return (start: 1, end: 5);
    case CyclePhase.follicular:
      return (start: 6, end: 13);
    case CyclePhase.ovulatory:
      return (start: 14, end: 16);
    case CyclePhase.luteal:
      return (start: 17, end: 28);
  }
}

/// Human day-range label for [phase], e.g. "Days 1–5".
String phaseDayRangeLabel(CyclePhase phase) {
  final w = phaseDayWindow(phase);
  return 'Days ${w.start}–${w.end}';
}

/// Mandatory honesty line on every hormone view.
const String hormoneHonestyLine =
    "This shows a typical pattern, not your measured levels. "
    "Sakhi doesn't test hormones — yours may differ.";

/// Said once, plainly, wherever the curves appear.
const String hormoneTemplateCaveat =
    "Only about 12% of cycles match this textbook 28-day pattern exactly.";

/// Privacy confirmation shown on hormone views: the educational content
/// itself is identical for every user. (The screen around it may reflect
/// the user's own cycle, e.g. which phase card opens first — so this line
/// describes the patterns, never the page.)
const String hormonePrivacyLine =
    'These hormone patterns use no personal data — the same curves for everyone.';

/// Mandatory footer on every hormone view.
const String hormoneNotMedicalAdvice =
    'Educational information only — not medical advice.';

/// Banner shown on every hormone view when the user has an active
/// irregularity flag: the textbook curves assume an ovulatory cycle.
/// Dismissal is per-session only (never persisted) — the caveat is
/// load-bearing honesty.
const String irregularHormoneBanner =
    'These curves describe a typical ovulatory cycle. Your pattern has been '
    'flagged as irregular, so take this as background — not a map of your month.';

/// Phrases that must never appear in shipped hormone copy (debunked,
/// deterministic, prescriptive, or fertility claims). The test suite scans
/// every string in [kPhaseHormoneContent] plus the constants above.
const List<String> bannedHormonePhrases = [
  'muscle gains',
  'cycle-sync',
  'cycle sync',
  "balance your hormones",
  'hormonal imbalance',
  'productivity',
  'cognitive',
  'fertile today',
  'infertile today',
  'skin glow',
  'your estrogen is',
  'expect cramps',
  'take ibuprofen',
  'recommended for your',
  'contraceptive',
];

/// Typical hormone curves across a textbook 28-day ovulatory cycle.
///
/// Pure Dart: no Flutter, no plugins, no network. This is **static,
/// bundled educational content** — the same table for every user, computed
/// from zero personal data.
///
/// Each hormone is normalized to **its own peak** (100 = that hormone's
/// cycle maximum). Never plot hormones on a shared absolute axis: units
/// differ (pg/mL vs ng/mL vs mIU/mL) and a shared axis would actively
/// mislead. The UI renders per-hormone mini-curves labeled "relative level".
///
/// Source: the standard day-by-day teaching dataset (Foglia/ExploreBiology),
/// cross-checked against clinical reference ranges. Testosterone's day-by-day
/// shape is interpolated from phase-level data (Huang et al., Fertil Steril
/// 2022) — it is marked approximate and the UI must say so.
///
/// Honesty rule: only ~12% of cycles match this textbook template
/// (Colenso-Semple et al., McMaster, J Physiol 2025). Every hormone view
/// must carry [hormoneHonestyLine].
