# Roadmap — targets, not promises

**Status:** public beta, Android-first, sideload APK. **No store release.** "Sakhi" is a
working title; the rename and trademark/store search are outstanding.

This roadmap has one rule: **“Shipping now” means verified in the code and reachable in
the beta.** An idea, a design doc, a competitor feature, or an uncommitted file does not
count. Everything else is a target or a candidate, not a commitment.

> **Dates.** Beta 1 is targeted for **Q1 2027**. That is a target, not a promise. The
> “Later” column has **no date** on purpose. We will not invent dates to look organized.

---

## The three columns

| Shipping now — verified in code | Beta 1 — target Q1 2027 (target, not promise) | Later — no date |
|---|---|---|
| **Local period tracking** — start/end, flow, calendar, history | Shipped in beta — ranked insight feed is live in Insights (on-device scoring, evidence, confidence, diversity cap) | **Optional cloud sync/backup** — E2EE, client-held keys, opt-in, local mode stays complete |
| **Daily log** — mood, energy, sleep, 12 symptoms with severity plus user-defined symptoms, notes | **Surface health context** — pregnancy/condition context as *context, not diagnosis*; pause predictions during pregnancy; no new medical claims | **Community** — only as a separate server-readable product with identity and moderation; never inside the E2EE sync path |
| **Stats and predictions** — average cycle/period, range, variation, regularity, next period, fertile window, ovulation estimate, phase | Shipped in beta — encrypted local export/import (see Shipping now) | **Wearables** — direct read-only integrations (Oura/WHOOP/Fitbit/Apple Watch) if the APIs and privacy review allow |
| **Cycle Echo** — rule-based, on-device patterns with exact logged days as evidence | **Two-phone partner QA** — pairing, re-share, revoke, expiry on real devices; verify interface selection | **iOS parity** — HealthKit, signed device build, App Store process; requires an Apple account |
| **FIGO-style irregularity flags** — six-cycle gate, adolescent guard, insights only | **Real-device reminders** — delivery across sleep, restart, timezone changes; document drift | **3D education** — anatomy/cycle education with an accessible 2D fallback; no diagnosis |
| **Hormone phase education** — typical patterns, explicitly not measured levels | **Cold-start and low-end Android performance** — measure, then fix | **Partner commerce links** — disclosed retailer links, no health data in URLs, no in-app checkout, no ads/tracking |
| **Local reminders** — period, fertile window, PMS check-in, log nudges, partner expiry; per-kind on/off switches; discreet default; inexact scheduling | **Hindi localization + accessibility audit** — string extraction, TalkBack, large type, contrast, reduced motion | **On-device model** — optional, trained on the user's own data, no cloud; beta label and limits |
| **App lock and discreet notifications** — PIN + biometrics; lock-screen previews hide cycle detail by default | **Rename/trademark/store availability search** — one approved identifier pass if a name is chosen | **Pregnancy/TTC/perimenopause modes** — only with clinical review, not copy alone |
| **Partner mode** — LAN, five derived fields, X25519 + HKDF-SHA256 + AES-256-GCM, QR/manual pairing, expiry, revoke, local audit | **Partner protocol security review** — threat model, subnet enforcement, revocation tests, docs | **Fast-track import** — local CSV; no claim of Clue/Flo compatibility |
| **Health Connect read-only** — steps, sleep, hydration, exercise; no write-back | **Claims and privacy docs refresh** — update `CLAIM_AUDIT`, `PRIVACY_ARCHITECTURE`, and this roadmap with what actually shipped | **More languages** — after Hindi, based on demand and review capacity |
| **Doctor PDF** — on-device, user-initiated share; not a medical record | **Full test/CI hygiene** — keep analyzer/tests green; stabilize goldens on the pinned Flutter version | **Localization infrastructure** — pluralization, date/number formats, RTL readiness |
| **Supplies links** — plain Flipkart category URLs, external browser, no affiliate/tracking, no health data |  |  |
| **Encrypted local backup** — passphrase-sealed export file (AES-256-GCM + PBKDF2); merge or replace restore with preview; partner keys never included |  |  |
| **Encrypted database** — SQLCipher-v4-compatible SQLite3MultipleCiphers; per-install key; fail-closed; key-loss flow |  |  |
| **No account, no cloud, no analytics, no ads** — verified in manifest, pubspec, and source |  |  |
| **Roles** — tracker, supporter (read-only), explorer |  |  |
| **Tests and CI** — unit/widget/golden/repository/crypto tests; APK and iOS-simulator workflows |  |  |

