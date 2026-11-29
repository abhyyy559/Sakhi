# Contributing to Sakhi

Sakhi is a privacy-first, local-only cycle tracker. Contributions are welcome, but this
repo has stricter rules than a typical Flutter app: the privacy model, the health copy,
and the partner-sharing protocol are product features, not implementation details. A
change that quietly adds a network call, a permission, or a diagnosis claim is a
regression even if the tests pass.

**Platforms: Android + iOS only.** The `app/windows`, `app/linux`, and `app/macos`
Flutter scaffolding exists but is not a shipped or tested target; don't spend effort
there. (Removing it is a separate confirmed change.)

Read these first:

- [`README.md`](../README.md) — what the app is, and what it is not.
- [`docs/ARCHITECTURE.md`](ARCHITECTURE.md) — layers, data flow, encryption, partner mode.
- [`docs/PRIVACY_ARCHITECTURE.md`](PRIVACY_ARCHITECTURE.md) — the canonical privacy claims.
- [`docs/CLAIM_AUDIT.md`](CLAIM_AUDIT.md) — approved and rejected wording.
- [`docs/INSIGHTS_AND_ALGORITHM.md`](INSIGHTS_AND_ALGORITHM.md) — the insight design.

For anything beyond a small fix, open an issue first. That is mandatory for changes to
privacy, health claims, the partner protocol, permissions, or dependencies.

---

## 1. Set up

### Prerequisites

| Tool | Version / notes |
|---|---|
| Flutter | **3.47.6 stable** (CI pins this; revision `5fc3468`) |
| Dart | `^3.13.4` (declared in `app/pubspec.yaml`) |
| Java | **17** for Android builds (CI uses Temurin 17) |
| Android SDK | An emulator or a physical Android device |
| `pdftotext` | Optional; four doctor-PDF tests skip without it |

Use the same Flutter version as CI if you are touching screenshot goldens. Different
font or rasterisation stacks can produce pixel diffs that are not real regressions.

### First run

```bash
git clone https://github.com/abhyyy559/Sakhi.git
cd Sakhi/app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

`build_runner` generates Riverpod providers (`.g.dart`) and Drift database code. The
generated files are committed, so a clean checkout can build without running it. Run it
after changing an `@riverpod` annotation, a Drift table, or a DAO.

### Everyday commands

Run from `app/`:

```bash
dart format lib test
flutter analyze
flutter test
```

- `flutter analyze` must report **No issues found!**
- `flutter test` must pass. The suite includes unit, widget, database-encryption,
  partner-crypto, and screenshot-golden tests.
- Four `doctor_report_test.dart` PDF-text assertions skip when `pdftotext` is not on
  `PATH`. That is environmental, not a pass you should rely on.
- The GitHub workflows run `flutter analyze` and `flutter test` before building. They do
  **not** currently run `dart format --set-exit-if-changed`, so format locally; CI will
  not catch it for you.

### Generated code

- Do not hand-edit `*.g.dart` or `*.drift.dart`.
- Regenerate with `dart run build_runner build --delete-conflicting-outputs`.
- Commit regenerated files with the source change that caused them.
- If generation produces unrelated churn, stop and investigate before committing.

---

## 2. Repository map

```
app/lib/
├── core/
│   ├── database/        # Drift schema, SQLCipher open/key/migration, DAOs
│   ├── routing/         # go_router routes and redirects
│   ├── lock/            # PIN/biometric app lock
│   ├── theme/           # Material 3 theme, phase colours
│   └── utils/           # dates, injectable clock, helpers
└── features/
    ├── cycle_tracking/  # domain rules, screens, widgets, reminders, PDF
    ├── partner_mode/    # pairing, crypto, LAN transport, consent, audit
    ├── health_connect/  # read-only Android Health Connect import
    ├── wellness/        # movement/education content
    ├── settings/        # settings, privacy, local profile/context
    └── mcp_bridge/      # schema/interface stub only; no runtime bridge
