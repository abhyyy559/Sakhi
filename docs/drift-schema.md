# Drift Database Schema — Sakhi (working title)

Eight tables, schema version **2**. All health data lives in a local SQLite
database; there is no account, no cloud sync, and no analytics.

## Encryption status (read this first)

The runtime database is **stock SQLite, not SQLCipher**. A per-install key is
generated and kept in `flutter_secure_storage` (iOS Keychain / Android
Keystore), and the open path is isolated in `encrypted_database.dart` so
SQLCipher can replace the driver later — but today the file is protected
only by the OS app sandbox plus the optional app PIN/biometric lock.

**Never claim the database is encrypted.** SQLCipher is mandatory before any
store submission.

## Conventions

- Dates are **local date-normalized** (`dateOnly`: midnight local, time
  stripped) — not UTC. Every `daily_logs.date` write and every date-equality
  query goes through `normalizeDate`.
- `PRAGMA foreign_keys = ON` is set on every open via the
  `NativeDatabase.createInBackground(..., setup:)` callback in
  `encrypted_database.dart`. Cascades and `SET NULL` actions below are
  enforced, not decorative.
- Derived data (cycle phase, partner "weather" copy) is **never stored** —
  it is recomputed at read/render time so consent revocation takes effect
  instantly.
- Explicit indexes (created on fresh install AND in the v1→v2 migration):
  - `idx_daily_logs_date` on `daily_logs (date)`
  - `idx_symptoms_log` on `symptoms (daily_log_id)`
  - `idx_scopes_conn` on `shared_scopes (connection_id)`
  - `idx_actions_conn` on `mcp_actions (connection_id)`

## Relationship map

```
cycles 1───* daily_logs 1───* symptoms
  │              (daily_logs.date unique: one log per day)
  │              (symptoms cascade-delete with their daily log;
  │               unique(daily_log_id, symptom_type))
  │              (daily_logs.cycle_id: RESERVED, currently never written —
  │               see note below)
  │
partner_connections 1───* shared_scopes   (cascade delete)
  │                    (one row per field per connection;
  │                     unique(connection_id, field_name))
  │
  └───* partner_audit_log  (append-only; connection nullable with
                            SET NULL so history survives disconnect)
  └───* mcp_actions        (RESERVED — no writers yet; see note below)

received_shares (partner side: the last summary received from the owner;
                 read-only, replaced — never merged — on each sync)
```

## Table definitions

```dart
// lib/features/cycle_tracking/data/tables/cycles.dart
class Cycles extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Local date-normalized. Repository rejects future starts and duplicates.
  DateTimeColumn get startDate => dateTime()();
  // Null = cycle still ongoing (no end logged yet).
  DateTimeColumn get endDate => dateTime().nullable()();
  // 0 = spotting, 1 = light, 2 = medium, 3 = heavy. Null = not logged.
  IntColumn get flowIntensity => integer().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();
}
```

```dart
// lib/features/cycle_tracking/data/tables/daily_logs.dart
class DailyLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  // One log per calendar day (unique). Local date-normalized.
  DateTimeColumn get date => dateTime().unique()();
  // RESERVED (v1 review): never written today. Which cycle a log belongs
  // to is derived at read time from dates. Wire or drop before v1.
  IntColumn get cycleId => integer().nullable().references(
    Cycles, #id, onDelete: KeyAction.setNull)();
  // 1–5 scales. Null = not logged.
  IntColumn get mood => integer().nullable()();    // 1 awful … 5 great
  IntColumn get energy => integer().nullable()();  // 1 drained … 5 wired
  RealColumn get sleepHours => real().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();
}
```

```dart
// lib/features/cycle_tracking/data/tables/symptoms.dart
class Symptoms extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get dailyLogId => integer().references(
    DailyLogs, #id, onDelete: KeyAction.cascade)();
  TextColumn get symptomType => text()();
  // 1 = mild … 4 = severe. Defaults to 1.
  IntColumn get severity => integer().withDefault(const Constant(1))();
  // One row per symptom per day; upserts target this pair.
  @override
  List<Set<Column>> get uniqueKeys => [
    {dailyLogId, symptomType},
  ];
}
```