**Not in “Shipping now”:** pregnancy/condition context, local
profile editing, pregnancy/TTC/perimenopause modes,
wearables beyond Health Connect, iOS HealthKit, localization, accessibility audit, store
release, cloud sync, community, and any LLM/AI assistant. Some of these exist as
uncommitted work; that is not shipped.

---

## Shipping now — what the beta actually does

### Core tracking

- Period start/end logging, flow intensity, notes, and deletion.
- Calendar with phase-aware painting; the menstrual phase respects the user's own logged
  bleed length instead of always painting five days.
- Daily log: mood (1–5), energy (1–5), sleep hours, 12 canonical symptoms with severity
  (1–4), and free-text notes.
- Cycle stats: average cycle, average period, shortest/longest, variation, regularity
  label, cycle count, history rows.
- Predictions: next period, fertile window, ovulation estimate, and phase. These are
  **estimates from logged dates**, not guarantees, not fertility/contraception advice.

### Insights and education

- **Cycle Echo** at `/echo`: patterns from the user's own logged days, with the exact
  dates and values as evidence. Rule-based; no probability, risk score, diagnosis, or
  hormone measurement.
- **FIGO-style irregularity flags**: infrequent, frequent, highly variable, long gaps.
  Require at least six complete cycles; skipped for adolescents or undisclosed age; never
  a diagnosis, screening, or contraception claim; never leak to notifications, lock
  screen, widgets, or partner auto-share.
- **Hormone phase education**: typical estrogen/progesterone/LH/FSH/testosterone patterns
  by phase, labelled as typical patterns, **not measured levels**. Sakhi does not test
  hormones.
- **Symptom counts** and cycle history on Insights.
- **Doctor PDF**: on-device summary of the user's own logs; sharing is the user's choice;
  not a medical record or diagnosis.

### Privacy and security

- Encrypted database at rest: SQLite3MultipleCiphers in SQLCipher-v4-compatible mode;
  per-install 256-bit key in Keystore/Keychain; fail-closed if the cipher is unavailable;
  crash-safe plaintext migration; key loss is unrecoverable by design.
- No account, no cloud, no analytics, no ads, no tracking SDKs, no billing, no FCM.
- App lock: 4-digit PIN (salted SHA-256 hash) + optional biometrics; device-credential
  recovery removes the lock, not the data.
- Discreet notifications by default; local scheduling only; inexact alarms; no
  `SCHEDULE_EXACT_ALARM`.
- `allowBackup="false"`; no OS cloud backup of the database or preferences.

### Partner mode

- Off by default; one active connection; LAN TCP only; one snapshot at a time.
- Five derived fields (period dates of the current cycle, fertile window, ovulation day,
  PMS window, next-period estimate); raw logs/symptoms/moods/notes are never shareable.
- X25519 ECDH + HKDF-SHA256 + AES-256-GCM; 6-char session code; 8-char verbal
  confirmation; QR or manual bootstrap.
- Explicit expiry; no auto-renewal; local revoke deletes keys; cannot recall what a
  partner already saw; append-only local audit with payload hashes, not payloads.
- **Known beta limitation.** The app selects a private IPv4 interface and checks the peer key.
  Matching subnets still need verification on real devices.

### Health Connect

- Android only; read-only steps, sleep, hydration, exercise.
- No write permissions, no write-back; manual logs remain the source of truth.
- Imported records are labeled by source and deduplicated; display-only context.

### Distribution and quality

- Android arm64 release APK built in CI with release signing; iOS simulator app built in
  CI (no signing, no device).
