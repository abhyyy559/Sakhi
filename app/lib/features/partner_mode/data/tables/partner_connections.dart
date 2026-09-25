import 'package:drift/drift.dart';

/// A pairing with a partner device.
/// The 6-digit [connectionCode] is a rendezvous token, NOT the transport —
/// see CLAUDE.md "Partner pairing" for the transport decision.
class PartnerConnections extends Table {
  @override
  String get tableName => 'partner_connections';

  IntColumn get id => integer().autoIncrement()();
  // Stable per-device identifier (NOT advertising ID — generate our own UUID
  // on first launch and store in secure storage).
  TextColumn get partnerDeviceId => text()();
  // The 6-digit pairing code. It is a rendezvous token, NOT the transport.
  TextColumn get connectionCode => text().withLength(min: 6, max: 6)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  // Null = active. Set on revoke; revocation is immediate and local.
  DateTimeColumn get revokedAt => dateTime().nullable()();
}
