# Architecture — Sakhi (working title)

**Status:** public beta, Android-first, not a store release. This document describes
what the code does **today** and marks future work explicitly. It is not a product
pitch and it does not claim medical accuracy, clinical validity, or Clue/Flo parity.

> **Working title.** "Sakhi" collides with an existing App Store menstrual-health app
> and several GitHub projects. No rename, trademark search, or store listing has been
> done. See the README's naming section before changing package IDs or store metadata.

> **Not medical advice. Not a diagnostic tool.** Predictions are estimates from logged
> dates. Cycle Echo and the irregularity flags are explainable observations, not
> diagnoses or risk scores.

---

## 1. What the system is

Sakhi is a Flutter app with a **local-first, single-device architecture**:

- **No account.** Nothing to sign up for; no email, phone, or identity provider.
- **No cloud.** There is no Sakhi server, no sync backend, and no remote database.
- **No analytics, ads, telemetry, crash-reporting SDK, or ad SDK.**
- **Core tracking makes zero network calls.**
- **All logs live in an encrypted SQLite database on the device.**
- **One outbound exception, off by default:** optional **Partner mode** sends a
  five-field *derived* summary to one paired device over the local network. It never
  sends raw logs, symptoms, moods, or notes. See §8.

The app is **Android-first**. An iOS simulator build exists in CI, but HealthKit is not
wired and there is no device-signed iOS release. The stale Expo/React Native
predecessor in `C:\Users\home\StudioProjects\sakhi-final` is a different stack and is
**not merged** into this repo.

### Stack (verified in `app/pubspec.yaml` and source)

| Concern | Choice |
|---|---|
| Framework | Flutter 3.47.6 in CI; Dart `^3.13.4` |
| State | Riverpod 3.x; `@riverpod` codegen for most providers, hand-written providers for Drift-typed/stream/clock/bootstrap cases |
| Navigation | `go_router` 14.8.1 |
| Database | Drift 2.35 over SQLite |
| Encryption at rest | SQLite3MultipleCiphers, SQLCipher-v4-compatible mode, selected through the `sqlite3` build hook (`source: sqlite3mc`) |
| Key storage | `flutter_secure_storage` → Android Keystore / iOS Keychain |
| Partner crypto | `cryptography` (X25519, HKDF-SHA256, AES-256-GCM) + `crypto` (SHA-256) |
| QR | `qr_flutter` / `mobile_scanner` |
| Reminders | `flutter_local_notifications` (local scheduling only) |
| Health data | `health: 13.3.1`, read-only Health Connect on Android |
| PDF | `pdf` + `share_plus`, generated on-device |
| Lock | `local_auth` + salted PIN hash in secure storage |
| Links | `url_launcher` to the external browser; no WebView, no in-app checkout |

**Explicitly not present:** Firebase, FCM, Google Play Services, billing, ad IDs,
analytics, crash reporting, HTTP client, WebSocket client, cloud AI, LLM calls, or a
Sakhi API. The Android `INTERNET` permission exists **only** for the LAN partner
socket.

---

## 2. Layers and dependency rule

```
┌──────────────────────────────────────────────────────────────┐
│ Presentation                                                 │
│ screens · widgets · Riverpod providers · theme · motion      │
└───────────────────────────────┬──────────────────────────────┘
                                │ reads/watches
┌───────────────────────────────▼──────────────────────────────┐
│ Domain                                                       │
│ pure Dart rules: cycle math, phase, stats, Echo, flags,      │
│ hormone education, reminders, partner summary, insight rules │
└───────────────────────────────▲──────────────────────────────┘
                                │ uses
┌───────────────────────────────┴──────────────────────────────┐
│ Data                                                         │
│ repositories · DAOs · Drift tables · gateways                │
└───────────────────────────────┬──────────────────────────────┘
                                │ SQL
┌───────────────────────────────▼──────────────────────────────┐
│ Platform / OS                                                │
│ encrypted SQLite file · Keystore/Keychain · notifications ·  │
│ Health Connect · LAN socket · share sheet · browser          │
└──────────────────────────────────────────────────────────────┘
```

