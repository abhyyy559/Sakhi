import 'package:drift/drift.dart';

/// The partner side of a share: the last summary received from the owner,
/// stored on THIS device. Read-only by design — the app never edits the
/// payload, it only replaces it on the next successful sync.
///
/// One active share at a time (not bidirectional): this device is either
/// sharing outward (partner_connections) or viewing inward (received_shares),
/// never both.
class ReceivedShares extends Table {
  @override
  String get tableName => 'received_shares';

  IntColumn get id => integer().autoIncrement()();

  /// Owner-chosen display name, shown in the consent banner:
  /// "Shared by [name]. They can stop sharing anytime."
  TextColumn get ownerDisplayName => text()();

  /// Owner's X25519 public key (base64url) for re-sync sessions.
  TextColumn get ownerPublicKey => text()();

  /// The decrypted derived summary (PartnerSummary JSON). Derived fields
  /// only — the owner cannot send anything outside the whitelist, and
  /// fromJson strips unknown keys on receipt anyway.
  TextColumn get summaryJson => text().withDefault(const Constant('{}'))();

  DateTimeColumn get receivedAt => dateTime().withDefault(currentDateAndTime)();

  /// Mirror of the grant expiry. Past this, the banner reads
  /// "This share has ended" — the data stays visible (it was already
  /// shown) but no further updates arrive.
  DateTimeColumn get grantExpiresAt => dateTime().nullable()();

  /// Set when the owner revokes or the share otherwise ends. Null = live.
  DateTimeColumn get endedAt => dateTime().nullable()();
}
