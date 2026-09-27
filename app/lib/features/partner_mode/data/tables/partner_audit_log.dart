import 'package:drift/drift.dart';

import 'partner_connections.dart';

/// Append-only audit log for partner sharing. Local only, never synced.
///
/// Rows are NEVER updated or deleted by app code — grants, scope changes,
/// renewals, revocations, expiries, and sent summaries each append a row.
/// For sent summaries we store the SHA-256 of the payload, not the payload:
/// the content is always visible in the owner's mirror preview anyway.
///
/// [connectionId] is nullable with SET NULL on delete so the log survives
/// even if a connection row is removed.
class PartnerAuditLog extends Table {
  @override
  String get tableName => 'partner_audit_log';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get connectionId => integer().nullable().references(
    PartnerConnections,
    #id,
    onDelete: KeyAction.setNull,
  )();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// 'grant' | 'scope_change' | 'renewal' | 'revoked' | 'expired' |
  /// 'summary_sent' | 'pairing_started' | 'pairing_failed'
  TextColumn get eventType => text()();

  /// Plain-language, human-readable detail, e.g.
  /// "Scope changed: fertile_window turned on".
  TextColumn get detail => text()();

  /// SHA-256 hex of a sent summary payload (eventType 'summary_sent' only).
  TextColumn get summaryHash => text().nullable()();
}

/// Canonical audit event types.
abstract final class PartnerAuditEvents {
  static const grant = 'grant';
  static const scopeChange = 'scope_change';
  static const renewal = 'renewal';
  static const revoked = 'revoked';
  static const expired = 'expired';
  static const summarySent = 'summary_sent';

  /// Written BEFORE the summary bytes leave the device. If the app crashes
  /// mid-send, the trail still shows an attempt — a missing row must never
  /// be the only evidence a partner received data.
  static const summarySending = 'summary_sending';
  static const pairingStarted = 'pairing_started';
  static const pairingFailed = 'pairing_failed';
}
