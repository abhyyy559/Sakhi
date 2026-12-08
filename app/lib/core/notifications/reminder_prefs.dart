import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';

/// Which reminder kinds are enabled. Persisted on-device only.
///
/// Every kind is **on by default** (the previous behaviour), and the user can
/// turn each one off independently in Settings → Reminders. Nothing is
/// uploaded; this is a local preference.
abstract final class ReminderPrefs {
  static const _prefix = 'sakhi_reminder_';

  static String _key(ReminderKind kind) => '$_prefix${kind.name}';

  static final Map<ReminderKind, bool> _values = {
    for (final kind in ReminderKind.values) kind: true,
  };

  static final Map<ReminderKind, ValueNotifier<bool>> _notifiers = {
    for (final kind in ReminderKind.values) kind: ValueNotifier<bool>(true),
  };

  /// Listenable mirror of one kind for UI rebuilds.
  static ValueNotifier<bool> notifier(ReminderKind kind) => _notifiers[kind]!;

  static bool isOn(ReminderKind kind) => _values[kind] ?? true;

  /// Load persisted choices. Call once at app start.
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final kind in ReminderKind.values) {
        final value = prefs.getBool(_key(kind)) ?? true;
        _values[kind] = value;
        _notifiers[kind]!.value = value;
      }
    } catch (_) {
      // Defaults (all on) already in place.
    }
  }

  /// Enable/disable one kind and persist. On-device only.
  static Future<void> set(ReminderKind kind, bool value) async {
    _values[kind] = value;
    _notifiers[kind]!.value = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key(kind), value);
    } catch (_) {
      /* ignore */
    }
  }
}
