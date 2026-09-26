import 'package:drift/drift.dart';

/// A pairing with a trusted person. ONE active row at a time per device —
/// enforced in [PartnerRepository.createConnection], not just in the UI.
///
/// The connection row is the consent grant: it records WHO (display name),
/// WHAT (scope preset + per-field rows in shared_scopes), and UNTIL WHEN
/// (expiresAt). Revocation stamps [revokedAt] and deletes the crypto keys
/// from secure storage; the row itself is kept for the audit trail.
class PartnerConnections extends Table {
  @override
  String get tableName => 'partner_connections';

  IntColumn get id => integer().autoIncrement()();

  /// Owner-chosen display name shown to the partner ("Shared by [name]")
  /// and in the owner's dashboard. Free text, never a phone number.
  TextColumn get displayName => text().withDefault(const Constant(''))();

  // Stable per-device identifier (NOT advertising ID — generate our own UUID
  // on first launch and store in secure storage).
  TextColumn get partnerDeviceId => text()();

  /// The 6-char manual fallback code for the CURRENT pairing session.
  /// Regenerated for every pairing/QR; verified against the live session,
  /// not just the row.
  TextColumn get connectionCode => text().withLength(min: 6, max: 6)();

  /// Consent scope preset: 'period_timing' | 'cycle_phases' | 'custom'.
  /// Per-field toggles live in shared_scopes.
  TextColumn get scopePreset =>
      text().withDefault(const Constant('period_timing'))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Consent expiry. Null = until revoked. Past expiry => sharing stops;
  /// the owner gets a discreet renewal prompt. No auto-renewal, ever.
  DateTimeColumn get expiresAt => dateTime().nullable()();

  /// 'active' | 'revoked' | 'expired'. Derived from revokedAt/expiresAt at
  /// read time where possible; stamped here so list queries stay simple.
  TextColumn get status => text().withDefault(const Constant('active'))();

  // Null = active. Set on revoke; revocation is immediate and local.
  DateTimeColumn get revokedAt => dateTime().nullable()();

  /// Peer's X25519 public key (base64url) for re-sync sessions.
  TextColumn get peerPublicKey => text().nullable()();

  /// Last successful sync time, for the "updated 2h ago" copy.
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();

  /// SHA-256 hex of the last sent summary JSON (content never stored —
  /// the summary is visible in the mirror preview anyway).
  TextColumn get lastSummaryHash => text().nullable()();
}
