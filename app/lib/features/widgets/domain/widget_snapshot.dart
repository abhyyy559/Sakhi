/// Pure-Dart model for a home-screen widget snapshot.
///
/// This is the *data* a future native home-screen widget (Android App Widget /
/// iOS WidgetKit, via `home_widget`) would render. It is deliberately
/// privacy-safe and honest:
///
/// - **Discreet by default.** A home-screen widget lives on a shared screen, so
///   sensitive fields are not included unless the caller explicitly opts in.
/// - **No medical claims.** Nothing here diagnoses, predicts symptoms with
///   certainty, or implies contraception. Phase + day are estimates from the
///   user's own logs; hormones are never "measured".
/// - **Pure Dart.** No Flutter, no plugin, no network. Unit-tested so the
///   native renderer has a stable, honest contract. The native widget itself is
///   NOT built/verified in this repo yet (see docs/WIDGETS.md).
library;

/// A safe, render-ready snapshot for a home-screen widget.
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.discreet,
    required this.headline,
    required this.subline,
    required this.phaseLabel,
    required this.cycleDay,
    required this.nextPeriodLabel,
    required this.updatedAt,
    this.notMedical = true,
  });

  /// When true, [headline]/[subline]/[nextPeriodLabel] carry no health detail.
  final bool discreet;

  /// Main line. Discreet: app name + safe phrase. Not discreet: phase/day.
  final String headline;

  /// Secondary line.
  final String subline;

  /// "Menstrual"/"Follicular"/"Ovulatory"/"Luteal"/"" (empty if unknown).
  final String phaseLabel;

  /// 1-based cycle day, or null if no period logged. Not shown when discreet.
  final int? cycleDay;

  /// Human label e.g. "Next period in 4 days" or "" — not shown when discreet.
  final String nextPeriodLabel;

  /// When this snapshot was produced (local). The widget should show staleness.
  final DateTime updatedAt;

  /// Always true. Sakhi is not a medical device; widgets say so.
  final bool notMedical;
}

/// Builds a honest snapshot. [phase] is a plain label (or null). [cycleDay]
/// is the 1-based day or null. [nextPeriodInDays] is an estimate or null.
///
/// When [discreet] is true (default), no cycle/phase/period detail is emitted —
/// safe for a locked shared home screen.
WidgetSnapshot buildWidgetSnapshot({
  required DateTime now,
  bool discreet = true,
  String? phase,
  int? cycleDay,
  int? nextPeriodInDays,
  bool pregnant = false,
}) {
  final phaseLabel = pregnant ? '' : phase ?? '';

  if (discreet) {
    return WidgetSnapshot(
      discreet: true,
      headline: 'Sakhi',
      subline: 'Tap to open',
      phaseLabel: '',
      cycleDay: null,
      nextPeriodLabel: '',
      updatedAt: now,
    );
  }

  // Pregnancy mode pauses period/fertile predictions; never claim otherwise.
  final nextLabel = pregnant
      ? 'Predictions paused'
      : nextPeriodInDays == null
      ? ''
      : nextPeriodInDays <= 0
      ? 'Next period: estimate pending'
      : 'Next period in $nextPeriodInDays '
            'day${nextPeriodInDays == 1 ? '' : 's'}';

  final dayLabel = cycleDay == null ? '' : 'Day $cycleDay';
  final headline = phaseLabel.isEmpty
      ? 'Sakhi'
      : dayLabel.isEmpty
      ? phaseLabel
      : '$phaseLabel · $dayLabel';

  return WidgetSnapshot(
    discreet: false,
    headline: headline,
    subline: pregnant
        ? 'Pregnancy mode · not medical advice'
        : 'Not medical advice',
    phaseLabel: phaseLabel,
    cycleDay: pregnant ? null : cycleDay,
    nextPeriodLabel: nextLabel,
    updatedAt: now,
  );
}