**The rule:** dependencies point **inward**. Presentation may depend on domain and
data; data may depend on domain; domain depends on neither Flutter nor Drift nor the
network. Platform access is behind a narrow interface (gateway, repository, or service)
so tests can substitute a fake.

**One known exception:** `features/cycle_tracking/domain/cycle_stats.dart` imports the
Drift-generated `Cycle` type from `core/database/app_database.dart`. It is the only
domain file with a database import. Treat this as documented debt: new domain code
should accept plain view types (as `cycle_phase.dart` does with `PeriodCycle`) rather
than Drift rows. Do not spread the exception.

---

## 3. Module boundaries

| Module / path | Responsibility | May depend on | Must not do |
|---|---|---|---|
| `core/database/` | Open/verify/migrate the encrypted DB; DAOs; schema assembly | Drift, `sqlite3`, secure storage, table definitions | Contain UI, network calls, or feature copy |
| `core/database/daos/` | Typed queries for one aggregate | Drift, tables | Be called directly from widgets |
| `core/routing/` | Route table, onboarding/role redirects, boot screen | Screens, role/onboarding providers | Query the database or make decisions from health data |
| `core/notifications/` | Local notification channel + scheduling | Plugin, `reminder_schedule.dart` | Send push, contact a server, or put cycle detail on a lock screen by default |
| `core/lock/` | PIN, biometrics, lock gate, lock timeout | `local_auth`, secure storage, prefs | Read or store cycle content |
| `core/theme/`, `motion/` | Visual system, phase colors, motion tokens | Flutter | Own business rules |
| `features/cycle_tracking/domain/` | Cycle arithmetic, phase, stats, Echo, flags, hormone curves, reminder times, doctor report, insight ranking | Dart, `cycle_math.dart`, pure packages (`intl`, `pdf`) | Import Flutter widgets, Drift (except `cycle_stats.dart` debt), network, or platform channels |
| `features/cycle_tracking/data/` | Tables, DAOs, repositories | Drift, domain | Contain UI or raw SQL in widgets |
| `features/cycle_tracking/presentation/` | Screens, widgets, providers | Domain, data, core, motion | Run SQL or duplicate arithmetic |
| `features/partner_mode/domain/` | Pairing crypto, summary whitelist, consent presets | `cryptography`, Dart | Touch the DB, UI, or internet |
| `features/partner_mode/data/` | Key store, frame transport, LAN sync, partner repository | `dart:io` sockets, secure storage, domain | Contact an internet host or persist raw health logs in a share |
| `features/health_connect/` | Read-only gateway, repository, cache, foreground sync | `health` plugin, Drift, domain | Request write permissions or write back to Health Connect |
| `features/settings/` | Settings, local profile model, self-reported health context | Prefs, domain, Riverpod | Upload anything or infer a condition |
| `features/mcp_bridge/` | Reserved `mcp_actions` schema/audit table | Drift | Run an MCP bridge, agent control, or checkout (none exists) |

### Why this shape

- **Testability.** Domain rules run in plain Dart tests without a device, database, or
  widget tree.
- **One arithmetic home.** `cycle_math.dart` holds the formulas and thresholds used by
  stats, flags, the calendar, and the doctor PDF, so those surfaces cannot silently
  disagree.
- **Consent is enforceable.** Partner sharing goes through a closed whitelist
  (`PartnerFields.all`), not a generic “serialize everything” path.
- **Local mode cannot accidentally depend on cloud.** There is no cloud client to
  inject, and no startup path that waits for a network.

---

## 4. Data flow

### 4.1 Read/write path

