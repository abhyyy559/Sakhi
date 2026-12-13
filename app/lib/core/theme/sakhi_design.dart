import 'package:flutter/material.dart';

/// "Soft UI Evolution" design tokens for Sakhi.
///
/// White cards on a warm background, soft low-opacity shadows, 20px radii,
/// Fraunces serif display type with clean sans body. Bundled fonts only —
/// no google_fonts, zero network calls.
abstract final class SakhiColors {
  /// Mirrored from MaterialApp.builder so every screen, shared widget and
  /// token flips together. Light = warm surfaces + dark text; dark = black
  /// surfaces + light text.
  static Brightness brightness = Brightness.light;

  static bool get isDark => brightness == Brightness.dark;

  /// Warm page background (light) / true black (dark).
  static Color get background =>
      isDark ? const Color(0xFF151116) : const Color(0xFFFFFAF4);

  /// Blush rose — primary brand color.
  static const primary = Color(0xFFBE185D);

  /// Soft blush tint for selected states.
  static Color get primaryTint => primary.withValues(alpha: 0.12);

  /// Rose used for TEXT on surfaces. The brand rose is too dark on black,
  /// so dark mode uses the lighter rose from the brand sheet.
  static Color get accentText =>
      isDark ? const Color(0xFFE9A7B3) : const Color(0xFFBE185D);

  /// Headline / body text.
  static Color get text =>
      isDark ? const Color(0xFFFFFFFF) : const Color(0xFF301F29);

  /// Secondary text.
  static Color get muted =>
      isDark ? const Color(0xFFB0B0B0) : const Color(0xFF695861);

  /// Card borders / dividers.
  static Color get border =>
      isDark ? const Color(0xFF3F333C) : const Color(0xFFE9DED9);

  /// Card surface.
  static Color get card => isDark ? const Color(0xFF211B20) : Colors.white;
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
    boxShadow: [SakhiShadows.soft],
  );
}

/// Fraunces serif display style (bundled serif — no webfont fetch).
TextStyle sakhiSerif({
  double size = 24,
  FontWeight weight = FontWeight.w700,
  Color? color,
  double letterSpacing = -0.25,
}) {
  return TextStyle(
    fontFamily: 'Fraunces',
    fontFamilyFallback: const ['serif'],
    fontSize: size,
    fontWeight: weight,
    color: color ?? SakhiColors.text,
    letterSpacing: letterSpacing,
  );
}

/// Elegant serif for hero / display text.
///
/// Bundled fonts only — Fraunces with a generic serif fallback.
/// The core tracking module makes zero network calls; remote font fetching
/// would violate that constraint.
TextStyle serifDisplay(double fontSize, {Color? color}) => TextStyle(
  fontFamily: 'Fraunces',
  fontFamilyFallback: const ['serif'],
  fontSize: fontSize,
  fontWeight: FontWeight.w400,
  letterSpacing: -0.5,
  height: 1.15,
  color: color,
);

/// Serif for headlines and emphasized headings (slightly tighter rhythm).
TextStyle serifHeadline(double fontSize, {Color? color}) => TextStyle(
  fontFamily: 'Fraunces',
  fontFamilyFallback: const ['serif'],
  fontSize: fontSize,
  fontWeight: FontWeight.w400,
  letterSpacing: -0.25,
  height: 1.25,
  color: color,
);