```

Each feature follows the same shape:

| Layer | Location | May depend on | Must not do |
|---|---|---|---|
| Presentation | `features/*/presentation/` | domain, providers, core theme | Run SQL, open sockets, call HTTP |
| Domain | `features/*/domain/` | Dart SDK, other pure domain modules | Import Flutter, Drift, or network packages |
| Data | `features/*/data/`, `core/database/` | Drift, domain models | Contain UI copy or medical interpretation |
| Core | `core/` | Flutter/platform plugins | Own feature-specific business rules |

### Architecture rules

1. **Domain is pure and deterministic.** Pass `now` in; do not call `DateTime.now()` in a
   domain function. The one current exception is `cycle_stats.dart`, which imports the
   Drift-generated `Cycle` type from `app_database.dart`. Treat that as debt: new domain
   modules must map database rows to plain types at the repository boundary.
2. **No network in the app except partner mode.** Partner mode opens a LAN socket for
   pairing and transfer. There is no HTTP client, no backend, and no cloud SDK. Adding
   one is a product and privacy decision, not a routine dependency bump.
3. **No analytics, crash reporting, ads, or attribution SDKs.** This is enforced by
   review and by the dependency list, not by a runtime switch.
4. **No new Android/iOS permission without explicit review.** The current manifest is
   deliberately small: notifications, camera (one-shot QR scan), internet (LAN partner
   mode only), and read-only Health Connect types. No location, contacts, or storage.
5. **Health data never goes into logs, analytics, URLs, error messages, or notification
   bodies.** Notification copy is generic and discreet by default. The doctor PDF is
   created on-device; once the user shares it, they control the destination.
6. **The database stays encrypted and fail-closed.** Do not add a plaintext fallback, a
   silent key reset, or a "continue without encryption" path. Key loss is unrecoverable
   by design; the only recovery is the explicit start-fresh flow.
7. **The partner field allowlist is closed.** Only the five derived fields may cross the
   LAN: period dates, fertile window, ovulation day, PMS window, next-period estimate.
   Raw logs, symptoms, moods, notes, and free text are never shareable. Adding a field
   requires a privacy review, updated tests, and updated consent copy.
8. **Health Connect is read-only.** Imported steps, sleep, hydration, and exercise are
   display-only context. Manual logs remain the source of truth. Never write back.
9. **Schema changes need a migration and a test.** Bump `schemaVersion`, add the
   migration, and test opening an older schema. Destructive changes need an explicit
   product decision and user-facing copy, not a silent drop.
10. **The app lock is local.** PINs and biometrics gate the UI; they are not a substitute
    for database encryption, and they must not be described as one.

### Things to discuss before writing code

- Cloud sync, accounts, login, or "backup to Google Drive".
- Any server-side AI, LLM, or cross-user recommendation.
- New partner-sharing fields or continuous/remote sharing.
- Pregnancy, TTC, perimenopause, or condition-specific modes.
- New medical or screening claims.
- Renaming the package, application ID, bundle ID, or repository.
- Adding a dependency that requests network, location, contacts, storage, or ad IDs.

---

## 3. Code style

- **Formatting:** `dart format`. Do not fight the formatter.
- **Lints:** `package:flutter_lints/flutter.yaml` via `app/analysis_options.yaml`.
- **State:** Riverpod 3 with `@riverpod` codegen. Do not introduce
  `StateNotifier`/`ChangeNotifier` state. Hand-written providers are acceptable for
  clock, bootstrap, lock, and Drift stream wiring where codegen adds no value.
- **Immutability:** prefer `const` constructors and `final` fields. Domain models are
  immutable value objects.
- **Dates:** normalise to date-only with the shared helpers when the value represents a
  calendar day. Do not compare `DateTime` values that carry time-of-day by accident.
- **Clock:** use `nowProvider` in presentation/providers and an explicit `now` parameter
  in domain code. This is what makes the tests deterministic.
- **Naming:** `snake_case.dart` files, `PascalCase` types, `camelCase` members. Name
  things for what the user sees, not for the database column.
- **Comments:** explain *why*, especially around safety gates, encryption, and consent.
  Do not leave commented-out code or dead branches.
- **No `print`.** If you need diagnostics, use `debugPrint` and never include health
  data, dates, symptoms, or partner identifiers.
- **Copy:** plain language, sentence case, hedged where the evidence is limited. Read it
  aloud. If it sounds like a diagnosis, rewrite it.

### Commit messages

The history uses Conventional Commits, for example:

```
feat(insights): add a ranked, evidence-first insight feed
fix(partner): reject expired pairing codes
docs(privacy): correct the partner-mode exception
```

Keep commits focused. Do not mix a rename, a refactor, and a behaviour change in one
commit if they can be reviewed separately.

---

## 4. Tests

Tests live in `app/test/` and mirror the source tree by feature. Add a test with every
behaviour change, and a regression test with every bug fix.

| Change | Expected test |
|---|---|
| Domain rule or calculation | Pure Dart unit test; no Flutter binding |
| Database table, DAO, migration | Drift test with an in-memory database |
| Encryption/key handling | `database_encryption_test.dart` style test |
| Screen or widget | Widget test with `ProviderScope` overrides |
| Visual layout | Screenshot golden under `app/test/screenshots/` |
| Partner protocol/crypto | `pairing_crypto_test.dart` / transport tests |
| Health copy | Banned-phrase assertion in the relevant test |
| Notification copy | Generic-copy assertion in `reminder_schedule_test.dart` |

Rules:

- **Do not weaken an assertion or skip a test to get green.** Fix the behaviour or
  explain in the PR why the test was wrong.
- **Domain tests must not need a database.** If a rule needs a row, map it to a plain
  type first.
- **Use the injected clock.** Never let a test depend on the wall clock.
- **Cover the gate, not just the happy path.** If a rule requires six complete cycles,
  test five, six, and the adolescent/undisclosed-age skip.
- **Test the absence of claims.** Assert that banned phrases do not appear in shipped
  copy, not just that the happy-path string does.
- **Goldens are evidence, not decoration.** Run
  `flutter test test/screenshots_test.dart`, inspect the changed PNGs, and commit only
  intended visual changes. Use Flutter 3.47.6.

Useful focused commands:

```bash
flutter test test/cycle_math_test.dart
flutter test test/database_encryption_test.dart
flutter test test/partner_sync_test.dart
flutter test test/screenshots_test.dart
```

---

## 5. Adding an insight rule

Sakhi's insight design is an **on-device, explainable rule engine**, not a cloud model and
not a medical engine. The contract is in
[`docs/INSIGHTS_AND_ALGORITHM.md`](INSIGHTS_AND_ALGORITHM.md):

```
score = relevance × novelty × confidence × recency
```

The ranked feed is not yet wired into the Insights screen; the shipped screen still uses
deterministic cards. Whether you are adding a shipped card or working on the ranked
engine, the same evidence and honesty rules apply.

### Step 1 — define the observation

Write down, in the issue:

- The user question this answers.
- The exact data it uses, and the minimum data gate.
- The evidence string the user will see (counts, dates, their own numbers).
- What it must **not** say (diagnosis, cause, probability, risk score, hormone level).
- What happens with missing or adolescent data.

If you cannot state the evidence in one sentence, the rule is not ready.

### Step 2 — keep the input pure

Take plain domain types (`DateTime`, `int`, `double`, `String`, enums), not Drift rows.
Pass `now` explicitly. Do not read SharedPreferences, secure storage, or the network from
a domain rule.

### Step 3 — assign the scoring inputs

| Field | Meaning | Guidance |
|---|---|---|
| `category` | safety, context, cycle, symptom, phase, logging | Safety/context outranks a restated average |
| `confidence` | early / emerging / clear | 1–2 evidence points = early; 3–4 = emerging; 5+ or a hard gate = clear |
| `relevance` | 0..1, how much this matters to this person | A safety flag is high; a generic fact is low |
| `novelty` | 0..1, how much it adds beyond the stats strip | "Your average is 28 days" scores low |
| `ageDays` | days since the observation | Stale patterns should sink |
| `priority` | integer tie-breaker | Higher wins ties; safety first |

Confidence weights are `0.45`, `0.70`, and `0.90`. Recency is
`clamp(1 / (1 + ageDays / 45), 0.2, 1.0)`. The feed is capped at two cards per category
and six cards total, so one theme cannot fill the screen. These constants are a product
decision; do not tune them just to make a card appear. Improve the rule's evidence or
gate instead.

### Step 4 — write the copy

Every insight must carry:

- A title that states the observation, not a conclusion.
- A body that says what the logs show and what they do not show.
- The exact evidence, e.g. `3 logged periods · average 31.2 days`.
- A confidence label.
- The line **"This is not medical advice."** (or equivalent approved wording).
- No diagnosis, no "signs of", no "might have", no risk score, no probability, no
  "your estrogen is high today".

If the rule is about a symptom, say "logged" and "pattern", not "cause". Correlation is
not causation.

### Step 5 — rank and test

Tests must cover:

1. The rule fires at the threshold.
2. It does not fire one data point below the threshold.
3. The evidence string contains the real counts/dates.
4. Ranking order is stable for a fixed `now`.
5. The diversity cap is respected.
6. Banned phrases are absent.
7. The rule is deterministic across repeated runs.

Do not add cross-user data, telemetry, or a server call to "improve" ranking. That would
break the product's core promise. See
[`docs/FEATURE_MATRIX.md`](FEATURE_MATRIX.md) for why Sakhi does not claim
Instagram/YouTube-style recommendations.

---

## 6. Adding a screen or route

1. Create the screen under
   `app/lib/features/<feature>/presentation/screens/<name>_screen.dart`.
2. Keep data access in providers/repositories. A screen must not open the database or a
   socket directly.
3. Register the route in `app/lib/core/routing/app_router.dart`:
   - Add the import.
   - Add a `GoRoute` with a stable path.
   - Parse query parameters defensively; an invalid value should fall back to a safe
     screen, not crash.
4. If the route is for the tracker role only, update `_isSupporterRoute`. Supporters are
   fenced to `/partner` and `/settings`; everything else redirects to `/partner`.
5. Do not bypass the boot/onboarding redirect. While onboarding or role state is still
   loading, the router parks on `/boot` rather than guessing and flashing the wrong home.
6. Add a widget test for the screen and, for a visual change, a screenshot golden.
7. If the route is deep-linkable, add a test for the URL and for the invalid-parameter
   fallback.
8. Check accessibility basics: tappable targets, labels on icon-only buttons, and text
   that survives large font sizes.

Deep links already in use include `/hormones?phase=luteal`, `/log?date=2026-09-25`, and
`/partner/view/join?host=…&port=…&code=…`. Treat these as public surface: changing them
breaks links and tests.

---

## 7. Honesty and claims policy

The canonical rules are in [`docs/CLAIM_AUDIT.md`](CLAIM_AUDIT.md) and
[`docs/PRIVACY_ARCHITECTURE.md`](PRIVACY_ARCHITECTURE.md). In short:

### Say

- "Your logs stay on your phone, except when you explicitly use partner mode to share a
  five-field derived summary over your local Wi-Fi."
- "Encrypted at rest with SQLite3MultipleCiphers, SQLCipher-v4-compatible; the key is in
  the OS Keystore/Keychain."
- "Typical hormone patterns, not measured levels. Sakhi does not test hormones."
- "Estimates from your logged dates; not a guarantee, not contraception, not fertility
  advice."
- "FIGO-style thresholds, insights only; not a diagnosis or screening tool."
- "Public beta; sideloaded APK; no store release."

### Do not say

- "Zero data retention." Sakhi keeps your logs on your device until you delete them; it
  simply keeps no server copy.
- "Your data never leaves your phone" without the partner-mode exception.
- "100% private", "unbreakable", "bank-grade", or "military-grade". No security audit or
  certification exists.
- "AI" for deterministic rules. Say "on-device explainable rules" or "insight engine".
- "Diagnose", "screen", "treat", "cure", "risk score", "PCOS score", "probability", or
  "fertility prediction".
- "Clue/Flo parity" or any competitor claim not backed by a file in `research/` or
  `docs/REA_*`.
- "Store-ready" or "launched". The name is a working title and the store listing does
  not exist.

When in doubt, delete the claim. A smaller true sentence is better than a bigger false
one. If you change user-facing copy, run the banned-phrase tests and update
`docs/CLAIM_AUDIT.md` if the approved wording changes.

### Partner mode wording

Partner mode is **opportunistic same-Wi-Fi LAN transfer with manual re-share**, not
continuous sync, not remote access, and not cloud backup. Revocation stops future sharing
on the device; it cannot recall data a partner already saw. The transport is authenticated
with X25519 + HKDF-SHA256 + AES-256-GCM and an 8-character verbal confirmation; the
socket is LAN-only by authentication, not by a strict subnet filter. Do not describe it as
end-to-end encrypted cloud sync, because there is no cloud.

---

## 8. Security

There is **no formal security policy, audit, or bug-bounty programme yet**. Do not open a
public issue containing an exploitable partner-protocol, cryptography, database-key, or
lock-screen flaw. Use GitHub's private vulnerability reporting on the repository if it is
enabled; otherwise contact the maintainer directly and give them a chance to fix it
before disclosure. There is no formal response SLA.

In scope:

- Partner pairing, key exchange, transport, consent, and revocation.
- SQLCipher key generation, storage, migration, and start-fresh behaviour.
- App lock and lockout persistence.
- PDF/share handoff and any path that could leak data to another app.
- Health Connect import and permission handling.
- Dependency and build supply chain.

Never commit keystores, `key.properties`, `.env` files, tokens, or signing passwords. The
release keystore lives in GitHub Actions secrets; local builds fall back to debug signing
only for development.

---

## 9. Pull request checklist

Copy this into the PR description:

```markdown
## What changed

## Why

## Privacy and claims
- [ ] No new network call, analytics SDK, ad SDK, or permission
- [ ] No health data in logs, URLs, notifications, or error messages
- [ ] User-facing copy checked against docs/CLAIM_AUDIT.md
- [ ] Partner-mode changes keep the five-field allowlist and consent copy accurate
- [ ] No new medical/diagnostic/screening/fertility claim

## Tests
- [ ] `dart format lib test`
- [ ] `flutter analyze` — no issues
- [ ] `flutter test` — passes
- [ ] Added/updated tests for the behaviour change
- [ ] Goldens regenerated on Flutter 3.47.6 and visually inspected (if UI changed)

## Risk
- [ ] Database migration considered and tested (if schema changed)
- [ ] Backward compatibility / deep links considered
- [ ] Docs updated (architecture, feature matrix, roadmap, privacy, claims)

## Screenshots
```

Keep PRs small enough to review. If a PR touches privacy, health claims, or the partner
protocol, expect a slower review and more questions. That is the point.

---

## 10. License

Sakhi is MIT-licensed; see [`LICENSE`](../LICENSE). By contributing, you agree that your
contribution is licensed under the same terms.