```mermaid
flowchart TB
  subgraph P["Presentation"]
    UI["Screens / widgets"]
    PR["Riverpod providers"]
  end

  subgraph D["Domain (pure Dart)"]
    MATH["cycle_math"]
    PHASE["cycle_phase"]
    STATS["cycle_stats"]
    ECHO["cycle_echo"]
    FLAGS["irregularity_flags"]
    HORM["hormone_curves"]
  end

  subgraph DA["Data"]
    REPO["Repositories"]
    DAO["DAOs"]
    DB[("Drift + SQLite3MC\nsakhi.sqlite")]
  end

  subgraph OS["Platform / OS"]
    KEY["Keystore / Keychain"]
    NOTIF["Local notifications"]
    HC["Health Connect\n(read-only)"]
    SOCK["LAN TCP socket"]
    SHARE["OS share sheet"]
  end

  UI --> PR
  PR --> REPO
  PR --> D
  REPO --> DAO
  DAO --> DB
  DB -. "encrypted with per-install key" .-> KEY
  PR --> NOTIF
  REPO --> HC
  PR --> SOCK
  PR --> SHARE
  D -. "no I/O, no clock reads" .-> D
  REPO -. "future, opt-in only" .-> CLOUD["Cloud sync\n(not implemented)"]
```

### 4.2 Logging a period

```mermaid
sequenceDiagram
  actor U as User
  participant S as Log screen
  participant P as Riverpod provider
  participant R as CycleRepository
  participant D as CycleDao
  participant DB as Encrypted Drift DB

  U->>S: enter period dates, flow, mood, symptoms
  S->>P: save(...)
  P->>R: upsert cycle / daily log
  R->>D: insert or update
  D->>DB: SQL over encrypted pages
  DB-->>D: row
  D-->>R: result
  R-->>P: result
  P-->>S: stream update
  S-->>U: confirmation
```

The screen never runs SQL. The repository is the only place that composes multiple DAO
calls (for example, saving a daily log and reconciling its symptom set). Drift streams
drive the UI after a write, so Home, Calendar, and Insights read the same rows.

### 4.3 Predictions and insights

```mermaid
sequenceDiagram
  participant DB as Encrypted DB
  participant R as Repository
  participant P as Provider
  participant M as cycle_math / cycle_phase
  participant E as cycle_echo / irregularity_flags
  participant UI as Screen

  DB-->>R: cycles + daily logs + symptoms
  R-->>P: typed rows
  P->>M: cleaned starts, intervals, spans
  M-->>P: averages, range, phase
  P->>E: logs + starts + now
  E-->>P: evidence-backed observations
  P-->>UI: render
```

Predictions and Echo are recomputed at read time. **Derived values are not stored** —
no phase column, no “partner weather” column, no cached insight text. That is deliberate:
revoking a partner scope or changing a log takes effect immediately, and stale derived
data cannot contradict the source logs.

---

## 5. Persistence and encryption

### 5.1 Database

`app/lib/core/database/app_database.dart` defines **nine tables** at **schema version 3**:

| Table | Purpose | Notes |
|---|---|---|
| `cycles` | One row per recorded period | `startDate`, nullable `endDate`, flow, notes |
| `daily_logs` | One row per calendar day | mood 1–5, energy 1–5, sleep hours, notes |
| `symptoms` | One row per (day, symptom) | 12 canonical symptom keys, severity 1–4 |
| `partner_connections` | Owner-side pairing + consent grant | one active connection at a time, expiry, status, peer key |
| `shared_scopes` | Per-field consent toggles | all default off; closed five-field set |
| `partner_audit_log` | Append-only local audit trail | stores SHA-256 of sent payloads, not the payload |
| `received_shares` | Partner-side last received summary | read-only derived JSON, expiry mirror |
| `mcp_actions` | Reserved care-action audit table | **no writers**; schema stub only |
| `health_connect_records` | Read-only Health Connect cache | dedup key, source package/app, UTC timestamps |