- Unit, widget, golden, repository, crypto, and partner tests; analyzer clean.
- MIT open source; the privacy claims are inspectable.
- **Not shipped:** Play Store listing, App Store listing, production support SLA, real-device
  QA sign-off for partner/reminders.

---

## Beta 1 — target Q1 2027 (target, not promise)

Beta 1 is about **finishing the beta properly**, not adding every competitor feature.
The target quarter is a planning target; it moves if the evidence moves.

### 1. Ranked insight feed

**Why:** the Insights page is still mostly static stat cards. The on-device scoring module
(`insight_engine.dart`) exists in the working tree but is not wired to the UI.

**Scope:**

- Wire `buildInsightFeed` into the Insights screen (or a dedicated feed section).
- Keep the documented score: `relevance × novelty × confidence × recency`, with
  `confidence` weights `early 0.45`, `emerging 0.70`, `clear 0.90`, and recency
  `clamp(1 / (1 + ageDays / 45), 0.2, 1.0)`.
- Every card shows evidence, a confidence label, and “not medical advice.”
- Diversity cap: at most two cards per category, at most six cards.
- No diagnosis, probability, risk score, hormone measurement, or causal claim.
- Tests: presence/absence gates, ranking order, banned phrases, empty state.

**Exit criteria:** the feed is reachable, tested, and does not contradict Home, Calendar,
Cycle Echo, or the doctor PDF. If it cannot meet the honesty bar, it stays out.

### 2. Health context (pregnancy / self-reported conditions)

**Why:** users ask for pregnancy and condition-aware context, and predicting a period
during pregnancy is dishonest.

**Scope:**

- Surface the existing self-reported context (pregnancy; PCOS, endometriosis, fibroids,
  thyroid condition, breast cancer history) with explicit “context, not diagnosis” copy.
- Pause period/fertile-window predictions during pregnancy.
- Change movement/education suggestions only where there is a clear, general-information
  reason; no condition-specific treatment advice.
- No risk score, no “PCOS probability,” no inferred condition.
- Clinical/copy review before release.

**Exit criteria:** the feature is opt-in, local-only, reversible, and cannot be mistaken
for a diagnosis. If clinical review is not available, ship only the “pause predictions”
part and keep the rest out.

### 3. Encrypted local export/import

**Why:** a lost phone currently means lost logs. The doctor PDF is not a backup.

**Scope:**

- Export a single encrypted archive with a user-set passphrase (or a generated recovery
  key shown once).
- Include cycles, daily logs, symptoms, and settings needed to restore; exclude partner
  private keys by default.
- Import on a new install with explicit “replace or merge” semantics and a dry-run
  summary.
- No cloud, no account, no analytics.
- Test restore on a clean install and on a corrupted/truncated archive.

**Exit criteria:** a user can move their data to a new phone without a server, and a
failed restore cannot silently destroy existing data.

### 4. Real-device QA and partner hardening

- Two-phone partner test: pair, share, re-share, revoke, expire, wrong code, interrupted
  transfer.
- Reminder delivery across sleep, restart, timezone change, and Doze.
- Cold-start timing on a low-end Android phone.
- Fix the LAN binding limitation (subnet check or documented constraint) before claiming
  “same Wi-Fi only” as a network guarantee.
- Document results in `docs/DEVICE_QA.md` or a successor.

### 5. Hindi localization and accessibility

- Extract user-facing strings; add Hindi first.
- Do not machine-translate medical/health copy without review; keep the hedged wording.
- TalkBack labels, large-type layout, contrast, and reduced-motion paths.
- Golden tests for the localized layouts that matter.

### 6. Rename and store availability

- Trademark and Play Store/App Store name search on a shortlist.
- If a name is chosen, update `pubspec name`, Android `applicationId`, iOS bundle ID,
  store listing, README, and repo name in one approved pass.
- **No rename without owner approval.** No store submission in Beta 1 unless the rename,
  signing, privacy labels, and real-device QA are actually done.

### Beta 1 exit criteria

- Every Beta 1 item is shipped or explicitly deferred with a reason.
- No known P0 privacy or security defect.
- Partner and reminder QA documented on real devices.
- Export/restore tested.
- `CLAIM_AUDIT.md`, `PRIVACY_ARCHITECTURE.md`, and this roadmap updated to match reality.
- The local-only default still works with no account and no network.

