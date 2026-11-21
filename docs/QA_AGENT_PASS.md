# QA agent pass — 2026-11-21

Four parallel read-only test agents audited the app before the motion-graphics
screen work begins. All targeted suites passed; the findings below were fixed
by the lead and covered with regression tests where practical.

| Agent | Scope | Tests run | Result |
|---|---|---|---|
| A | Cycle math, flags, logging, doctor PDF, hormones, Health Connect, supplies | cycle_math, cycle_phase, irregularity_flags, doctor_report, hormone_curves, phase_hormone, health_connect, supplies, daily_log_dao | all pass (4 PDF-text tests skip without `pdftotext`) |
| B | Partner crypto, transport, consent, key lifecycle, UI | pairing_crypto, partner_summary, partner_repository, partner_transport, partner_sync, partner_ui | 69 pass |
| C | App lock, notifications, routing/roles, onboarding, settings | app_lock, lockout_persistence, pin_pad, widget, reminder_schedule, user_role, supporter_launch_scenarios, onboarding_age_range | 51 pass |
| D | Architecture, encrypted DB, platform config, CI, test integrity | database_encryption, daily_log_dao, screenshots | all pass |

## Fixed after the agent reports

- **Partner summary value-shape validation** — whitelisted fields with wrong-typed values are dropped; partner view falls back to the empty state on corrupt JSON (B NEW-1).
- **Ephemeral pairing key cleanup** — deleted on `dispose()`/quick-exit; duplicate-session guard; promotes this session's in-memory key instead of the shared slot (B NEW-2/3).
- **Partner-expiry reminder no longer suppressed by a log check-in** — log-nudge ID range is now bounded below ID 300 (C N1).
- **Suppressed log nudges survive a restart** — persisted in SharedPreferences (C N2).
- **Onboarding refreshes the full reminder set** — cycle + partner-expiry (C N3).
- **"Forgot PIN?" cannot deadlock on a degraded keystore** — `clearLock()` is best-effort and still unlocks after device-credential auth (C N4).
- **Brute-force counters reset when the PIN changes or lock is removed** (C N5).
- **Daily-log notes/mood/energy/sleep can actually be cleared** — repository writes null instead of preserving stale values (A #1).
- **Future-dated check-ins and period ends are clamped/rejected** (A #2).
- **Insights history uses the shared 14-day bleed cap and non-positive-gap filter** (A #3).
- **Predictions use UTC calendar arithmetic (DST-safe)** (A #4).
- **Home regularity drops non-positive gaps** (A #5).
- **Injected clock used by Calendar, Insights flags and phase screens; deep-link phase parsing is case-insensitive** (A #6/7).
- **Bootstrap "Try again" now closes and invalidates the failed DB provider** — a transient open failure can actually recover (D MEDIUM).
- **Encryption test sentinel** — replaced the 2-character `'42'` probe with a long distinctive sentinel; the old assertion could fail on random ciphertext bytes (test flake).

## Verification after fixes

- `flutter test --no-pub` → **240 passed / 4 skipped / 0 failed, exit 0**
- `flutter analyze --no-pub` → **No issues found!**
- Release APK built locally: `app/build/app/outputs/flutter-apk/app-release.apk` (arm64)

## Still open (not bugs)

- Rename + trademark search before any store submission.
- Two-phone partner-mode QA and real-device reminder delivery.
- Motion graphics / screen changes are pending the owner's assets; no asset wiring was changed in this pass.