Four indexes are created explicitly in `onCreate` and repeated in the v1→v2 upgrade:
`daily_logs(date)`, `symptoms(daily_log_id)`, `shared_scopes(connection_id)`,
`mcp_actions(connection_id)`. Foreign keys are enabled on every connection
(`PRAGMA foreign_keys = ON`); without that, the schema's cascade/set-null actions would
be silently inert.

**Migrations are additive.** Each schema change gets an explicit `onUpgrade` step.
There is no destructive recreate of health data. The v1→v2 step also deletes legacy
partner scopes (`phase`, `symptoms`, `mood_energy`) that were never shareable under the
safety model. The v2→v3 step adds the Health Connect cache.

### 5.2 Encryption

`app/lib/core/database/encrypted_database.dart` is the only open path for the app DB.

- A **256-bit random key** is generated on first launch and stored in secure storage
  under `sakhi_db_key_v1` (Android Keystore / iOS Keychain).
- The key is converted to hex and applied with:
  ```sql
  PRAGMA cipher = 'sqlcipher';
  PRAGMA legacy = 4;
  PRAGMA hexkey = '<hex>';
  ```
  This is **SQLite3MultipleCiphers in SQLCipher-v4-compatible mode**, not the licensed
  Zetetic SQLCipher binary. Do not describe it as Zetetic SQLCipher.
- **Fail closed.** If the bundled SQLite reports no cipher (`PRAGMA cipher` is empty),
  the app refuses to use the file rather than silently writing plaintext.
- **Verify on open.** The app runs `SELECT count(*) FROM sqlite_master` with the key.
  A wrong key or damaged file raises `DatabaseKeyMismatchException`; a plaintext file
  raises `DatabaseNotEncryptedException`.
- **Crash-safe plaintext migration.** If an older plaintext database is found, the app
  copies it to `.migrating`, applies `PRAGMA hexrekey` to the copy, verifies every user
  table's row count, then atomically renames the original to `.plaintext-bak`, promotes
  the copy, and deletes the backup. A crash between renames is repaired on next launch.
- **Key loss is unrecoverable by design.** There is no key escrow, no recovery server,
  and no “reset password” path. The bootstrap error screen offers retry or a verified
  start-fresh.
- **Start fresh** deletes the main DB, migration temp/backup files, all
  `SharedPreferences`, and **all** secure-storage keys (including the PIN), then verifies
  nothing survived. A start-fresh that silently keeps the PIN is treated as a defect.
- **No OS cloud backup.** `android:allowBackup="false"` keeps the DB and preferences out
  of Google Drive auto-backup. The key would not be restorable anyway.

The database file is `sakhi.sqlite` in the app documents directory. The key value is
never logged.

---

## 6. Navigation, startup, and app lock

`core/routing/app_router.dart` uses `go_router` with these routes:

| Route | Screen | Notes |
|---|---|---|
| `/boot` | Neutral spinner | shown while onboarding/role state resolves; never flashes the wrong home |
| `/onboarding` | Onboarding | welcome → role → identity → privacy → permissions → last period |
| `/home` | Home | cycle ring, next period, fertile window, stats strip |
| `/log` | Log period/daily log | optional `?date=YYYY-MM-DD`; `ValueKey` resets form state |
| `/calendar` | Calendar | phase-aware month view |
| `/insights` | Insights | stats, Echo teaser, flags, hormone strip, history, symptoms, PDF |
| `/echo` | Cycle Echo | evidence-backed patterns from the user's own logs |
| `/hormones` | Hormone education | optional `?phase=menstrual|follicular|ovulatory|luteal` |
| `/partner` | Partner dashboard | nested setup/pair/view/scan/manual/join routes |
| `/settings` | Settings | lock, discreet notifications, Health Connect, role |
| `/settings/health-connect` | Health Connect | read-only import controls |

**Redirects are state-driven.** Onboarding completion is a persisted
`SharedPreferences` flag. The role (`tracker`, `supporter`, `explorer`) is persisted
locally. While either async value is unresolved, the router parks on `/boot` instead of
guessing. A `supporter` is fenced to `/partner` and `/settings`; every tracking route
redirects to the partner dashboard. Supporters never create cycles.

