import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/database/device_secure_storage.dart';

import 'symptom_chip.dart';

/// The user's own symptom choices, shown in the daily log next to the
/// canonical twelve.
///
/// A custom symptom is stored like any other: a slug key in the `symptoms`
/// table's `symptomType` column, with the label kept here on-device.
/// Removing a choice only removes it from future log screens — days already
/// logged keep their rows and still display via [symptomLabelFromKey].
/// Encrypted backups hold the logged symptom keys. The list of custom
/// labels is a device preference and stays in secure storage.
abstract final class CustomSymptoms {
  static const _prefsKey = 'sakhi_custom_symptoms';

  static final ValueNotifier<List<(String, String)>> notifier = ValueNotifier(
    const [],
  );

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
    final prefs = await SharedPreferences.getInstance();
    var raw = await deviceSecureStorage.read(key: _prefsKey);
    final legacy = prefs.getString(_prefsKey);
    if (legacy != null) {
      if (raw == null) {
        await deviceSecureStorage.write(key: _prefsKey, value: legacy);
        if (await deviceSecureStorage.read(key: _prefsKey) != legacy) {
          throw StateError('Could not migrate custom symptoms');
        }
        raw = legacy;
      }
      if (!await prefs.remove(_prefsKey)) {
        throw StateError('Could not clear legacy custom symptoms');
      }
    }
    final parsed = <(String, String)>[];
    if (raw != null) {
      Object? entries;
      try {
        entries = jsonDecode(raw);
      } on FormatException {
        // Existing logged symptoms still have their canonical slug. A bad
        // optional label list must not block access to the user's history.
      }
      if (entries is List) {
        for (final entry in entries) {
          if (entry case [final String key, final String label]
              when key.isNotEmpty && label.isNotEmpty) {
            parsed.add((key, label));
          }
        }
      }
    }
    notifier.value = parsed;
  }

  static Future<void> _pending = Future.value();
  static Future<void> get pendingWrites => _pending;

  static Future<T> _serialize<T>(Future<T> Function() action) {
    final next = _pending.then((_) => action());
    _pending = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// Add [rawLabel] as a custom symptom. Returns false (and changes nothing)
  /// when the label is blank/too long, duplicates a canonical or existing
  /// custom symptom, or produces no usable key.
  static Future<bool> add(String rawLabel) => _serialize(() async {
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
    await _persist([...items, (key, label)]);
    return true;
  });

  /// Remove a custom symptom choice. Already-logged rows are untouched.
  static Future<void> remove(String key) => _serialize(() async {
    await _persist(items.where((e) => e.$1 != key).toList());
  });

  static Future<void> _persist(List<(String, String)> next) async {
    await deviceSecureStorage.write(
      key: _prefsKey,
      value: jsonEncode([
        for (final e in next) [e.$1, e.$2],
      ]),
    );
    notifier.value = next;
  }
}
