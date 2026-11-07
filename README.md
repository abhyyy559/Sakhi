# Sakhi

**Your cycle. Your companion. Your control.**

Sakhi is a privacy-first menstrual cycle tracker for India. No account. No cloud. No analytics. No ads. Your intimate health data never leaves your phone — because there are no servers to send it to.

> **Working title.** "Sakhi" collides with an existing App Store app and several GitHub projects, so a rename plus trademark/store search happens before any store submission.

## Why Sakhi exists

Most cycle trackers monetize the very data they promise to protect — accounts, cloud sync, analytics SDKs, and ad networks baked into a health app. Sakhi is built on the opposite bet: a tracker can be excellent *and* keep everything on-device. It's also open source, so the privacy claims are verifiable, not marketing.

## Features

- **Cycle tracking** — log periods, browse a phase-aware calendar, and get on-device predictions. Everything is computed locally.
- **On-device reminders** — period and fertile-window reminders via local notifications. No push servers involved.
- **Irregular-cycle flags** — FIGO-aligned pattern detection (infrequent, frequent, highly variable cycles, long gaps) shown as insights-only cards with your exact observed numbers. Never diagnosing, never a "PCOS score", never a probability.
- **Hormone phase education** — learn how estrogen, progesterone, LH, FSH, and testosterone *typically* change across the four cycle phases, with evidence-graded notes ("well established" → "still being studied"). Every view states plainly: *this shows a typical pattern, not your measured levels — Sakhi doesn't test hormones.*
- **Discreet mode & app lock** — hide the app's true purpose at a glance and lock it behind biometrics/PIN.
- **Doctor-visit PDF** — export a clean summary of your cycle history to take to an appointment.
- **Consent-controlled partner mode** — share a limited, derived summary (5 fields, you choose what and for how long) with one trusted person over your local Wi-Fi. Pairing uses X25519 key exchange + AES-256-GCM, QR bootstrap, explicit consent steps, and one-tap revocation that deletes keys. Raw logs, symptoms, moods, and notes are never shared.

### What Sakhi will never do

- Ask you to create an account or sign in
- Upload your cycle data anywhere
- Include analytics, crash-reporting SDKs, or ads
- Diagnose conditions or predict symptoms with certainty
- Gate features behind payments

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

> **Encryption note:** the database currently uses stock SQLite. SQLCipher replaces it before any store submission — the plumbing (key generation via `flutter_secure_storage` → Keystore/Keychain) is planned, not yet wired. Don't describe Sakhi as "encrypted" until that lands.

## Getting started

Prerequisites: [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.32+.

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
│   │   ├── core/                 # Theme, routing, app lock, utilities
│   │   └── features/
│   │       ├── cycle_tracking/   # Logging, calendar, insights, hormones, reminders
│   │       ├── partner_mode/     # Pairing, encrypted local sharing
│   │       ├── settings/
│   │       └── mcp_bridge/       # Stub — interface definitions only
│   └── test/                     # 100+ tests incl. golden screenshots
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

- [ ] **Commerce deep-links** — a small "Need supplies?" section linking out to Indian retailers (plain HTTPS links, no tracking, no affiliate params, no health data in URLs)
- [ ] **SQLCipher** — encrypted database before store submission
- [ ] **Final name** — rename + trademark search before store submission
- [ ] **Physical-device testing** — two-phone partner-mode verification, reminder delivery on real devices

## Contributing

Sakhi is open source and contributions are welcome. For anything beyond a small fix, please open an issue first so we can agree on scope — especially for features touching privacy, health claims, or the partner protocol.

Standing contribution rules:

1. `dart format` clean, `flutter analyze` clean, full test suite green.
2. UI changes need a golden screenshot test.
3. Health copy must stay hedged and evidence-graded — no diagnoses, no "your estrogen is high today", no fertility predictions. There's a programmatic banned-phrase scan; keep it passing.
4. No new network calls, permissions, or analytics without explicit discussion.

cd app && flutter run -d emulator-5554 2>&1

## License

To be decided. (The intent is a standard open-source license; it just hasn't been chosen yet.)

---

*Built with the belief that the most personal data deserves the most boring infrastructure: your phone, and nothing else.*
