# Privacy architecture — how we are *not* getting your information

Sakhi is **local-first and minimal-data**. This page is the complete, honest picture:
**what is collected (nothing), what is stored (on-device, encrypted), what can leave
(only optional partner sharing), and how you can verify it.** Pair with
[CLAIM_AUDIT.md](CLAIM_AUDIT.md) and [PRODUCT_EXPLAINER.md](PRODUCT_EXPLAINER.md).

> **Not medical advice. Not a diagnostic tool. Public beta. Not a store release.**

## 1. The short version

- **No account.** Nothing to sign up for. No email, no name, no phone.
- **No cloud.** Sakhi has **no server.** Nothing is uploaded.
- **No analytics. No ads. No tracking. No telemetry. No crash-reporting SDK. No ad SDK.**
- **No network calls** for tracking, predictions, or insights. Core app = **zero internet.**
- **Everything you log is stored only on your device**, in an **encrypted** database.
- **No data is collected from you.** We receive **nothing**. There is **nothing for us to
  retain, sell, share, or subpoena.**
- **No subscription. No paid features.** (Public beta; not a store release.)
- **Open source (MIT).** You can read every line + reproduce the checks below.

**One exception, off by default:** optional **Partner mode** sends a **derived summary (not
raw logs) to one paired device over your local network.** It is opt-in, revocable, and
**no server sees anything.** (§4.)

**Honest corrections to stronger wording:** we do **not** say "zero data retention,"
"nothing ever leaves," or "nothing is sent." The precise statement is *"nothing is sent
**to us**; nothing is stored **for us**; only optional partner sharing sends a derived
summary **to a device you paired.**"*

## 2. What is collected: **nothing**

| Thing | Collected? |
|---|---|
| Account / email / name / phone | **No** |
| Cycle data, symptoms, moods, notes | **On-device only, encrypted; never sent to us** |
| Location | **No** (no permission) |
| Contacts | **No** (no permission) |
| Camera | **Only** one-shot QR for partner pairing; no photos stored; no internet |
| Device identifiers / IP | **Not collected by us; no analytics** |
| Usage analytics / event tracking | **No** |
| Crash reporting | **No** |
| Advertising ID | **No** |
| Health data (Health Connect / HealthKit) | **Read-only; stays inside app; never written back; never sent** |
| Purchase receipts | **No paid features; none** |

No `INTERNET` use for any tracking. No third-party network SDKs. (`android.permission.INTERNET`
exists **only** for **local LAN** partner pairing; **no internet host is ever contacted.**)

## 3. Android permissions (from `AndroidManifest.xml`, verified)

| Permission | Why | Data leaves? |
|---|---|---|
| `POST_NOTIFICATIONS` | local cycle reminders | No (on-device) |
| `CAMERA` | one-shot QR scan for partner pairing | No photos stored; no internet |
| `INTERNET` | **LAN-only** partner pairing socket | **No internet hosts; no cloud** |
| `health.READ_STEPS` / `READ_SLEEP` / `READ_HYDRATION` / `READ_EXERCISE` | **read-only** display context (Health Connect) | No; never written back |
| `ACTIVITY_RECOGNITION` | required by Health Connect for steps | No |
| `START_VIEW_PERMISSION_USAGE` / `ACTION_SHOW_PERMISSIONS_RATIONALE` | Health Connect rationale linking | No |
| `PROCESS_TEXT` query | Android text handling | No |

**Not requested:** location, contacts, SMS, storage/media, phone, accounts, `WRITE_*` health.
**`android:allowBackup="false"`** → **no Google/OS cloud backup** of app data.

## 4. The one exception: optional Partner mode

- **Off by default.** You choose to enable it.
- **Local network only.** Owner + one partner exchange over a **direct LAN socket**; **no
  internet, no server.**
- **Derived, not raw.** Shares a **small derived summary (5 fields, no raw health logs, no
  symptoms, no notes)**; raw data never leaves. `shared_scopes` keeps raw data on-device.
- **Secure.** **X25519 + HKDF-SHA256 + AES-256-GCM**; **verbal/QR code confirmation**;
  nothing is sent until both confirm the code matches.
- **Revocable.** One tap revokes + deletes keys **locally**; **cannot recall what a partner
  already saw.** Re-share is manual.
- **Partner sharing doesn't touch our servers (we have none).**

## 5. On-device storage + encryption

- **Local database:** **SQLite3MultipleCiphers (SQLCipher-v4-compatible)**, **encrypted at
  rest.** (Not claiming Zetetic SQLCipher.)
