import 'package:drift/drift.dart';

import 'partner_connections.dart';

/// Consent scopes: exactly which fields the partner may see.
/// ALL ROWS DEFAULT TO isEnabled = false. The user opts in per field.
///
/// The canonical list is the CLOSED set from the safety model — derived
/// summaries only. Raw logs, symptoms, mood/energy/pain, notes,
/// sexual-activity data, and history can never appear here: there is no
/// field name for them, so no consent row can enable them.
class SharedScopes extends Table {
  @override
  String get tableName => 'shared_scopes';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get connectionId => integer().references(
    PartnerConnections,
    #id,
    onDelete: KeyAction.cascade,
  )();
  // Canonical field names (see PartnerFields): period_dates, fertile_window,
  // ovulation_day, pms_window, next_period_eta. Unknown names are ignored
  // by the partner dashboard.
  TextColumn get fieldName => text()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {connectionId, fieldName},
  ];
}

/// Canonical consent-scope field names. Seed rows for a new connection cover
/// all of these, every one disabled — the user opts in per field (or via a
/// preset, which flips a known subset on).
///
/// NOTE: v1 shipped 'phase', 'symptoms', and 'mood_energy' here. Those were
/// never shareable under the safety model; the v1->v2 migration deletes any
/// such rows. 'symptoms' and 'mood_energy' in particular must never be
/// re-added: raw health data never leaves the device through partner mode.
abstract final class SharedScopeFields {
  static const periodDates = 'period_dates';
  static const fertileWindow = 'fertile_window';
  static const ovulationDay = 'ovulation_day';
  static const pmsWindow = 'pms_window';
  static const nextPeriodEta = 'next_period_eta';

  static const all = <String>[
    periodDates,
    fertileWindow,
    ovulationDay,
    pmsWindow,
    nextPeriodEta,
  ];

  /// Enabled by the 'period_timing' preset (default, narrowest).
  static const periodTiming = <String>[nextPeriodEta];

  /// Enabled by the 'cycle_phases' preset.
  static const cyclePhases = <String>[
    periodDates,
    fertileWindow,
    ovulationDay,
    nextPeriodEta,
  ];
}
