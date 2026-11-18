# Architecture Review — Sakhi (working title)

Senior-architecture audit, read-only. This document records observations only; no application code, file, or identifier was changed. Vocabulary follows `codebase-design` (module / interface / implementation / seam / adapter / depth). For the confirmed stack see `docs/ARCHITECTURE.md`; feature intent and the naming issue are in `README.md`.

## Module map

| Module (location under `app/lib/`) | Interface / seam | Implementation role |
|---|---|---|
| `main.dart` | `appBootstrapProvider`; `SakhiApp` | Bootstrap gate verifies the DB opens, runs partner-expiry + stale-PDF sweeps, then mounts `MaterialApp.router` with `AppLockGate` and `HealthConnectForegroundSync` wrappers. |
| `core/database/app_database.dart` | `AppDatabase` (Drift, 9 tables, `schemaVersion 3`) | Single persistence seam for all features; DAOs are the only table accessors; all migrations live in one `onUpgrade`. |
| `core/database/database_provider.dart` | `appDatabaseProvider` (Riverpod, keepAlive) | Builds `AppDatabase` over `DatabaseConnection.delayed(openEncryptedDatabase())`; closes on dispose. |
| `core/database/encrypted_database.dart` | `openEncryptedDatabase`, `ensureDatabaseKey`, `verifyDatabaseKey`, `migratePlaintextToEncrypted`, fail-closed exceptions | Per-install SQLCipher key in secure storage, crash-safe plaintext→encrypted migration, key-mismatch / no-cipher guards. |
| `core/database/daos/` | `CycleDao`, `DailyLogDao`, `HealthConnectDao`, `PartnerDao` | Typed query surface over tables; repositories depend on these. |
| `core/routing/app_router.dart` | `appRouterProvider`, redirects | GoRouter tree + deep links (`/hormones?phase=`, `/partner/...`); redirects keyed off async onboarding + user-role state. |
| `core/lock/` | `AppLockGate`, `app_lock.dart`, `secure_window.dart`, PIN pad | Biometric/PIN gate inside `MaterialApp.builder`. |
| `core/notifications/` | `notificationService`, `notificationSyncProvider` | Local-only reminders; resyncs schedule when predictions change. |
| `core/theme/`, `core/utils/` | `buildAppTheme`, `phase_colors`, `date_utils`, `stale_temp_files` | Phase-aware theming and shared date/file helpers. |
| `features/cycle_tracking/data/` | repositories + `watch*` streams | `CycleRepository`/`DailyLogRepository` wrap DAOs; drift-type streams are manual providers (generator 4.x limit). |
| `features/cycle_tracking/domain/` | `CycleStats.from`, `irregularity_flags`, `hormone_curves`, `doctor_report`, `reminder_schedule`, `user_role` | Pure derived logic (FIGO-aligned flags, phase curves, PDF data). |
| `features/cycle_tracking/presentation/` | providers, screens, widgets | Home, calendar, log, insights, hormone education, nav, supplies links. |
| `features/health_connect/` | `HealthConnectGateway` (abstract) + `HealthPluginGateway` adapter | Read-only OS health import; total interface, plugin types stay behind the seam. |
| `features/partner_mode/domain/` | `PairingCrypto`, `PartnerSummary` | X25519 ECDH + AES-256-GCM, confirmation code, derived 5-field summary. |
| `features/partner_mode/data/` | `PartnerSync` (static), `OwnerPairingSession`/guest session, `PartnerKeyStore`, repository + tables | Length-prefixed LAN socket protocol, consent scopes, audit + revocation. |
| `features/partner_mode/presentation/` | providers, pairing/scan/view screens | Consent UX, QR/manual join, mirror preview, quick-exit. |
| `features/settings/`, `features/mcp_bridge/` | settings screen; `mcp_bridge` stub + `mcp_actions` table | Settings; the bridge is interface/schema only, no runtime use. |
| `app/test/` | unit + widget + golden tests (~30 files, 17 PNGs) | Covers crypto, flags, stats, DB encryption, DAO, partner sync, onboarding, lock, UI goldens. |

## Three structural risks

1. **One god-object persistence seam with a single migration path.** `AppDatabase` owns nine tables spanning five features and one `onUpgrade` (`from < 2` partner columns + scope purge; `from < 3` health table). A defect in any step has app-wide blast radius on health data, and features cannot evolve independently. The interface is wide (all tables on one object), so locality is poor: a partner-mode migration bug can corrupt cycle history. Risk is elevated because the code deliberately avoids destructive recreates — correct incremental SQL is now the only safety net.

