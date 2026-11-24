# Sakhi

**Your cycle. Your companion. Your control.**

Sakhi is a **public beta**, privacy-first menstrual cycle tracker for India. No account. No cloud. No analytics. No ads. Your logs stay in an encrypted database on your phone — **the only outbound path is the optional partner mode**, which sends five derived fields you choose to one trusted person over your local Wi-Fi. There is no server, and we keep no copy of your data.

> **Working title.** "Sakhi" collides with an existing App Store app and several GitHub projects, so a rename plus trademark/store search happens before any store submission. There is **no store release**. See [Naming: App Store / Galgotias collision](#naming-app-store--galgotias-collision---read-before-store-submission).

> **Beta, not store-released.** Read [PRODUCT_EXPLAINER.md](docs/PRODUCT_EXPLAINER.md)
> for plain-language architecture, [CLAIM_AUDIT.md](docs/CLAIM_AUDIT.md) for
> claims we do **not** make (no "zero data retention", no medical promises),
> [REDESIGN_NOTES.md](docs/REDESIGN_NOTES.md) for the screen/motion system, and
> [ROADMAP.md](docs/ROADMAP.md) for what is genuinely planned vs. unverified.

## Why Sakhi exists

Most cycle trackers monetize the very data they promise to protect — accounts, cloud sync, analytics SDKs, and ad networks baked into a health app. Sakhi is built on the opposite bet: a tracker can be excellent *and* keep everything on-device. It's also open source, so the privacy claims are verifiable, not marketing.

## Features

- **Cycle tracking** — log periods, browse a phase-aware calendar, and get on-device predictions. Everything is computed locally.
- **On-device reminders** — period and fertile-window reminders via local notifications. No push servers involved.
- **Cycle Echo (new)** — an explainable, on-device pattern engine: it connects your own logged mood, sleep, energy and symptoms to your cycle phases and shows the exact days behind every observation. No diagnosis, no probability, no cloud.
- **Irregular-cycle flags** — FIGO-aligned pattern detection (infrequent, frequent, highly variable cycles, long gaps) shown as insights-only cards with your exact observed numbers. Flags require at least 6 complete logged cycles and are skipped for adolescents or undisclosed age; they never diagnose, never produce a "PCOS score", and never assign a probability or risk score.
- **Hormone phase education** — learn how estrogen, progesterone, LH, FSH, and testosterone *typically* change across the four cycle phases, with evidence-graded notes ("well established" → "still being studied"). Every view states plainly: *this shows a typical pattern, not your measured levels — Sakhi doesn't test hormones.*
- **Discreet mode & app lock** — hide the app's true purpose at a glance and lock it behind biometrics/PIN.
- **Doctor-visit PDF** — export a clean summary of your cycle history to take to an appointment.
- **Consent-controlled partner mode** — share a limited, derived summary (5 fields, you choose what and for how long) with one trusted person over your local Wi-Fi. Pairing uses X25519 key exchange + AES-256-GCM, QR bootstrap, explicit consent steps, and one-tap revocation that deletes keys. Raw logs, symptoms, moods, and notes are never shared. This is opportunistic same-Wi-Fi LAN transfer with manual re-share — not continuous, remote, cloud, or cross-device sync.

### What Sakhi will never do

- Ask you to create an account or sign in
- Upload your cycle data anywhere
- Include analytics, crash-reporting SDKs, or ads
- Diagnose conditions, assign risk scores, or present typical hormone patterns as measured levels
- Gate features behind payments
- Sync your data to a cloud backend or another device (there is no such backend)

## Tech stack

| Layer | Choice |
|---|---|
| Framework | Flutter (Material 3, phase-aware theming) |
| State | Riverpod 3.x — `@riverpod` codegen for repositories/screens, plus a small set of hand-written providers (clock, bootstrap, lock, streams) |
| Database | Drift ORM over SQLite — **on-device only** |
| Navigation | GoRouter (deep links: `/hormones?phase=…`, `/partner`, …) |
| Reminders | `flutter_local_notifications` (fully local scheduling) |
| Partner crypto | `cryptography` (X25519 ECDH, AES-256-GCM), QR via `qr_flutter` / `mobile_scanner` |
| PDF export | `pdf` + `share_plus` |

> **Encryption note:** the database IS encrypted at rest with SQLCipher (SQLite3MultipleCiphers, v4-compatible). The 256-bit key is generated once and stored in `flutter_secure_storage` → Keystore/Keychain; the DB is opened with `PRAGMA key` and verified at startup. See `app/lib/core/database/encrypted_database.dart` (crash-safe plaintext→encrypted migration, fail-closed guards, key-loss wipe flow). This was shipped in the "SQLCipher at rest" commit and supersedes earlier drafts of this README that called it "planned".

## Getting started

Prerequisites: [Flutter SDK](https://docs.flutter.dev/get-started/install) with Dart `^3.13.4` (Flutter 3.47.6 in CI and for golden-screenshot tests, revision `5fc3468`) — see [Verification](#verification-final-sign-off).

```bash
git clone https://github.com/abhyyy559/Sakhi.git
cd Sakhi/app
flutter pub get
dart run build_runner build --delete-conflicting-outputs  # Riverpod + Drift codegen
flutter run
```

Run the test suite (unit + widget + golden screenshot tests):

```bash
flutter test
```

Format and analyze before every commit — CI enforces both:

```bash
dart format lib test --set-exit-if-changed
flutter analyze
```

A GitHub Actions workflow (`.github/workflows/build-apk.yml`) builds an APK on pushes to `main`.

## Project structure

```
Sakhi/
├── app/                          # The Flutter app
│   ├── lib/
│   │   ├── core/                 # Theme, routing, app lock, encrypted DB, utilities
│   │   └── features/
│   │       ├── cycle_tracking/   # Logging, calendar, insights, hormones, reminders, supplies links
│   │       ├── health_connect/   # Read-only Health Connect import (steps/sleep/hydration/exercise)
│   │       ├── partner_mode/     # Pairing, encrypted local sharing
│   │       ├── settings/
│   │       └── mcp_bridge/       # Schema/interface stub only — no runtime bridge
│   └── test/                     # Full suite (244 declared: 240 pass, 4 skipped), incl. goldens
├── docs/                         # Research briefs behind each feature
│   ├── research-hormone-phases.md
│   ├── research-partner-mode.md
│   ├── research-pcos-flags.md
│   ├── research-commerce-pairing.md
│   └── drift-schema.md
├── CLAUDE.md                     # Original builder brief (historical)
└── preview*.html                 # Early design mockups (historical)
```

Every feature starts as a research brief in `docs/` — market, gaps, competitors, their drawbacks — before any code is written. That's the standing rule for this repo.

## Roadmap

- [x] **Commerce deep-links** — "Need supplies?" section (`supplies_section.dart`) linking out to Indian retailers (plain HTTPS links, no tracking, no affiliate params, no health data in URLs)
- [x] **SQLCipher** — encrypted database (shipped; see Tech stack note above)
- [ ] **Final name** — rename + trademark search before store submission (see Naming section below)
- [ ] **Physical-device testing** — two-phone partner-mode verification, reminder delivery on real devices
- [ ] **Flutter pin for goldens** — pin the golden-baking Flutter version or make golden tests rasterisation-independent (see Verification)

## Naming: App Store / Galgotias collision — read before store submission

**"Sakhi" is a working title, NOT a final name.** It collides with:

- An existing **App Store menstrual-health app published by Galgotias University**
  (launched June 2025, Apple-featured) — see `CLAUDE.md`.
- **Multiple GitHub cycle-tracker projects** using the same name/spelling variants
  (`sakhi`, `saakhi`, `sakhi-final`).
- Naming drift in this repo itself: folder `saakhi` vs pubspec `name: sakhi` vs remote `abhyyy559/Sakhi`.

**Rename recommendation (not yet applied — requires owner approval):**
1. Run a trademark + Play Store / App Store name-availability search on 3–5 shortlist candidates before changing any identifier.
2. Once a name is chosen, update in one pass: `app/pubspec.yaml` (`name:`), Android `applicationId` + iOS bundle ID, store listing, this README, `CLAUDE.md`, and the GitHub repo name.
3. **Do NOT rename the repo/folder or package IDs without explicit user approval** — this README only documents the issue; the rename is a deliberate, separate decision because it touches store identity and signing.

No trademark/store search, rename, or store listing has been done. **This is not a published or store-named product.**

## Contributing

Sakhi is open source and contributions are welcome. For anything beyond a small fix, please open an issue first so we can agree on scope — especially for features touching privacy, health claims, or the partner protocol.

Standing contribution rules:

1. `dart format` clean, `flutter analyze` clean, full test suite green.
2. UI changes need a golden screenshot test.
3. Health copy must stay hedged and evidence-graded — no diagnoses, no "your estrogen is high today", no fertility predictions. There's a programmatic banned-phrase scan; keep it passing.
4. No new network calls, permissions, or analytics without explicit discussion.

## Verification (final sign-off)

Run from `app/` with `C:/src/flutter/bin/flutter` (Flutter 3.47.6 stable, revision `5fc3468`):

- `flutter test --no-pub` → **246 passed, 4 skipped, 0 failed, exit 0** (re-verified 2026-11-21 after the bug-fix pass). The four skips are `doctor_report_test.dart` PDF-text assertions that require `pdftotext` on PATH. Six of seven earlier full runs were clean.
- `flutter analyze --no-pub` → **No issues found!, exit 0**.
- The former residual flake in `app/test/lockout_persistence_test.dart` is fixed: the lock screen now reads time from an injectable `lockClockProvider`, so the test advances a fake clock instead of racing a 1.5 s wall-clock deadline during cold start.
- The 16 screenshot goldens under `app/test/screenshots/` were regenerated on this machine with Flutter 3.47.6 (again after corrected privacy copy). Both CI workflows now pin the same 3.47.6, so CI runs against the version that baked them. They are still rasterisation-specific: a teammate on a different font/colour stack may see pixel diffs, so pin your toolchain before treating them as portable evidence.

Source: `docs/TEST_PLAN.md` (FINAL VERIFICATION block) and `docs/CODE_REVIEW.md`. Earlier 206/21 and 217/16 test counts in those docs are intermediate, dated stages superseded by the current run above (246 passed / 4 skipped / 0 failed). The 4 skips are environmental (`pdftotext`), not failures.

## Current status and honest limits

Read this before repeating any claim about Sakhi.

1. **Working title, no store release.** "Sakhi" collides with an existing App Store menstrual-health app (Galgotias University) and several GitHub projects. No trademark/store search, rename, or store listing has been done. This is not a published or store-named product.
2. **`mcp_bridge` is a stub.** `app/lib/features/mcp_bridge/` holds schema/interface definitions and the `mcp_actions` table only — there is no runtime MCP bridge or agent control.
3. **Local-only, no cloud sync.** No account, cloud backup, analytics, or cross-device sync. Partner mode is opportunistic same-Wi-Fi LAN transfer with manual re-share — not continuous or remote sync.
4. **Health insights are not diagnoses.** Irregular-cycle flags need at least 6 complete logged cycles, skip adolescents/undisclosed age, and never diagnose, score risk, or predict symptoms. Hormone views show typical patterns, not measured levels — Sakhi does not test hormones. The banned-phrase scan must stay passing.
5. **Goldens are rasterisation-specific.** Regenerated on Flutter 3.47.6, the version CI now pins; other font/colour stacks may still see pixel diffs.
6. **No known residual test flake.** The lockout persistence test now uses an injected clock (see Verification).

## Demo and screenshots (placeholders)

- **Live demo / store listing:** TODO — none yet; blocked on the rename/trademark decision above.
- **Marketing screenshots:** TODO — none provided. The only images in the repo are test golden fixtures under `app/test/screenshots/` (regenerated on this machine), not release-ready marketing assets.

## License

MIT — see `LICENSE`.

---

*Built with the belief that the most personal data deserves the most boring infrastructure: your phone, and nothing else.*