**Startup** (`app/lib/main.dart`):

1. Optional dev seed (no-op in shipped builds unless a `--dart-define` enables it).
2. Optional brand film (release builds only; debug/tests go straight to the app).
3. `appBootstrapProvider` opens the DB with `SELECT 1`, sweeps expired partner grants,
   and sweeps stale doctor-report PDFs.
4. The router is created, notification sync is watched, and the app renders inside
   `AppLockGate` and `HealthConnectForegroundSync`.

If bootstrap fails, `BootstrapError` shows a retry path and, for key mismatch, the
“erase & start fresh” path. The database is closed before its file is deleted so Android
cannot leave a ghost inode writing to the old handle.

**App lock** is a screen lock, not encryption and not MFA:

- 4-digit PIN stored as a salted SHA-256 hash in secure storage; the raw PIN is never
  stored.
- Optional biometrics via `local_auth`, falling back to the device credential.
- “Forgot PIN?” requires the device credential and then removes the app lock; it does
  not recover the PIN.
- Disabling the lock removes the lock only; logged data stays.
- Secure-storage failure fails closed (locks) rather than showing data.

---

## 7. Notifications

All reminders are **local**. There is no push server, no device token, and no network.

`features/cycle_tracking/domain/reminder_schedule.dart` is pure Dart: given cycle
predictions, `now`, and a discreet flag, it returns the reminders that should be
scheduled. `core/notifications/notification_service.dart` hands that list to
`flutter_local_notifications`; `reminder_providers.dart` keeps the schedule in sync on
launch and when predictions change.

- Kinds: period due, fertile window, daily log nudges (up to 7 evenings), partner consent
  expiry.
- Stable notification IDs replace rather than duplicate.
- **Discreet notifications are the default.** Lock-screen previews say a gentle reminder
  is waiting; cycle details are opt-in.
- Scheduling uses `AndroidScheduleMode.inexactAllowWhileIdle`. The app does **not**
  request `SCHEDULE_EXACT_ALARM`; reminders can drift under Doze.
- A stale prediction is dropped rather than buzzing late.
- Irregularity flags never leak into notifications, lock-screen previews, widgets, or
  partner auto-share.

---

## 8. Partner mode (the only outbound data path)

Partner mode is **off by default**, **LAN-only**, **one snapshot at a time**, and
**derived-only**. It is not cloud sync, not continuous sync, and not remote access.

### 8.1 What can be shared

The closed set is defined in `features/partner_mode/domain/partner_summary.dart`:

| Field | Meaning |
|---|---|
| `period_dates` | Period days of the **current** cycle only, never history |
| `fertile_window` | Estimated fertile-window start/end |
| `ovulation_day` | Estimated ovulation date |
| `pms_window` | The few days before the expected period |
| `next_period_eta` | Expected next-period date + days away |

Raw cycle logs, symptoms, mood, energy, pain, notes, sexual activity, and full history
are **never** shareable. `PartnerFields.neverShared` pins the forbidden vocabulary in
tests. The builder accepts only pre-derived `PartnerSummaryInput`; it cannot reach the
raw tables. Received JSON is filtered against the whitelist and malformed values are
dropped, so a hostile sender cannot widen the schema.

### 8.2 Pairing and transport

```mermaid
sequenceDiagram
  participant O as Owner phone
  participant P as Partner phone

  O->>O: derive the five-field summary
  O-->>P: QR payload or 6-char code (in person)
  P->>O: HELLO — ephemeral X25519 public key + session code
  O->>O: verify the live session code
  O->>P: WELCOME — owner ephemeral public key
  Note over O,P: both derive the same key<br/>and show an 8-char confirmation code
  O->>P: SUMMARY — AES-256-GCM box
  P->>O: ACK
```

- **Transport:** direct TCP socket on the local network, bound to all IPv4 interfaces on
  an ephemeral port. Frame format is `1-byte type + 4-byte big-endian length + payload`.