2. **Derived health logic is duplicated across surfaces, enforced only by comments.** `cycle_stats.dart` explicitly warns that Home applies "the same filter" and that the regularity label must agree with the FIGO `variation > 9` threshold used by `irregularity_flags` and `doctor_report`. Interval/period-length math is recomputed in `CycleStats.from`, `home_providers`, `irregularity_flags` and `doctor_report`. There is no single module enforcing this, so a change in one surface can silently diverge in another — a correctness and health-claim consistency risk for a privacy/medical-adjacent app.

3. **Partner protocol has no injectable seam and global static state.** `partner_sync.dart` is `abstract final` static methods plus a global `Expando<_SocketReader>` keyed by `Socket`; socket I/O, framing, and session orchestration are fused. Unlike `HealthConnectGateway`, there is no interface a test can implement, so timeout/replay/partial-frame behaviour needs real sockets, and readers can leak if a close path is missed. The cryptographic core (`PairingCrypto`) is clean and testable, but the transport around it is shallow and hard to verify deterministically.

## Three safe improvements

1. **Introduce one pure cycle-math module.** Extract interval and period-length computation (with the `>0 && <=14` sanity filter and the FIGO thresholds) into a single pure function module, and make `CycleStats`, `irregularity_flags`, `doctor_report` and `home_providers` delegate to it. Keep outputs byte-identical; add tests that assert all four surfaces agree on the same input. Behavior-preserving, raises locality, no interface change for callers.

2. **Add a transport seam to partner sync.** Define a small abstract frame-transport interface with a production socket adapter; keep the existing `PartnerSync` static API as a façade. Tests then drive an in-memory fake to cover timeouts, oversized frames and graceful-close semantics without real sockets, and the `Expando` lifecycle becomes explicit. Additive — no change to the wire protocol or crypto.

3. **Break the migration into per-version step functions.** Move each `onUpgrade` branch into a named, individually testable step module (e.g. `_v1ToV2`, `_v2ToV3`) called in order by `AppDatabase`. Public interface unchanged; each step can be tested against an in-memory Drift DB. Reduces the chance that a future feature migration compromises unrelated tables, without altering schema or data.

## Test seams

- **Already clean:** `HealthConnectGateway` — tests implement the interface directly; plugin types never cross the seam (good example of depth). `CycleRepository`/`DailyLogRepository` take a DAO via constructor — inject an in-memory DAO. `PairingCrypto` is pure; `newManualCode` accepts an injectable `Random`; `confirmationCode` is deterministic in its two keys.
- **Database:** `DatabaseConnection.delayed(...)` plus `openEncryptedDatabase` is the seam for in-memory DAO/migration tests (`daily_log_dao_test`, `database_encryption_test` already exercise it). Keep new tests behind DAOs, not raw SQL.
- **Bootstrap:** `appBootstrapProvider` is the seam for DB-open failure paths — inject a failing/stale DB to verify retry and verified start-fresh (key-loss) UI without real corruption.
- **Domain:** `CycleStats.from`, `irregularity_flags`, `hormone_curves`, `doctor_report` are pure functions — test them without Flutter; add a cross-surface agreement test for improvement #1.
- **Partner:** improvement #2 would create the missing transport seam; until then, keep protocol tests at `PairingCrypto`/`PartnerSummary` level and treat socket tests as integration tests.

## Note on the README's store-name collision

`README.md` (lines 7 and 105–118) states plainly that **"Sakhi" is a working title, not a final name**. It collides with an existing App Store menstrual-health app from Galgotias University (June 2025, Apple-featured) and with several GitHub cycle-tracker projects (`sakhi`, `saakhi`, `sakhi-final`). The repo itself is inconsistent: folder `saakhi`, pubspec `name: sakhi`, GitHub remote `abhyyy559/Sakhi`. `docs/ARCHITECTURE.md` repeats this.

The README explicitly instructs: run a trademark + store name-availability search on a shortlist first, then in **one approved pass** update `app/pubspec.yaml` (`name:`), Android `applicationId`, iOS bundle ID, store listing, README, `CLAUDE.md` and the repo name — and **do not rename anything without owner approval** because it touches store identity and signing. This audit made no rename. Treat the collision as a release-blocking documentation/branding decision, not a code change; the Flutter code imports `package:sakhi/...`, so a future rename is a coordinated cross-cutting edit, not a single string.

*(Minor doc hygiene, noted in passing: `README.md` contains two `## License` sections, lines 120 and 137.)*
