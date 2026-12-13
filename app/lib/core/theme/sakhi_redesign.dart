import 'package:flutter/material.dart';

import 'package:sakhi/core/theme/phase_colors.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/theme_aware.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// Visual system for the 2026 redesign (the attached "core-redesign" artboards).
///
/// One idea: warm paper, oversized serif numbers, generous space, and the
/// four phase colours doing all the decoration. System fonts only — no
/// network fetches, so the app's zero-telemetry claim stays true.
abstract final class Redesign {
  static Color get paper => SakhiColors.background;
  static Color get ink => SakhiColors.text;
  static Color get muted => SakhiColors.muted;
  static Color get hairline => SakhiColors.border;
  static const rose = Color(0xFFB54A5E);
  static const roseDark = Color(0xFF8F3547);
  static const night = Color(0xFF000000);
  static const nightCard = Color(0xFF101010);
  static const mintSurface = Color(0xFFE7F2EA);
  static const lavender = Color(0xFF9B8EC4);
  static const coral = Color(0xFFE8A87C);
  static const radius = 22.0;

  static BoxDecoration get card => BoxDecoration(
    color: SakhiColors.card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: hairline),
  );

  static BoxDecoration get darkCard => BoxDecoration(
    color: nightCard,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: Color(0x33FFFFFF)),
  );

  /// The mint/rose phase canvas with softly rounded bottom edge.
  static BoxDecoration phaseSurface(Color phaseColor) => BoxDecoration(
    color: phaseColor.withValues(alpha: 0.16),
    borderRadius: BorderRadius.vertical(bottom: Radius.circular(48)),
  );
}

/// Oversized serif display line, e.g. "Good morning" or a cycle-day number.
class SakhiDisplay extends StatelessWidget {
  const SakhiDisplay(
    this.text, {
    super.key,
    this.size = 52,
    this.color,
    this.height = 1.05,
  });

  final String text;
  final double size;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: 'Georgia',
      fontFamilyFallback: ['serif'],
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: -1.5,
      height: height,
      color: color ?? SakhiColors.text,
    ),
  );
}

/// Small uppercase section label ("Coming up", "Symptoms", "Mood").
class SakhiLabel extends StatelessWidget {
  const SakhiLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.2,
      color: color ?? SakhiColors.muted,
    ),
  );
}

/// Wide pill primary action — the single strongest affordance on a screen.
class SakhiPrimaryButton extends StatelessWidget {
  const SakhiPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = Redesign.rose,
    this.textColor = Colors.white,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 58),
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        onPressed: onPressed,
        child: Text(label, textAlign: TextAlign.center),
      ),
    ),
  );
}

/// Date pill used in Log ("Today, 12 Oct") and the calendar.
class SakhiDatePill extends StatelessWidget {
  const SakhiDatePill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
    decoration: BoxDecoration(
      color: SakhiColors.card,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: Redesign.hairline),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: Redesign.ink,
      ),
    ),
  );
}

/// One row in the "Coming up" list (dot, label, relative time).
class SakhiUpcomingRow extends StatelessWidget {
  const SakhiUpcomingRow({
    super.key,
    required this.label,
    required this.when,
    required this.color,
    this.border = true,
  });

  final String label;
  final String when;
  final Color color;
  final bool border;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: border
        ? BoxDecoration(
            border: Border(bottom: BorderSide(color: Redesign.hairline)),
          )
        : null,
    child: Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 16, color: inkOf(context)),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            when,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Redesign.ink,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Phase swatch used by the redesigned phase-aware surfaces.
Color phaseSurface(CyclePhase phase) => phase.color;
