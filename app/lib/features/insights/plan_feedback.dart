import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Explicit feedback for the daily-plan recommender.
///
/// Only two signals are stored, both local: how many times an action id was
/// saved, and how many times it was dismissed. There is no implicit tracking,
/// no dwell time, no analytics — the user can see and clear it.
class PlanFeedback {
  const PlanFeedback({
    this.saved = const <String, int>{},
    this.dismissed = const <String, int>{},
  });

  final Map<String, int> saved;
  final Map<String, int> dismissed;

  int get totalSignals =>
      saved.values.fold(0, (a, b) => a + b) +
      dismissed.values.fold(0, (a, b) => a + b);

  PlanFeedback copyWith({
    Map<String, int>? saved,
    Map<String, int>? dismissed,
  }) {
    return PlanFeedback(
      saved: saved ?? this.saved,
      dismissed: dismissed ?? this.dismissed,
    );
  }

  Map<String, Object?> toJson() => {'saved': saved, 'dismissed': dismissed};

  static PlanFeedback fromJson(Map<String, Object?> json) {
    Map<String, int> read(String key) {
      final raw = json[key];
      if (raw is! Map) return const <String, int>{};
      final out = <String, int>{};
      raw.forEach((k, v) {
        if (k is String && v is num) out[k] = v.toInt();
      });
      return out;
    }

    return PlanFeedback(saved: read('saved'), dismissed: read('dismissed'));
  }
}

class PlanFeedbackNotifier extends Notifier<PlanFeedback> {
  static const _key = 'sakhi_plan_feedback_v1';
  late Future<void> _loaded;

  @override
  PlanFeedback build() {
    _loaded = _load();
    return const PlanFeedback();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (!ref.mounted || raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        state = PlanFeedback.fromJson(decoded);
      } else if (decoded is Map) {
        state = PlanFeedback.fromJson(Map<String, Object?>.from(decoded));
      }
    } catch (_) {
      // A corrupt preferences value must never break Insights.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (ref.mounted) await prefs.setString(_key, jsonEncode(state.toJson()));
    } catch (_) {
      // Best effort; the in-memory ranking still updates this session.
    }
  }

  Future<void> toggleSaved(String id) async {
    await _loaded;
    if (!ref.mounted) return;
    final next = Map<String, int>.from(state.saved);
    if (next.containsKey(id)) {
      next.remove(id);
    } else {
      next[id] = 1;
    }
    // Saving is the opposite signal to dismissing.
    final dismissed = Map<String, int>.from(state.dismissed)..remove(id);
    state = state.copyWith(saved: next, dismissed: dismissed);
    await _persist();
  }

  Future<void> dismiss(String id) async {
    await _loaded;
    if (!ref.mounted) return;
    final next = Map<String, int>.from(state.dismissed);
    next[id] = (next[id] ?? 0) + 1;
    final saved = Map<String, int>.from(state.saved)..remove(id);
    state = state.copyWith(dismissed: next, saved: saved);
    await _persist();
  }

  Future<void> clear() async {
    await _loaded;
    if (!ref.mounted) return;
    state = const PlanFeedback();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {
      // Best effort.
    }
  }
}

final planFeedbackProvider =
    NotifierProvider<PlanFeedbackNotifier, PlanFeedback>(
      PlanFeedbackNotifier.new,
    );