```dart
// lib/features/partner_mode/data/tables/partner_connections.dart
class PartnerConnections extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get displayName => text().withDefault(const Constant(''))();
  // Stable per-device UUID (NOT advertising ID), stored in secure storage.
  TextColumn get partnerDeviceId => text()();
  // 6-char manual fallback code for the CURRENT pairing session.
  TextColumn get connectionCode => text().withLength(min: 6, max: 6)();
  // 'period_timing' | 'cycle_phases' | 'custom'. Default is the narrowest
  // preset; per-field toggles live in shared_scopes. No scope is shared
  // until the user opts in.
  TextColumn get scopePreset =>
      text().withDefault(const Constant('period_timing'))();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  // Consent expiry. Null = until revoked. No auto-renewal, ever.
  DateTimeColumn get expiresAt => dateTime().nullable()();
  // 'active' | 'revoked' | 'expired'.
  TextColumn get status => text().withDefault(const Constant('active'))();
  // Null = active. Set on revoke; the row is kept for the audit trail.
  DateTimeColumn get revokedAt => dateTime().nullable()();
  // Peer's X25519 public key (base64url) for re-sync sessions.
  TextColumn get peerPublicKey => text().nullable()();
  // Last successful sync, for the "updated 2h ago" copy.
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  // SHA-256 hex of the last sent summary JSON (content never stored).
  TextColumn get lastSummaryHash => text().nullable()();
}
```

```dart
// lib/features/partner_mode/data/tables/shared_scopes.dart
class SharedScopes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get connectionId => integer().references(
    PartnerConnections, #id, onDelete: KeyAction.cascade)();
  // Closed whitelist: period_dates, fertile_window, ovulation_day,
  // pms_window, next_period_eta. Raw logs, symptoms, mood/energy, notes
  // have no field name here, so no consent row can ever enable them.
  TextColumn get fieldName => text()();
  // ALL rows default OFF — the user opts in per field or via a preset.
  BoolColumn get isEnabled =>
      bool().withDefault(const Constant(false))();
  @override
  List<Set<Column>> get uniqueKeys => [
    {connectionId, fieldName},
  ];
}
```

```dart
// lib/features/partner_mode/data/tables/partner_audit_log.dart
class PartnerAuditLog extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Nullable + SET NULL: the audit trail survives connection deletion.
  IntColumn get connectionId => integer().nullable().references(
    PartnerConnections, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  // grant | scope_change | renewal | revoked | expired | summary_sending |
  // summary_sent | pairing_started | pairing_failed
  TextColumn get eventType => text()();
  // Plain-language detail, e.g. "Scope changed: fertile_window turned on".
  TextColumn get detail => text()();
  // SHA-256 hex of a sent summary payload (summary_sent only).
  TextColumn get summaryHash => text().nullable()();
}
```
Append-only: rows are never updated or deleted by app code.

```dart
// lib/features/partner_mode/data/tables/received_shares.dart
class ReceivedShares extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ownerDisplayName => text()();
  TextColumn get ownerPublicKey => text()();
  // The decrypted derived summary (PartnerSummary JSON, v: 1).
  // Derived fields only; unknown keys are stripped on receipt.
  TextColumn get summaryJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get receivedAt =>
      dateTime().withDefault(currentDateAndTime)();
  // Mirror of the grant expiry. Past this, the UI shows the share as ended.
  DateTimeColumn get grantExpiresAt => dateTime().nullable()();
  // Set when the owner revokes or the share otherwise ends. Null = live.
  DateTimeColumn get endedAt => dateTime().nullable()();
}
```

```dart
// lib/features/mcp_bridge/data/tables/mcp_actions.dart
// RESERVED (v1 review): no writers yet — the partner care-action UI is not
// built. Kept as reserved schema for that feature; wire or drop before v1.
class McpActions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get connectionId => integer().nullable().references(
    PartnerConnections, #id, onDelete: KeyAction.setNull)();
  // Canonical tool ids: order_comfort_food, send_wellness_kit,
  // plan_date_night, send_encouragement.
  TextColumn get toolId => text()();
  TextColumn get parametersJson => text().withDefault(const Constant('{}'))();
  // pending → confirmed → completed | failed | cancelled. Append-only:
  // retries are new rows, never updates.
  TextColumn get status => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
```

## Migrations

- **v1 → v2**: partner-mode consent model — new tables
  (`partner_audit_log`, `received_shares`) and new columns on
  `partner_connections`, plus the four explicit indexes above (v1 installs
  never got them from `onCreate`). The migration also deletes any
  `shared_scopes` rows outside the five-field whitelist (v1 seeded
  `phase`, `symptoms`, `mood_energy` — never shareable under the safety
  model — so no legacy row can ever enable raw health data sharing).
- Every future schema change gets an explicit `onUpgrade` step — never a
  destructive recreate of health data.

## Data-access rules

- Daily-log and symptom writes go through upserts with explicit conflict
  targets (`daily_logs.date`, `(symptoms.daily_log_id, symptoms.symptom_type)`)
  — concurrent saves converge instead of crashing.
- Partner share replacement (`replaceActiveShare`) and all multi-step
  partner mutations (create, preset/scope changes, expiry sweep, renewal,
  revocation, sync bookkeeping) run inside transactions with audit writes in
  the same transaction.
- `deleteAppDatabase()` is only ever called after the open database is
  closed and invalidated, and the start-fresh path also clears the
  `age_range` preference (it drives the adolescent guard for
  irregular-cycle flags).
