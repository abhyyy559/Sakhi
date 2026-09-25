import 'package:flutter/material.dart';

import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';

/// Phase-aware color system for Sakhi.
///
/// Spec colors — NEVER use default Material colors for phase UI:
/// - Menstrual: #C97B84 (warm rose)
/// - Follicular: #7BC9A6 (fresh mint)
/// - Ovulatory: #E8A87C (soft coral)
/// - Luteal: #9B8EC4 (calm lavender)
extension CyclePhaseColors on CyclePhase {
  /// Primary color for the phase (chips, rings, accents).
  Color get color {
    switch (this) {
      case CyclePhase.menstrual:
        return const Color(0xFFC97B84);
      case CyclePhase.follicular:
        return const Color(0xFF7BC9A6);
      case CyclePhase.ovulatory:
        return const Color(0xFFE8A87C);
      case CyclePhase.luteal:
        return const Color(0xFF9B8EC4);
    }
  }

  /// Soft background tint derived from the phase color (cards, banners).
  Color get tint => Color.lerp(color, Colors.white, 0.88)!;

  /// Soft background tint for dark mode (phase color mixed into near-black).
  Color get darkTint => Color.lerp(const Color(0xFF121212), color, 0.18)!;

  /// On-color for text/icons drawn over [color].
  Color get onColor => Colors.white;
}
