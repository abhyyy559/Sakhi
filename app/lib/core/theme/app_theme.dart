import 'package:flutter/material.dart';

import 'sakhi_design.dart';

/// Sakhi premium design system — "Soft UI Evolution".
///
/// Canonical tokens live in [sakhi_design.dart] ([SakhiColors], [SakhiShadows]).
/// The aliases below exist for backward compatibility — prefer [SakhiColors]
/// in new code.
///
/// Palette:
/// - Primary blush rose: #BE185D
/// - Warm background: #FDF7F4
/// - Cards: pure white #FFFFFF, 1px #F7E3EB border, soft shadows
/// - Text: #0F172A, muted #475569
///
/// Phase UI must use [CyclePhaseColors] (phase_colors.dart) — never these
/// defaults. System fonts only: no google_fonts, zero network calls.

/// Blush rose primary.
const Color sakhiBlushRose = SakhiColors.primary;

/// Warm blush scaffold background (light mode).
Color _warmBg = SakhiColors.background;

/// Hairline card border.
Color _cardBorder = SakhiColors.border;

/// Primary text ink.
Color _ink = SakhiColors.text;

/// Muted secondary text.
Color _muted = SakhiColors.muted;

/// Standard card corner radius — canonical token, imported from
/// sakhi_design.dart (single source of truth).

/// Soft shadow for elevated cards — softer than flat, clearer than
/// neumorphism. Blur 20, offset (0, 4), very low opacity.
const BoxShadow sakhiSoftShadow = SakhiShadows.soft;

/// Serif helpers ([serifDisplay], [serifHeadline]) live in sakhi_design.dart
/// alongside the other canonical tokens.

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: sakhiBlushRose,
        brightness: Brightness.light,
      ).copyWith(
        primary: sakhiBlushRose,
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFFBE9F1),
        onPrimaryContainer: const Color(0xFF831843),
        surface: _warmBg,
        onSurface: _ink,
        onSurfaceVariant: _muted,
        outlineVariant: _cardBorder,
        surfaceContainerLowest: _warmBg,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: _warmBg,
    cardTheme: CardThemeData(
      elevation: 3,
      shadowColor: const Color(0x1F6B0F2A),
      surfaceTintColor: Colors.transparent,
      color: Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(sakhiCardRadius),
        side: BorderSide(color: _cardBorder, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: sakhiBlushRose,
        foregroundColor: Colors.white,
        disabledBackgroundColor: sakhiBlushRose.withValues(alpha: 0.35),
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: sakhiBlushRose,
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        shape: const StadiumBorder(),
        side: const BorderSide(color: sakhiBlushRose, width: 1.5),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: sakhiBlushRose,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: _ink,
        minimumSize: const Size(44, 44),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _cardBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: sakhiBlushRose, width: 1.5),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _cardBorder, width: 1),
      ),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: _ink,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: _ink,
        letterSpacing: -0.2,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      elevation: 0,
      shadowColor: const Color(0x1F6B0F2A),
      surfaceTintColor: Colors.transparent,
      indicatorColor: const Color(0xFFFBE9F1),
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? sakhiBlushRose : _muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? sakhiBlushRose : _muted,
          size: 24,
        );
      }),
    ),
    chipTheme: ChipThemeData(
      shape: StadiumBorder(),
      side: BorderSide(color: _cardBorder),
      backgroundColor: _ink.withValues(alpha: 0.05),
      selectedColor: sakhiBlushRose.withValues(alpha: 0.16),
      checkmarkColor: sakhiBlushRose,
      labelStyle: TextStyle(color: _ink, fontWeight: FontWeight.w600),
      secondaryLabelStyle: TextStyle(color: _ink, fontWeight: FontWeight.w600),
      iconTheme: const IconThemeData(color: sakhiBlushRose, size: 16),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      selectionColor: Color(0x33BE185D),
      selectionHandleColor: sakhiBlushRose,
      cursorColor: sakhiBlushRose,
    ),
    dividerTheme: DividerThemeData(
      color: _cardBorder,
      thickness: 1,
      space: 1,
    ),
    textTheme: const TextTheme().copyWith(
      displayLarge: serifDisplay(40),
      displayMedium: serifDisplay(34),
      displaySmall: serifDisplay(28),
      headlineLarge: serifHeadline(26),
      headlineMedium: serifHeadline(22),
      headlineSmall: serifHeadline(20),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: _ink,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: _ink,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _ink,
      ),
      bodyLarge: TextStyle(fontSize: 16, color: _ink, height: 1.5),
      bodyMedium: TextStyle(fontSize: 14, color: _muted, height: 1.55),
      bodySmall: TextStyle(fontSize: 12, color: _muted, height: 1.5),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: _ink,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: _muted,
        letterSpacing: 0.8,
      ),
    ),
  );
}

