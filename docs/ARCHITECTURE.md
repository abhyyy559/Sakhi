# Architecture — Sakhi (working title)

**Confirmed stack:** Flutter 3.32+ / Dart 3.13 (`app/pubspec.yaml`), Riverpod 3.x
(codegen, `@riverpod` only), Drift over SQLite, GoRouter, SQLCipher-at-rest via
sqlite3mc build hook (`sqlite3` source: `sqlite3mc` in pubspec), `cryptography`
(X25519 + AES-256-GCM), `health: 13.3.1` (Health Connect / HealthKit, read-only),
`mobile_scanner` + `qr_flutter`, `pdf` + `share_plus`, `local_auth`.

**Entry point:** `app/lib/main.dart`. Layout: `app/lib/core/` (theme, routing,
app lock, `core/database/encrypted_database.dart`) + `app/lib/features/`
(`cycle_tracking`, `partner_mode`, `health_connect`, `settings`, `mcp_bridge`).
Schema: `docs/drift-schema.md` (6 tables incl. `mcp_actions` audit log).

## Naming / store collision (do not rename without owner approval)

- "Sakhi" collides with a Galgotias University App Store menstrual-health app
  (June 2025, Apple-featured) and several GitHub projects.
- Current identifiers are inconsistent: repo folder `saakhi`, pubspec `name: sakhi`,
  GitHub remote `abhyyy559/Sakhi`.
- **Recommendation:** trademark + store name search on a shortlist first; then rename
  pubspec `name:`, Android `applicationId` / iOS bundle ID, store listing, and repo
  name in one approved pass. This document only records the issue — no rename was
  performed in this commit.

## Stale predecessor — do not merge

`C:\Users\home\StudioProjects\sakhi-final` is the stale Expo/React Native predecessor
(NariSakhi, 2 commits, 30+ catalogued bugs). It is a different stack (Expo vs Flutter)
and is explicitly **not merged** into this repo. Archive it separately once this Flutter
line reaches feature parity.
