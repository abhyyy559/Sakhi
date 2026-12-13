import 'package:flutter/material.dart';

import 'sakhi_design.dart';

// Keep the light scheme independent of the last theme rendered by the app.
const sakhiBlushRose = SakhiColors.primary;
const _warmBg = Color(0xFFFFFAF4);
const _cardBorder = Color(0xFFE9DED9);
const _ink = Color(0xFF301F29);
const _muted = Color(0xFF695861);
const sakhiSoftShadow = SakhiShadows.soft;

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
    fontFamily: 'Inter',
    colorScheme: scheme,
    scaffoldBackgroundColor: _warmBg,
    cardTheme: CardThemeData(
      elevation: 1,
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
          fontFamily: 'Inter',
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
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: sakhiBlushRose,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: _ink,
        minimumSize: const Size(48, 48),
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
        fontFamily: 'Fraunces',
        fontSize: 24,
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
          fontFamily: 'Inter',
          fontSize: 11,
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
      labelStyle: TextStyle(
        fontFamily: 'Inter',
        color: _ink,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: 'Inter',
        color: _ink,
        fontWeight: FontWeight.w600,
      ),
      iconTheme: const IconThemeData(color: sakhiBlushRose, size: 16),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      selectionColor: Color(0x33BE185D),
      selectionHandleColor: sakhiBlushRose,
      cursorColor: sakhiBlushRose,
    ),
    dividerTheme: DividerThemeData(color: _cardBorder, thickness: 1, space: 1),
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
  const darkBg = Color(0xFF151116);
  const darkCard = Color(0xFF211B20);
  const darkBorder = Color(0xFF3F333C);
  const darkInk = Color(0xFFFFFFFF);
  const darkMuted = Color(0xFFB0B0B0);
  const darkPrimary = Color(0xFFFFB5C7);

  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFFE9A7B3),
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
    fontFamily: 'Inter',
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
          fontFamily: 'Inter',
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
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: darkPrimary,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: darkInk,
        minimumSize: const Size(48, 48),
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
        fontFamily: 'Fraunces',
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: darkInk,
        letterSpacing: -0.2,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: darkCard,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      indicatorColor: const Color(0xFF492639),
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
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
        fontFamily: 'Inter',
        color: darkInk,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: const TextStyle(
        fontFamily: 'Inter',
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
