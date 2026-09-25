import 'package:flutter/material.dart';

/// "Soft UI Evolution" design tokens for Sakhi.
///
/// White cards on a warm background, soft low-opacity shadows, 20px radii,
/// Georgia serif display type with clean sans body. System fonts only —
/// no google_fonts, zero network calls.
abstract final class SakhiColors {
  /// Warm page background.
  static const background = Color(0xFFFDF7F4);

  /// Blush rose — primary brand color.
  static const primary = Color(0xFFBE185D);

  /// Soft blush tint for selected states.
  static Color get primaryTint => primary.withValues(alpha: 0.12);

  /// Headline / body text.
  static const text = Color(0xFF0F172A);

  /// Secondary text.
  static const muted = Color(0xFF475569);

  /// Card borders / dividers.
  static const border = Color(0xFFF7E3EB);

  /// Card surface.
  static const card = Colors.white;
}

/// Soft depth: blur 20, offset (0, 4), low opacity.
abstract final class SakhiShadows {
  static const soft = BoxShadow(
    color: Color(0x120F172A),
    blurRadius: 20,
    offset: Offset(0, 4),
  );

  static const softSm = BoxShadow(
    color: Color(0x0D0F172A),
    blurRadius: 12,
    offset: Offset(0, 2),
  );
}

/// Standard card radius.
const sakhiCardRadius = 20.0;

/// Standard decoration for a white Soft-UI card.
BoxDecoration sakhiCardDecoration({double radius = sakhiCardRadius}) {
  return BoxDecoration(
    color: SakhiColors.card,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: SakhiColors.border, width: 1),
    boxShadow: const [SakhiShadows.soft],
  );
}

/// Georgia serif display style (system serif fallback — no webfont fetch).
TextStyle sakhiSerif({
  double size = 24,
  FontWeight weight = FontWeight.w700,
  Color color = SakhiColors.text,
  double letterSpacing = -0.25,
}) {
  return TextStyle(
    fontFamily: 'Georgia',
    fontFamilyFallback: const ['serif'],
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
  );
}

/// Elegant serif for hero / display text.
///
/// System fonts only — Georgia with a generic serif fallback.
/// The core tracking module makes zero network calls; remote font fetching
/// would violate that constraint.
TextStyle serifDisplay(double fontSize, {Color? color}) => TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: const ['serif'],
  fontSize: fontSize,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.5,
  height: 1.15,
  color: color,
);

/// Serif for headlines and emphasized headings (slightly tighter rhythm).
TextStyle serifHeadline(double fontSize, {Color? color}) => TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: const ['serif'],
  fontSize: fontSize,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.25,
  height: 1.25,
  color: color,
);
