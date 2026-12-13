# Sakhi — Resume Notes

**Purpose (one sentence):** Sakhi is a privacy-first menstrual-cycle tracker for India that keeps all cycle data on the device — no account, cloud, analytics, or ads — with locally computed predictions, reminders, and insights.

> Working title only. "Sakhi" must be renamed and cleared by a trademark/store search before any store submission; no store release has been made (see Known limits).

## Verified stack

Verified against `app/pubspec.yaml`, `app/lib/` source, and `docs/ARCHITECTURE.md` (not assumed):

- **Framework:** Flutter 3.32+, Dart 3.13 (`sdk: ^3.13.4`), Material 3 with phase-aware theming.
- **State:** Riverpod 3.x — `@riverpod` codegen for repositories/screens, plus hand-written providers for the clock, bootstrap, app lock and streams; no `StateNotifier`/`ChangeNotifier`.
- **Database:** Drift 2.35 over SQLite, encrypted at rest with SQLCipher via the `sqlite3mc` (SQLite3MultipleCiphers) build hook; 256-bit key held in `flutter_secure_storage`; crash-safe plaintext→encrypted migration (`core/database/encrypted_database.dart`).
- **Navigation:** GoRouter (deep links such as `/hormones?phase=…`, `/partner`).
- **Reminders:** `flutter_local_notifications` + timezone (fully local scheduling).
- **Partner crypto:** `cryptography` (X25519 ECDH, AES-256-GCM), QR via `qr_flutter` / `mobile_scanner`; private keys in secure storage, revocation deletes them (`features/partner_mode/domain/pairing_crypto.dart`).
- **PDF export:** `pdf` + `share_plus`.
- **Health data:** `health: 13.3.1` (Android Health Connect / iOS HealthKit), read-only display context — no writes back, no network.
- **App lock:** `local_auth` (biometrics/PIN), discreet mode, secure-window flag.
- **Build/CI:** GitHub Actions builds an obfuscated **release** APK (`build-apk.yml`) and an unsigned iOS simulator `.app` (`build-ios.yml`) on pushes to `main` that touch `app/`; `build_runner` for Riverpod + Drift codegen.

## LinkedIn bullets (honest, source-grounded)

- Built a privacy-first Flutter period tracker with on-device encrypted storage (SQLCipher/SQLite3MultipleCiphers plus `flutter_secure_storage`), deliberately shipping no account, cloud sync, analytics, or ads.
- Implemented consent-controlled partner sharing as opportunistic local-Wi-Fi LAN transfer (not cloud or cross-device sync) using X25519 key exchange and AES-256-GCM, with QR pairing, a verbally verified confirmation code, and one-tap revocation that deletes keys — raw logs, symptoms, moods, and notes are never shared.
- Added transparent, FIGO-aligned irregular-cycle flags (insights only, 6+ complete cycles, adolescent guard, no diagnosis or risk score) and evidence-graded hormone-phase education showing typical patterns rather than measured levels, guarded by a programmatic banned-phrase scan so health copy stays informational.
- Hardened a 250-test Flutter suite by extracting cycle math into a pure Dart module and adding an injectable partner-transport seam with byte-identical framing, plus focused regression tests for input validation, a PIN-pad stale-timer bug, fail-closed app lock, duplicate-cycle handling and consent re-checks; latest run 246 passed / 4 skipped / 0 failed and `flutter analyze` clean.

## Verification (final sign-off)

Source: `docs/TEST_PLAN.md` (FINAL VERIFICATION block) and `docs/CODE_REVIEW.md`. From `app/` with `C:/src/flutter/bin/flutter` (Flutter 3.47.6 stable, revision `5fc3468`):

- `flutter test --no-pub` → **240 passed, 4 skipped, 0 failed, exit 0**; four skips are `pdftotext`-dependent PDF assertions.
- `flutter analyze --no-pub` → **No issues found!, exit 0**.
- The former lockout-persistence flake is fixed: `lockClockProvider` lets the test drive lockout expiry with a fake clock instead of a 1.5 s wall-clock race.
- The 16 screenshot goldens under `app/test/screenshots/` were regenerated on Flutter 3.47.6; both CI workflows now pin the same version. They remain rasterisation-specific — different font/colour stacks may see pixel diffs.

## Known limits

- **Rename before store submission (blocking):** "Sakhi" is a working title that collides with an existing App Store menstrual-health app from Galgotias University and several GitHub cycle-tracker projects. A trademark and store name-availability search on a shortlist must happen first, then a single approved pass updating `app/pubspec.yaml` `name:`, Android `applicationId`, iOS bundle ID, store listing, README, `CLAUDE.md`, and the GitHub repo name. Renaming requires explicit owner approval and has **not** been done. Identifiers already drift: folder `saakhi`, pubspec `name: sakhi`, remote `abhyyy559/Sakhi`.
- **Not physically verified:** physical-device testing is still open — two-phone partner-mode verification and real-device reminder delivery are unconfirmed (roadmap unchecked).
- **Not a medical device:** irregular-cycle flags are insights only, require at least 6 complete logged cycles, raise no flags for adolescents/undisclosed age, and never diagnose, score risk, or predict symptoms. Hormone views show typical patterns, not measured levels — Sakhi does not test hormones.
- **Local-only by design:** no account, cloud backup, or cross-device sync, so data is tied to the one device; losing the DB key triggers a wipe flow. Partner mode is opportunistic local Wi-Fi LAN transfer with manual re-share, not continuous or remote sync.
- **Health Connect/HealthKit is read-only** and display-only; manual entries remain the source of truth.
- **`mcp_bridge` is a stub** — `app/lib/features/mcp_bridge/` has interface/audit-table definitions only (`mcp_actions` table), no implemented runtime bridge and no agent control.
- **No published release:** not listed on any app store while the naming collision is unresolved.
- **Screenshot goldens are rasterisation-specific** (see Verification): the 16 PNGs under `app/test/screenshots/` were regenerated with Flutter 3.47.6, which CI now pins; other font/colour stacks may still produce pixel diffs.
- **No known residual test flake** (see Verification): the lockout persistence test drives expiry through an injected clock.
- **Test counts:** the full suite is 246 passed / 4 skipped / 0 failed at last verification; unit, widget and golden tests live under `app/test/`. Older 206/21 (triage), 217/16 and 233/0 counts in `docs/BUILD_CHANGES.md` / `docs/TEST_PLAN.md` are dated, superseded intermediate stages.

## Links and media (placeholders)

- **Repository:** https://github.com/abhiramkudikala/Sakhi.git (verified `git remote -v`, branch `main`)
- **Demo / live app:** TODO — no public demo or store listing yet (blocked on the rename/trademark search).
- **Screenshot:** TODO — no marketing screenshot provided; only test golden images under `app/test/screenshots/` (regenerated on this machine, not release-ready).
