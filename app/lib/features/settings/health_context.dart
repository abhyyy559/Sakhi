import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/database/device_secure_storage.dart';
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

  static const _secureKey = 'sakhi_health_context_v1';
  late Future<void> loaded;
  Future<void> _pendingWrite = Future.value();
  Future<void> get pendingWrites => _pendingWrite;

  @override
  HealthContext build() {
    loaded = _load();
    // Bootstrap awaits this same future so forecasts never run with a
    // guessed pregnancy setting. A standalone view may only watch state.
    loaded.ignore();
    return const HealthContext();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    var value = await deviceSecureStorage.read(key: _secureKey);
    if (prefs.containsKey(_pregnantKey) || prefs.containsKey(_conditionsKey)) {
      if (value == null) {
        value = jsonEncode({
          'pregnant': prefs.getBool(_pregnantKey) ?? false,
          'conditions': prefs.getStringList(_conditionsKey) ?? <String>[],
        });
        await deviceSecureStorage.write(key: _secureKey, value: value);
        if (await deviceSecureStorage.read(key: _secureKey) != value) {
          throw StateError('Could not migrate health preferences');
        }
      }
      if (!await prefs.remove(_pregnantKey) ||
          !await prefs.remove(_conditionsKey)) {
        throw StateError('Could not clear legacy health preferences');
      }
    }
    if (value == null || !ref.mounted) return;
    final record = jsonDecode(value) as Map<String, dynamic>;
    state = HealthContext(
      pregnant: record['pregnant'] as bool,
      conditions: (record['conditions'] as List).cast<String>().toSet(),
    );
  }

  Future<void> _change(HealthContext Function(HealthContext) update) {
    final write = _pendingWrite.then((_) async {
      await loaded;
      final next = update(state);
      await deviceSecureStorage.write(
        key: _secureKey,
        value: jsonEncode({
          'pregnant': next.pregnant,
          'conditions': next.conditions.toList()..sort(),
        }),
      );
      if (ref.mounted) state = next;
    });
    _pendingWrite = write.catchError((_) {});
    return write;
  }

  Future<void> setPregnant(bool value) =>
      _change((current) => current.copyWith(pregnant: value));

  Future<void> toggleCondition(String label) => _change((current) {
    final next = Set<String>.from(current.conditions);
    if (!next.remove(label)) next.add(label);
    return current.copyWith(conditions: next);
  });

  Future<void> clear() => _change((_) => const HealthContext());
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
