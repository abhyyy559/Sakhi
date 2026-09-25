# Drift Database Schema — Sakhi (working title)

Six core tables. All health data lives in a SQLCipher-encrypted SQLite database;
the encryption key is generated once per install and stored in
`flutter_secure_storage` (iOS Keychain / Android Keystore).

## Relationship map

```
cycles 1───* daily_logs 1───* symptoms
  │              (cycle_id nullable: logs may exist before a cycle is recorded)
  │              (symptoms cascade-delete with their daily log)
  │
partner_connections 1───* shared_scopes   (cascade delete)
  │                    (one row per field per connection; unique(connection_id, field_name))
  │
  └───* mcp_actions   (append-only audit log of care actions; connection_id nullable
                       so future user-initiated actions are representable)
```

## Table definitions

```dart
// lib/features/cycle_tracking/data/tables/cycles.dart
import 'package:drift/drift.dart';

class Cycles extends Table {
  IntColumn get id => integer().autoIncrement()();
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
import 'package:drift/drift.dart';
import 'cycles.dart';

class DailyLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  // One log per calendar day. Store as date-only (midnight UTC normalized).
  DateTimeColumn get date => dateTime().unique()();
  IntColumn get cycleId =>
      integer().nullable().references(Cycles, #id, onDelete: KeyAction.setNull)();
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
import 'package:drift/drift.dart';
import 'daily_logs.dart';

/// One row per (day, symptom). Severity is color-coded in the chip grid.
class Symptoms extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get dailyLogId => integer().references(
        DailyLogs,
        #id,
        onDelete: KeyAction.cascade,
      )();
  // Canonical keys: cramps, headache, bloating, cravings, acne, backache,
  // nausea, breast_tenderness, fatigue, insomnia, discharge_change, spotting.
  // Free-form additions allowed; the UI groups unknown keys under "other".
  TextColumn get symptomType => text()();
  // 1 = mild … 4 = severe.
  IntColumn get severity => integer().withDefault(const Constant(1))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {dailyLogId, symptomType},
      ];
}
```

```dart
// lib/features/partner_mode/data/tables/partner_connections.dart
import 'package:drift/drift.dart';

class PartnerConnections extends Table {
  IntColumn get id => integer().autoIncrement()();
  // Stable per-device identifier (NOT advertising ID — generate our own UUID
  // on first launch and store in secure storage).
  TextColumn get partnerDeviceId => text()();
  // The 6-digit pairing code. It is a rendezvous token, NOT the transport —
  // see CLAUDE.md "Partner pairing" for the transport decision.
  TextColumn get connectionCode => text().withLength(min: 6, max: 6)();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  // Null = active. Set on revoke; revocation is immediate and local.
  DateTimeColumn get revokedAt => dateTime().nullable()();
}
```

```dart
// lib/features/partner_mode/data/tables/shared_scopes.dart
import 'package:drift/drift.dart';
import 'partner_connections.dart';

/// Consent scopes: exactly which fields the partner may see.
/// ALL ROWS DEFAULT TO isEnabled = false. The user opts in per field.
class SharedScopes extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get connectionId => integer().references(
        PartnerConnections,
        #id,
        onDelete: KeyAction.cascade,
      )();
  // Canonical field names: phase, symptoms, fertile_window, mood_energy,
  // next_period_eta. Unknown names are ignored by the partner dashboard.
  TextColumn get fieldName => text()();
  BoolColumn get isEnabled =>
      boolean().withDefault(const Constant(false))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {connectionId, fieldName},
      ];
}

/// Seed rows for a new connection (all disabled — user opts in):
/// ['phase', 'symptoms', 'fertile_window', 'mood_energy', 'next_period_eta']
```

```dart
// lib/features/mcp_bridge/data/tables/mcp_actions.dart
import 'package:drift/drift.dart';
import 'partner_connections.dart';

/// Append-only audit log of care actions. In MVP the "MCP bridge" is a stub:
/// rows record intent + deep-link handoff, NOT a live MCP tool call.
class McpActions extends Table {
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
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
```

## Indexes

```dart
// In the database class:
@override
List<String> get customIndexes => [
  'CREATE INDEX IF NOT EXISTS idx_daily_logs_date ON daily_logs (date);',
  'CREATE INDEX IF NOT EXISTS idx_symptoms_log ON symptoms (daily_log_id);',
  'CREATE INDEX IF NOT EXISTS idx_scopes_conn ON shared_scopes (connection_id);',
  'CREATE INDEX IF NOT EXISTS idx_actions_conn ON mcp_actions (connection_id);',
];
```

## SQLCipher initialization

```dart
// lib/core/database/encrypted_database.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

const _keyStorageKey = 'sakhi_db_key_v1';

Future<DatabaseConnection> openEncryptedDatabase() async {
  const storage = FlutterSecureStorage();
  var encoded = await storage.read(key: _keyStorageKey);
  if (encoded == null) {
    final bytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
    encoded = base64Encode(bytes);
    await storage.write(key: _keyStorageKey, value: encoded);
  }
  final rawHex =
      base64Decode(encoded).map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  final dir = await getApplicationDocumentsDirectory();
  final file = File(p.join(dir.path, 'sakhi.sqlite'));

  return DatabaseConnection(
    NativeDatabase.createInBackground(
      file,
      setup: (db) {
        // Requires a SQLCipher-enabled sqlite3 (sqlcipher_flutter_libs).
        db.execute("PRAGMA key = \"x'$rawHex'\";");
        // Fails fast if the key is wrong — do not swallow this.
        db.execute('SELECT count(*) FROM sqlite_master;');
      },
    ),
  );
}
```

Notes for the builder:
- `sqlcipher_flutter_libs` must replace the stock sqlite3 on **both** platforms.
  On iOS this means the SQLCipher pod — verify with a release-mode smoke test,
  debug builds can silently fall back.
- If the key is ever lost (keychain cleared), the database is unrecoverable by
  design. Surface a "start fresh" flow, never a key-recovery flow.
- Schema versioning: `schemaVersion = 1`; use Drift migrations
  (`migration = MigrationStrategy(onUpgrade: ...)`) for every later change.

## Derived data — never stored

- **Cycle phase** is computed from `cycles.startDate` + day offset
  (menstrual ≤5, follicular ≤13, ovulatory ≤16, else luteal) — see the
  `currentPhase` provider pattern. Never persist phase; recompute.
- **Partner "weather" copy** ("today is sensitive…") is generated at render time
  from phase + enabled scopes — never stored, so revoking a scope instantly
  removes it from the dashboard.

## What the builder must NOT do here

- No network code in the database layer. Zero.
- No analytics events on symptom logging.
- No new tables without updating this spec and `CLAUDE.md`.