- **Crypto:** ephemeral X25519 ECDH → HKDF-SHA256 (32-byte key, info
  `sakhi-pairing-v1|` + lexicographically ordered public keys) → AES-256-GCM with a fresh
  96-bit nonce per message. Low-order peer keys and all-zero shared secrets are rejected.
- **Authentication:** the 6-char session code comes from the QR/manual bootstrap. The
  8-char confirmation code is computed independently on both phones from the two public
  keys and is **never transmitted**; the humans compare it. A man-in-the-middle produces
  mismatched codes.
- **Private keys** live in secure storage, never in the database or preferences.
  Revocation deletes the connection key and the pairing key.
- **One active connection** per device, enforced in `PartnerRepository`, not just the UI.
- **Expiry** is explicit; `sweepExpired` runs at launch. There is no auto-renewal. The
  owner gets a discreet renewal prompt.
- **Audit** is append-only and local. For sent summaries the log stores a SHA-256 hash,
  not the payload. The row is written before the bytes leave the device.
- **Revocation is local.** It stops future sharing on the owner's device and deletes the
  key. It **cannot recall** a summary the partner already saw. Re-sharing is manual.

**Beta limitation:** LAN-only is enforced by authentication, not by a strict subnet
filter. The socket binds all IPv4 interfaces. Treat this as a limitation to fix before
claiming “same-Wi-Fi only” as a network guarantee.

---

## 9. Health Connect (read-only)

`features/health_connect/data/health_connect_gateway.dart` is a thin, total interface
over the `health` plugin. Every method catches platform failures and returns a benign
value; a hostile OS state cannot crash or block the app.

- **Android only.** `isAvailable()` returns false on non-Android platforms.
- **Four read types only:** steps, sleep, hydration, exercise.
- **No write permissions and no write API calls.** Manual logs remain the source of
  truth; imports are display-only context.
- Permission state is per type (`granted`, `denied`, `unavailable`, `unknown`). Queries
  are skipped for ungranted types because Android throws on them.
- Android requires `ACTIVITY_RECOGNITION` for fitness data; the gateway requests it for
  steps.
- Imported records are normalized to UTC, carry their source package/app name, and are
  deduplicated on `(data_type, source_package, start_time, end_time)`.
- `HealthConnectForegroundSync` reconciles imports on launch and foreground resume,
  best-effort and silent.

HealthKit on iOS is **not wired**. Do not claim iOS health integration.

---

## 10. Privacy boundaries

| Path | What leaves the app | Control | Server involved? |
|---|---|---|---|
| Partner mode | Five derived fields (or fewer, per consent) | Off by default; per-field toggles; expiry; revoke | **No** — direct LAN socket |
| Doctor PDF | The PDF file, only when the user shares it | User-initiated OS share sheet | **No** |
| Supplies links | A static retailer URL | User taps; opens external browser/app | **No Sakhi server**; the retailer sees a normal web request |
| Health Connect | Nothing leaves the app; data is read **from** the OS | Per-type OS permission; read-only | **No** |
| Local notifications | Nothing leaves the device | Local scheduling only | **No** |
| App lock | Nothing leaves the device | PIN/biometrics local | **No** |
| Future cloud mode | Would be ciphertext + minimal metadata | Opt-in, E2EE, explicit fields | **Yes, if ever built** (not implemented) |

There is no analytics endpoint, no crash reporter, no ad SDK, and no Sakhi API to send
to. The precise privacy statement is: *nothing is sent to us; nothing is stored for us;
only optional partner sharing sends a derived summary to a device you paired.* Do not
shorten that to “nothing ever leaves your phone.”

---

## 11. Future optional cloud seam (not implemented)

Sakhi has **no cloud code today**. If an optional cloud mode is ever built, it must be a
seam that leaves local mode complete and default. The design constraints:

1. **Local mode is the product.** No account, no network, no server. Every existing
   feature must work with the cloud module absent or disabled.