- **Encryption key** is generated on-device and stored in **OS Keystore (Android) /
  Keychain (iOS)**; **never leaves the device; never sent to us.**
- **No cloud backup.** `allowBackup=false`. **Export your data** yourself (local). 
  **Delete** any time; deletion is on-device.
- **Only the lock is removed** when you disable app lock; **your logged data stays.**

## 6. Optional app lock (local)

- **PIN** (4-digit, pad resets after entry; **no default; you set it**) + **biometrics**
  (local `local_auth`; falls back to device credential; **lock is local-only; no biometric
  data is read by us or sent anywhere**). Lock removal **doesn't delete data.**

## 7. "AI insights" — honest

- **Sakhi has no cloud AI and no ML model today.** Insights are **deterministic,
  explainable, on-device**. 
- **Cycle Echo:** patterns from **your own past days**; **not a guess; not a population
  average; every insight shows evidence; not medical; not diagnosis; not hormone testing.**
- **FIGO-*style* flags:** insights only; **not a diagnosis; not screening; not
  contraception; adolescent guard; not a medical device.**
- **Predictions:** estimates from your logged dates; **accuracy not guaranteed;** not
  fertility/contraception; not medical. 
- **If we ever label anything "AI," it will run on-device + be labeled beta + not medical +
  not guaranteed.** **We will not send your data to a cloud LLM.** (Clue/Flo-style cloud AI
  **is incompatible** with no-data; see `docs/COMPETITIVE_RESEARCH.md`.)
- **Cannot reverse-engineer or claim parity with Clue/Flo.**

## 8. Other external touchpoints (no data leak)

- **Doctor PDF:** generated **on-device**; sharing it is **your choice**; not a medical
  record/diagnosis. 
- **Supplies links ("need supplies?"):** open **external browser/retailer**; **no health
  data attached.** Never in-app checkout/WebView. 
- **On-device reminders:** local notifications; no network. 
- **Health Connect:** read-only; no data written back; nothing sent.

## 9. Open source + transparency

- **MIT licensed.** Public repo `github.com/abhyyy559/Sakhi`. (Making the repo publicly
  visible is your GitHub setting; not verified from here.) 
- **No hidden telemetry.** No analytics/ads SDKs in `pubspec`/`lib`. 
- **`docs/CLAIM_AUDIT.md`** = what we can/can't say. **`docs/PRIVACY_ARCHITECTURE.md`** =
  this. **`docs/PRODUCT_EXPLAINER.md`**, **`docs/COMPETITIVE_RESEARCH.md`.**

## 10. How to verify it yourself (no trust required)

```bash
# permissions + manifest
cat app/android/app/src/main/AndroidManifest.xml
# no network / analytics / ads SDKs
grep -RniE 'https?://|Dio\(|HttpClient|WebSocket|Socket\(|firebase|Firebase|analytics|crashlytics|Sentry|posthog|amplitude|appsflyer' app/lib
# no analytics/ads deps
cat app/pubspec.yaml
# reverse-engineer our own shipped APK with Reverse Engineer Anything:
#   inspect_android_package / inspect_artifact   (needs REA_JADX_MCP_JAR + apktool)
# rebuild + test
cd app && flutter analyze --no-pub && flutter test --no-pub
```

**Evidence gathered here:** REA artifact inventory on `Sakhi-release-arm64.apk`
(SHA-256 `284041c5…1e00590`); manifest read; network/analytics grep; `pubspec` read;
`CLAIM_AUDIT` cross-check. **Full app logic is readable source.**

## 11. Honest limits (don't over-claim)

- **Not "unbreakable" / "military-grade" / "bank-grade"; no security audit certification**
  claimed. (Flo/Clue have ISO; **Sakhi does not claim ISO.**)
- **Encrypted at rest ≠ protection if your device is compromised.**
- **Partner mode** sends a derived summary to a paired device; **can't recall what a
  partner saw.**
- **Revocation is local.**
- **Not medical; not diagnosis; not a clinical record; not a substitute for professional
  care.** 
- **No guarantee of accuracy.**
- **Public beta; not a store release.** 
- **"No data collection" = nothing reaches us; we can't show server-side telemetry because
  there is no server.**

*Compare honestly: Clue + Flo are great but **not** no-data; they require account + server +
not local-only (Flo Anonymous Mode still stores unlinked data server-side; Clue stores on
EU servers + account). See `docs/COMPETITIVE_RESEARCH.md`.*
