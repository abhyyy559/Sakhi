# Sakhi

**Your cycle. Your companion. Your control.**

Sakhi is a privacy-first menstrual cycle tracker for India. No account. No cloud. No analytics. No ads. Your intimate health data never leaves your phone — because there are no servers to send it to.

> **Working title.** "Sakhi" collides with an existing App Store app and several GitHub projects, so a rename plus trademark/store search happens before any store submission. There is **no store release**. See [Naming: App Store / Galgotias collision](#naming-app-store--galgotias-collision---read-before-store-submission).

## Why Sakhi exists

Most cycle trackers monetize the very data they promise to protect — accounts, cloud sync, analytics SDKs, and ad networks baked into a health app. Sakhi is built on the opposite bet: a tracker can be excellent *and* keep everything on-device. It's also open source, so the privacy claims are verifiable, not marketing.

## Features

- **Cycle tracking** — log periods, browse a phase-aware calendar, and get on-device predictions. Everything is computed locally.
- **On-device reminders** — period and fertile-window reminders via local notifications. No push servers involved.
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
| State | Riverpod 3.x with code generation (`@riverpod` only) |
| Database | Drift ORM over SQLite — **on-device only** |
| Navigation | GoRouter (deep links: `/hormones?phase=…`, `/partner`, …) |
| Reminders | `flutter_local_notifications` (fully local scheduling) |
| Partner crypto | `cryptography` (X25519 ECDH, AES-256-GCM), QR via `qr_flutter` / `mobile_scanner` |
| PDF export | `pdf` + `share_plus` |

> **Encryption note:** the database IS encrypted at rest with SQLCipher (SQLite3MultipleCiphers, v4-compatible). The 256-bit key is generated once and stored in `flutter_secure_storage` → Keystore/Keychain; the DB is opened with `PRAGMA key` and verified at startup. See `app/lib/core/database/encrypted_database.dart` (crash-safe plaintext→encrypted migration, fail-closed guards, key-loss wipe flow). This was shipped in the "SQLCipher at rest" commit and supersedes earlier drafts of this README that called it "planned".

## Getting started

Prerequisites: [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.32+. For reproducible golden-screenshot tests, use Flutter 3.47.6 stable (revision `5fc3468`) — see [Verification](#verification-final-sign-off).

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
│   └── test/                     # Full suite (233 tests at final sign-off), incl. golden screenshots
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

- `flutter test --no-pub` → **233 passed, 0 failed, exit 0**. Six of seven full runs were clean.
- `flutter analyze --no-pub` → **No issues found!, exit 0**.
- One intermittent cold-start failure was seen on the first of seven runs in `app/test/lockout_persistence_test.dart` (`lockout persists across an app kill`). That test passes 4/4 on its own and never failed again with no file changed between runs — an unfixed residual flake, not a regression.
- The 16 screenshot goldens under `app/test/screenshots/` were regenerated on this machine with Flutter 3.47.6. Pin that Flutter version (or make golden tests rasterisation-independent) before treating them as portable evidence; a teammate on a different Flutter/font/colour stack may see the same pixel diffs.

Source: `docs/TEST_PLAN.md` (FINAL VERIFICATION block) and `docs/CODE_REVIEW.md`. Earlier 206/21 and 217/16 test counts in those docs are intermediate, dated stages superseded by the 233/0 final block.

## Current status and honest limits

Read this before repeating any claim about Sakhi.

1. **Working title, no store release.** "Sakhi" collides with an existing App Store menstrual-health app (Galgotias University) and several GitHub projects. No trademark/store search, rename, or store listing has been done. This is not a published or store-named product.
2. **`mcp_bridge` is a stub.** `app/lib/features/mcp_bridge/` holds schema/interface definitions and the `mcp_actions` table only — there is no runtime MCP bridge or agent control.
3. **Local-only, no cloud sync.** No account, cloud backup, analytics, or cross-device sync. Partner mode is opportunistic same-Wi-Fi LAN transfer with manual re-share — not continuous or remote sync.
4. **Health insights are not diagnoses.** Irregular-cycle flags need at least 6 complete logged cycles, skip adolescents/undisclosed age, and never diagnose, score risk, or predict symptoms. Hormone views show typical patterns, not measured levels — Sakhi does not test hormones. The banned-phrase scan must stay passing.
5. **Goldens are machine-specific.** See Verification above: regenerated here; Flutter pinning recommended.
6. **One residual test flake.** See Verification above: `app/test/lockout_persistence_test.dart`, passed in isolation.

## Demo and screenshots (placeholders)

- **Live demo / store listing:** TODO — none yet; blocked on the rename/trademark decision above.
- **Marketing screenshots:** TODO — none provided. The only images in the repo are test golden fixtures under `app/test/screenshots/` (regenerated on this machine), not release-ready marketing assets.

## License

MIT — see `LICENSE`.

---

*Built with the belief that the most personal data deserves the most boring infrastructure: your phone, and nothing else.*
