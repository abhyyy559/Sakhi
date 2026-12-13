import 'package:flutter/material.dart';

import 'sakhi_redesign.dart';

/// Theme-aware colours. Every shared widget and screen should use these
/// instead of hard-coded light colours, so light mode = light surfaces with
/// dark text and dark mode = dark surfaces with light text.
bool isDarkMode(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color inkOf(BuildContext context) =>
    isDarkMode(context) ? Colors.white : Redesign.ink;

Color mutedOf(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFFB0B0B0) : Redesign.muted;

Color paperOf(BuildContext context) =>
    isDarkMode(context) ? Redesign.night : Redesign.paper;

Color cardOf(BuildContext context) =>
    isDarkMode(context) ? Redesign.nightCard : Colors.white;

Color lineOf(BuildContext context) =>
    isDarkMode(context) ? const Color(0xFF3F333C) : Redesign.hairline;

/// Current platform brightness, mirrored from [MaterialApp.builder] so
/// top-level helper widgets (which have no param for context) can still pick
/// the right light/dark colour.
Brightness currentBrightness = Brightness.light;

Color inkNow() =>
    currentBrightness == Brightness.dark ? Colors.white : Redesign.ink;
Color mutedNow() => currentBrightness == Brightness.dark
    ? const Color(0xFFB0B0B0)
    : Redesign.muted;
Color paperNow() =>
    currentBrightness == Brightness.dark ? Redesign.night : Redesign.paper;
Color cardNow() =>
    currentBrightness == Brightness.dark ? Redesign.nightCard : Colors.white;
Color lineNow() => currentBrightness == Brightness.dark
    ? const Color(0xFF3F333C)
    : Redesign.hairline;