ThemeData buildDarkAppTheme() {
  // True-black, neutral dark mode. The phase colours are the only colour in
  // the UI — the shell itself stays black/white/grey so text is crisp and
  // nothing reads as pink-tinted.
  const darkBg = Color(0xFF000000);
  const darkCard = Color(0xFF101010);
  const darkBorder = Color(0xFF2A2A2A);
  const darkInk = Color(0xFFFFFFFF);
  const darkMuted = Color(0xFFB0B0B0);
  const darkPrimary = Color(0xFFFFFFFF);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF9E9E9E),
        brightness: Brightness.dark,
      ).copyWith(
        primary: darkPrimary,
        onPrimary: Colors.black,
        surface: darkBg,
        onSurface: darkInk,
        onSurfaceVariant: darkMuted,
        outlineVariant: darkBorder,
        surfaceContainerLowest: darkBg,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: darkBg,
    cardTheme: CardThemeData(
      elevation: 2,
      shadowColor: Colors.black54,
      surfaceTintColor: Colors.transparent,
      color: darkCard,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(sakhiCardRadius),
        side: const BorderSide(color: darkBorder, width: 1),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: darkPrimary,
        foregroundColor: Colors.black,
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: darkPrimary,
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        shape: const StadiumBorder(),
        side: const BorderSide(color: darkPrimary, width: 1.5),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: darkPrimary,
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: darkInk,
        minimumSize: const Size(44, 44),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkCard,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: darkBorder, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: darkPrimary, width: 1.5),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: darkBorder, width: 1),
      ),
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: darkInk,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: darkInk,
        letterSpacing: -0.2,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: darkCard,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      indicatorColor: const Color(0xFF1E1E1E),
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? darkPrimary : darkMuted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? darkPrimary : darkMuted,
          size: 24,
        );
      }),
    ),
    // Selected states must NOT become a light block with light text in dark.
    // Keep surfaces dark; use subtle tint + light label + contrast check.
    chipTheme: ChipThemeData(
      shape: StadiumBorder(),
      side: const BorderSide(color: darkBorder),
      backgroundColor: darkCard,
      selectedColor: darkPrimary.withValues(alpha: 0.18),
      checkmarkColor: darkInk,
      labelStyle: const TextStyle(
        color: darkInk,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: const TextStyle(
        color: darkInk,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: const IconThemeData(color: darkInk, size: 16),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      selectionColor: Color(0x5AFFFFFF),
      selectionHandleColor: Color(0xFFE9A7B3),
      cursorColor: darkInk,
    ),
    textTheme: const TextTheme().copyWith(
      displayLarge: serifDisplay(40, color: darkInk),
      displayMedium: serifDisplay(34, color: darkInk),
      displaySmall: serifDisplay(28, color: darkInk),
      headlineLarge: serifHeadline(26, color: darkInk),
      headlineMedium: serifHeadline(22, color: darkInk),
      headlineSmall: serifHeadline(20, color: darkInk),
      titleLarge: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: darkInk,
        letterSpacing: -0.2,
      ),
      titleMedium: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: darkInk,
      ),
      titleSmall: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: darkInk,
      ),
      bodyLarge: const TextStyle(fontSize: 16, color: darkInk, height: 1.5),
      bodyMedium: const TextStyle(fontSize: 14, color: darkMuted, height: 1.55),
      bodySmall: const TextStyle(fontSize: 12, color: darkMuted, height: 1.5),
      labelLarge: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: darkInk,
      ),
      labelSmall: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: darkMuted,
        letterSpacing: 0.8,
      ),
    ),
  );
}
