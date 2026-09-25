import 'package:drift/drift.dart';

import 'partner_connections.dart';

/// Consent scopes: exactly which fields the partner may see.
/// ALL ROWS DEFAULT TO isEnabled = false. The user opts in per field.
class SharedScopes extends Table {
  @override
  String get tableName => 'shared_scopes';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get connectionId => integer().references(
    PartnerConnections,
    #id,
    onDelete: KeyAction.cascade,
  )();
  // Canonical field names: phase, symptoms, fertile_window, mood_energy,
  // next_period_eta. Unknown names are ignored by the partner dashboard.
  TextColumn get fieldName => text()();
  BoolColumn get isEnabled => boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
    {connectionId, fieldName},
  ];
}

/// Canonical consent-scope field names. Seed rows for a new connection cover
/// all of these, every one disabled — the user opts in per field.
abstract final class SharedScopeFields {
  static const phase = 'phase';
  static const symptoms = 'symptoms';
  static const fertileWindow = 'fertile_window';
  static const moodEnergy = 'mood_energy';
  static const nextPeriodEta = 'next_period_eta';

  static const all = <String>[
    phase,
    symptoms,
    fertileWindow,
    moodEnergy,
    nextPeriodEta,
  ];
}