2. **Opt-in, per install, explicit.** No silent upload, no “sync by default,” no
   background network on first launch. The consent screen lists exactly what would be
   uploaded and what the server would see.
3. **Client-side E2EE.** The server stores ciphertext and minimal metadata; it never
   receives plaintext health logs, symptoms, notes, or keys. Keys are generated and held
   on the client.
4. **No server-side reading.** If the server cannot read the data, it cannot run
   server-side AI, content moderation, search, or “readable community” features on it.
   That is a feature constraint, not an implementation detail.
5. **Export and delete always work.** The user can export a local encrypted archive and
   delete remote ciphertext without needing support.
6. **No account required for local use.** If cloud auth uses Google Sign-In, that account
   is only for the optional cloud service; it must not become the app's identity.

### 11.1 Proposed seam

```mermaid
flowchart LR
  A["Local mode\n(default, complete)"] --> B["Repositories"]
  B --> C[("Encrypted local DB")]
  B -. "only if the user enables cloud" .-> D["SyncGateway\n(interface)"]
  D --> E["Client-side E2EE"]
  E --> F[("Server: ciphertext +\nminimal metadata")]
  F -. "never plaintext" .-> G["No server-side reading,\nAI, or community"]
```

- Add a `SyncGateway` interface in a future `core/sync/` module with `push`, `pull`,
  `delete`, and `status`.
- Ship a `LocalOnlySyncGateway` as the default. It is a no-op/throws “not enabled”;
  nothing in the current app calls it.
- A cloud implementation is a separate adapter, behind a feature flag and an explicit
  consent screen.
- The sync payload is an encrypted record or snapshot. The server sees an opaque user
  ID, device ID, blob version, size, and timestamps — not cycle content.
- Conflict handling is explicit (last-write-wins with tombstones, or record-level
  versioning). Do not pretend multi-device merge is free.
- Key recovery is a product decision with a hard tradeoff: a server-held recovery key
  means the server can read data; a user-held recovery kit means losing it loses the
  cloud copy. There is no third option that preserves both E2EE and server-side recovery.

**What this seam must not do:** add a network call to the local read/write path, make
startup depend on connectivity, add an analytics/telemetry hook, or turn partner mode
into a relay. Partner mode remains LAN-only.

---

## 12. Scalability and maintainability rules

These are review rules, not aspirations. A change that breaks one needs an explicit
decision recorded in the PR.

1. **Keep domain pure.** No Flutter, Drift, network, platform channels, or ambient clock
   reads in domain code. Pass `now` in. The `cycle_stats.dart` Drift import is the only
   allowed exception and should be removed over time.
2. **One arithmetic home.** Cycle intervals, period lengths, averages, ranges, and FIGO
   thresholds live in `cycle_math.dart`. Do not re-implement them in a screen, PDF, or
   flag engine.
3. **Repositories gate DAOs; DAOs gate tables.** No SQL in widgets. No direct table
   access from presentation.
4. **Derived data is recomputed, not stored.** No phase column, no cached insight copy,
   no partner “weather” column. This keeps revocation and edits honest.
5. **Schema changes are additive and explicit.** Bump `schemaVersion`, add an
   `onUpgrade` step, add a migration test, and never destructively recreate health data.
6. **Closed whitelists stay closed.** Partner fields and shareable scopes are enumerated
   sets with tests. Adding one requires consent copy, a privacy review, and a migration.
7. **Generated code is committed.** `*.g.dart` files for Riverpod and Drift are in the
   repo. Run `build_runner` after changing annotations or tables; never hand-edit
   generated files.
8. **Feature-first layout.** New work goes under `lib/features/<feature>/{domain,data,presentation}`.
   Shared infrastructure goes in `core/`.
9. **No new network, permissions, analytics, ads, or crash reporting without explicit
   maintainer approval** and a docs update. The default answer is no.
