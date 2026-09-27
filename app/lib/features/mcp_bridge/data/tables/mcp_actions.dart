import 'package:drift/drift.dart';

import '../../../partner_mode/data/tables/partner_connections.dart';

/// Append-only audit log of care actions. In MVP the "MCP bridge" is a stub:
/// rows record intent + deep-link handoff, NOT a live MCP tool call.
///
/// NOTE (v1 schema review): this table currently has no writers — the
/// partner care-action UI is not built yet. It is kept deliberately as
/// reserved schema for that feature (dropping it would force a v3
/// migration for zero runtime benefit). Before v1 ships, either wire the
/// writers or drop the table.
class McpActions extends Table {
  @override
  String get tableName => 'mcp_actions';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get connectionId => integer().nullable().references(
    PartnerConnections,
    #id,
    onDelete: KeyAction.setNull,
  )();
  // Canonical tool ids (MVP): order_comfort_food, send_wellness_kit,
  // plan_date_night, send_encouragement. The bridge resolves each to a
  // platform deep-link with prefilled intent.
  TextColumn get toolId => text()();
  TextColumn get parametersJson => text().withDefault(const Constant('{}'))();
  // pending → confirmed → completed | failed | cancelled. Never updated to
  // rewrite history — new rows for retries.
  TextColumn get status => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Canonical care-action tool ids (MVP stub).
abstract final class McpToolIds {
  static const orderComfortFood = 'order_comfort_food';
  static const sendWellnessKit = 'send_wellness_kit';
  static const planDateNight = 'plan_date_night';
  static const sendEncouragement = 'send_encouragement';

  static const all = <String>[
    orderComfortFood,
    sendWellnessKit,
    planDateNight,
    sendEncouragement,
  ];
}

/// Lifecycle states for a care action. Append-only: retries are new rows.
abstract final class McpActionStatus {
  static const pending = 'pending';
  static const confirmed = 'confirmed';
  static const completed = 'completed';
  static const failed = 'failed';
  static const cancelled = 'cancelled';
}