---

## Later — no date

These are candidates, not commitments. Each needs its own design, privacy review, test
plan, and release decision. Some may never ship.

### Optional cloud sync/backup

A cloud mode is only acceptable if it is **opt-in, E2EE, and does not weaken local mode**.
The server would store ciphertext and minimal metadata, never plaintext health logs. Keys
are client-held. Losing the key loses the cloud copy; a server-held recovery key would
break E2EE. See `docs/CLOUD_SETUP.md` for the operational and legal work.

**Not planned:** cloud by default, silent upload, an account requirement for local use,
or server-side AI on E2EE data.

### Community

A readable, moderated community requires a server, identity, content storage, and
moderation. That is incompatible with the current no-server/no-data model. It could only
exist as a **separate product mode** with its own privacy copy, terms, and moderation
staff — not as a feature bolted onto the local tracker. It must never be described as
E2EE or “no data.”

### Wearables

Direct read-only integrations (Oura, WHOOP, Fitbit, Apple Watch, etc.) are candidates.
Health Connect already provides limited Android context. Any wearable integration must
be read-only, opt-in, and clear about what leaves the device to the vendor. No write-back
to a health platform.

### iOS parity

A signed iOS build, HealthKit read-only integration, and App Store process require an
Apple Developer account, signing, and a real-device test matrix. The current iOS artifact
is a simulator build only.

### 3D education

Anatomy/cycle education in 3D is a candidate. It must be general education, not a
diagnosis or a measurement of the user's hormones. It needs an accessible 2D/text
fallback and must not become a data collection surface.

### Partner commerce links

“Need supplies?” links are currently plain, static Flipkart category URLs with no
affiliate parameters and no health data. A future partner commerce program could use
disclosed retailer links, but only if:

- disclosure is clear and not disguised as editorial advice;
- no health data is placed in the URL or shared with the retailer;
- there is no in-app checkout, WebView, or payment handling;
- it does not become targeted advertising or a data-sharing arrangement.

If those conditions cannot be met, it stays as plain links or is dropped.

### On-device model

An optional on-device model trained on the user's own data is a candidate. It must run on
the device, be labeled beta, make no medical claims, and never send data to a cloud. If it
cannot be explained or evaluated, it does not ship.

### Pregnancy/TTC/perimenopause modes

These need clinical review, honest scope, and new copy — not just a label. They are not
“Clue/Flo parity” checkboxes.

### Fast-track import

A local CSV import is a candidate. It must not claim Clue/Flo import compatibility unless
that is actually tested. Imported data must be reviewable before it changes predictions.

### More languages and accessibility

Hindi first; then languages based on demand and review capacity. Localization includes
pluralization, date/number formats, and RTL readiness where relevant.

---

## What we will never do

These are product commitments, not backlog items:

1. **No ads.** No ad SDK, ad ID, sponsored card disguised as advice, or targeted
   advertising.
2. **No selling, renting, or sharing health data.** There is no data to sell in local
   mode. A future cloud mode must not change that.
3. **No diagnosis, treatment, screening, risk score, or hormone measurement claim.** Cycle
   flags are insights, not diagnoses. Hormone views are typical patterns, not measured
   levels. Predictions are estimates.
4. **No cloud by default.** Local mode stays complete, offline, and account-free. No
   silent upload, no background sync, no “sign in to continue.”
5. **No analytics, telemetry, or crash reporting in the app.** We do not need your usage
   data to improve a local tracker.
6. **No paywall on the local tracker.** The core local experience is not held hostage. If
   an optional cloud service exists, it must be separately priced, opt-in, and cancellable
   without losing local data.
7. **No dark patterns.** No fake urgency, no confusing cancellation, no “share to unlock,”
   no pre-checked consent.
8. **No Clue/Flo parity claim.** We will not claim feature parity, clinical validation, or
   “AI like Clue/Flo.” We will describe what we actually built.

---

## Local-first, cloud-optional