10. **Tests scale with risk.** Domain rules get unit tests; repositories get in-memory DB
    tests; UI changes get widget/golden tests; partner crypto and summary whitelists get
    dedicated tests.
11. **Honest copy is part of the architecture.** A feature that cannot be described
    without a medical or privacy overclaim is not ready. See `docs/CLAIM_AUDIT.md`.
12. **Keep the local path fast.** No cloud client, no remote config, no startup network
    wait. Cold start should remain a local DB open plus local reads.

---

## 13. Known gaps and stale material

These are real and should not be papered over:

- **`docs/drift-schema.md` is stale.** It describes “stock SQLite, not SQLCipher” and
  schema v2. The code is encrypted, schema v3. Use `app_database.dart` and
  `encrypted_database.dart` as the source of truth; fix the old doc in a separate pass.
- **`mcp_bridge` is a stub.** `mcp_actions` has no writers and there is no runtime MCP
  bridge, agent control, or checkout.
- **iOS HealthKit is not wired.** The iOS CI job builds a simulator app only; there is no
  signed device build.
- **Insight ranking is work in progress.** `insight_engine.dart` and
  `health_context.dart` exist in the working tree but are **not wired into the UI** and
  are not part of the shipped beta. Do not describe the ranked feed or pregnancy context
  as shipped until they are committed, wired, tested, and reviewed.
- **The local profile model is not surfaced.** `user_profile.dart` defines a local
  display name/emoji/color, but Settings still renders the fixed “Sakhi” header. Treat
  profile editing as planned, not shipped.
- **No full backup/export.** The only export is the on-device doctor PDF. There is no
  encrypted archive, import, or restore flow.
- **Partner LAN scope is authentication-based, not subnet-enforced.** See §8.
- **Golden tests are rasterization-specific.** They are regenerated with Flutter 3.47.6;
  a different font/color stack can produce pixel diffs.
- **The name is unresolved.** Do not rename package IDs, the repo, or store metadata
  without owner approval and a trademark/store search.

---

## 14. Where to look

| Concern | File |
|---|---|
| App bootstrap, lock gate, error/start-fresh UI | `app/lib/main.dart` |
| Encrypted open/migration/key verification | `app/lib/core/database/encrypted_database.dart` |
| Schema, migrations, DAOs | `app/lib/core/database/app_database.dart` |
| Routes and role/onboarding redirects | `app/lib/core/routing/app_router.dart` |
| Cycle arithmetic | `app/lib/features/cycle_tracking/domain/cycle_math.dart` |
| Phase model and predictions | `app/lib/features/cycle_tracking/domain/cycle_phase.dart` |
| Stats and history | `app/lib/features/cycle_tracking/domain/cycle_stats.dart` |
| Cycle Echo | `app/lib/features/cycle_tracking/domain/cycle_echo.dart` |
| Irregularity flags | `app/lib/features/cycle_tracking/domain/irregularity_flags.dart` |
| Hormone education | `app/lib/features/cycle_tracking/domain/hormone_curves.dart` |
| Partner crypto | `app/lib/features/partner_mode/domain/pairing_crypto.dart` |
| Partner summary whitelist | `app/lib/features/partner_mode/domain/partner_summary.dart` |
| Partner LAN protocol | `app/lib/features/partner_mode/data/partner_sync.dart` |
| Health Connect gateway | `app/lib/features/health_connect/data/health_connect_gateway.dart` |
| Local reminders | `app/lib/core/notifications/notification_service.dart` |
| Doctor PDF | `app/lib/features/cycle_tracking/domain/doctor_report.dart` |
| Privacy claims | `docs/PRIVACY_ARCHITECTURE.md` |
| Claim rules | `docs/CLAIM_AUDIT.md` |
| Insight design | `docs/INSIGHTS_AND_ALGORITHM.md` |

---

*Not medical advice. Not a diagnostic tool. Public beta, not a store release. No
guarantee of prediction accuracy. The only outbound data path is optional partner
sharing over the local network.*
