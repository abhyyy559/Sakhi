import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/features/cycle_tracking/domain/insight_engine.dart';

/// Optional, self-reported health context. On-device only — there is no
/// account and no server to send it to.
///
/// This is **not** a diagnosis and Sakhi never interprets a condition. It
/// only changes which general information and movement suggestions are
/// shown, and it pauses period/fertile-window predictions during pregnancy
/// (predicting a period while pregnant would be dishonest).
class HealthContextNotifier extends Notifier<HealthContext> {
  static const _pregnantKey = 'sakhi_pregnant';
  static const _conditionsKey = 'sakhi_health_conditions';

  @override
  HealthContext build() {
    _load();
    return const HealthContext(ready: false);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!ref.mounted || state.ready) return;
    state = HealthContext(
      pregnant: prefs.getBool(_pregnantKey) ?? false,
      conditions: (prefs.getStringList(_conditionsKey) ?? const <String>[])
          .toSet(),
    );
  }

  Future<void> setPregnant(bool value) async {
    state = state.copyWith(pregnant: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_pregnantKey, value);
  }

  Future<void> toggleCondition(String label) async {
    final next = Set<String>.from(state.conditions);
    if (!next.remove(label)) next.add(label);
    state = state.copyWith(conditions: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_conditionsKey, next.toList()..sort());
  }

  Future<void> clear() async {
    state = const HealthContext();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_pregnantKey);
    await prefs.remove(_conditionsKey);
  }
}

final healthContextProvider =
    NotifierProvider<HealthContextNotifier, HealthContext>(
      HealthContextNotifier.new,
    );

/// The self-reported conditions Sakhi offers. Wording is deliberately plain;
/// selecting one never triggers a diagnosis or a risk score.
const knownConditions = <String>[
  'PCOS',
  'Endometriosis',
  'Fibroids',
  'Thyroid condition',
  'Breast cancer (current or past)',
];