The model is simple:

| Mode | Status | Account | Network | Data path | What it can support |
|---|---|---|---|---|---|
| **Local (default)** | **Shipped** | None | None for core | Encrypted DB on device | Tracking, predictions, Echo, flags, reminders, doctor PDF, Health Connect read |
| **Partner (optional)** | **Shipped** | None | LAN only | Derived 5-field summary to one paired device | Partner view; no raw logs; revocable |
| **Cloud sync (optional)** | **Not built** | Optional | TLS to a sync endpoint | Client-encrypted blobs + minimal metadata | Backup/restore, multi-device, if E2EE is preserved |
| **Community (separate)** | **Not built** | Required | Server | Server-readable posts + moderation | Readable community; **not** E2EE, **not** “no data” |
| **Server-side AI** | **Not built** | Required | Server | Server-readable data | Cloud AI; **not** compatible with E2EE or “no data” |

**The invariant:** adding a cloud mode must not change local mode. The app must still
open, log, predict, remind, and export with no account and no network. If a cloud feature
requires breaking that, it is a different product, not an update.

---

## The honest conflict: you cannot have all four

These four claims cannot all be true at the same time:

1. **E2EE sync** — the server cannot read your data.
2. **Readable, moderated community** — the server must read posts to moderate them.
3. **Server-side AI** — the server must process your data (plaintext or a readable
   equivalent) to compute on it.
4. **“No data stored”** — the server stores nothing.

| Combination | Possible? | Why |
|---|---|---|
| E2EE sync + readable community | **No** | If the server cannot read the data, it cannot moderate or render a readable community. |
| E2EE sync + server-side AI | **No** | Server-side AI needs readable input. Client-side AI is possible, but then it is not server-side. |
| Readable community + “no data stored” | **No** | Posts, identities, reports, and moderation records are stored. |
| Server-side AI + “no data stored” | **No** | Data is processed and usually retained for abuse/debugging. |
| E2EE sync + “no data stored” | **Only narrowly** | The server still stores ciphertext and metadata (account ID, device ID, blob size, timestamps). “No plaintext” is not “no data.” |
| All four at once | **No** | At least one claim must be dropped. |

**Current lane:** local-only, no server. That makes “nothing is sent to us; nothing is
stored for us” true. If we add cloud sync, we keep E2EE and drop “readable community” and
“server-side AI” from that mode. If we add a community, it is a separate server-readable
product and we say so. We will not use “E2EE” to describe a community the server can read,
and we will not use “no data stored” to describe a service that stores ciphertext.

---

## How an item moves between columns

An item is promoted only when it has:

1. **A written scope** — what it does, what it does not do, and who it is for.
2. **A privacy/claims review** — what data it touches, what leaves the device, and the
   exact user-facing wording.
3. **A test plan** — unit, widget/golden, repository, crypto, and real-device checks as
   applicable.
4. **An implementation** — committed, reviewed, and reachable.
5. **Evidence** — tests passing, analyzer clean, and a real-device check where the feature
   depends on hardware or the OS.
6. **Docs** — `ARCHITECTURE.md`, `PRIVACY_ARCHITECTURE.md`, `CLAIM_AUDIT.md`, and this
   roadmap updated.

No item is promoted because a competitor has it. “Clue/Flo has it” is not evidence that
Sakhi should build it, and it is never evidence that Sakhi has it.

---

## Explicitly not on the roadmap

- **Clue/Flo feature parity** as a goal. We compete on architecture and honesty, not a
  checklist.
- **Cloud AI in local mode.** Local mode has no network and no server.
- **Ads or data sale.** Not a monetization option.
- **Diagnosis, treatment, screening, or risk scores.** Not a product direction.
- **A readable community inside the E2EE path.** Architecturally impossible; see above.
- **Store release before the rename, signing, privacy labels, and real-device QA are
  done.** A store listing is a distribution decision, not a milestone we can fake.

---

*Not medical advice. Not a diagnostic tool. Public beta, not a store release. Targets are
not promises; dates move when evidence changes. Users choose when to share a partner summary,
a PDF or an encrypted backup.*
