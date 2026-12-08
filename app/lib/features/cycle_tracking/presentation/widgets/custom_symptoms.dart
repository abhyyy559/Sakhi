import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'symptom_chip.dart';

/// The user's own symptom choices, shown in the daily log next to the
/// canonical twelve.
///
/// A custom symptom is stored like any other: a slug key in the `symptoms`
/// table's `symptomType` column, with the label kept here on-device.
/// Removing a choice only removes it from future log screens — days already
/// logged keep their rows and still display via [symptomLabelFromKey].
/// Nothing leaves the device; the labels ride along in encrypted backups as
/// part of the symptom rows themselves.
abstract final class CustomSymptoms {
  static const _prefsKey = 'sakhi_custom_symptoms';

  static final ValueNotifier<List<(String, String)>> notifier =
      ValueNotifier(const []);

  /// (key, label) pairs in the order the user added them.
  static List<(String, String)> get items => notifier.value;

  static String? labelFor(String key) {
    for (final (k, label) in items) {
      if (k == key) return label;
    }
    return null;
  }

  /// Load persisted choices. Call once at app start.
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final parsed = <(String, String)>[];
      for (final entry in decoded) {
        if (entry is List &&
            entry.length == 2 &&
            entry[0] is String &&
            entry[1] is String &&
            (entry[0] as String).isNotEmpty &&
            (entry[1] as String).isNotEmpty) {
          parsed.add((entry[0] as String, entry[1] as String));
        }
      }
      notifier.value = parsed;
    } catch (_) {
      // A corrupt preference must never block startup; start with none.
    }
  }

  /// Add [rawLabel] as a custom symptom. Returns false (and changes nothing)
  /// when the label is blank/too long, duplicates a canonical or existing
  /// custom symptom, or produces no usable key.
  static Future<bool> add(String rawLabel) async {
    final label = rawLabel.trim();
    if (label.isEmpty || label.length > 30) return false;
    final key = symptomKeyFromLabel(label);
    if (key.isEmpty || canonicalSymptoms.containsKey(key)) return false;
    final lower = label.toLowerCase();
    if (canonicalSymptoms.values.any((v) => v.toLowerCase() == lower)) {
      return false;
    }
    for (final (existingKey, existingLabel) in items) {
      if (existingKey == key || existingLabel.toLowerCase() == lower) {
        return false;
      }
    }
    notifier.value = [...items, (key, label)];
    await _persist();
    return true;
  }

  /// Remove a custom symptom choice. Already-logged rows are untouched.
  static Future<void> remove(String key) async {
    notifier.value = items.where((e) => e.$1 != key).toList();
    await _persist();
  }

  static Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefsKey,
        jsonEncode([for (final e in items) [e.$1, e.$2]]),
      );
    } catch (_) {/* ignore — in-memory choice still applies this session */}
  }
}
