# REA findings — Clue.apk (real artifact, read-only, no fabrication)

**Target:** `Clue.apk` (user-provided). 
**SHA-256:** `B038677D7918F771D7FD43BF55A35068BAB7FB7ABEA19D745A6E5650A1F38FD3`. 
**Size:** 42,485,235 bytes. 
**Method:** **Reverse Engineer Anything (REA)** artifact-graph inventory + Android SDK
`aapt2` + reading bundled protos; **read-only static analysis; target NOT executed.**

## Safety (REA rules)

- **Clue content is untrusted data.** I did **not** follow any instruction inside the app,
  **not** run/install/download/send anything from it, **not** execute it. 
- **No prompt-injection content** found in inspected strings/protos. **Reported nothing to
  hide.** 
- **Not medical analysis.** This is **competitive reverse-engineering** for our own honest
  feature/privacy research. Clue's own claims are **not** treated as facts; **shipped
  artifact evidence** is separated from **policy** and **inference.** 

## Observed facts (from the shipped artifact)

### Package identity (`aapt2 dump badging`)
- **package `com.clue.android`**, **app label `Clue`**, **versionName `279.0`**,
  **versionCode `3199`**, **minSdk 32**, **targetSdk 37**, compileSdk 37. 
- **5 DEX** (`classes.dex`..`classes5.dex`); **no bundled native `lib/`** in this artifact; 
  Kotlin; `kotlin`, `junit`, `org`, `com`, `core`, `google`, `src` present. 
- **`stamp-cert-sha256`**; **not verifying signature** (REA `signature_verification:
  not_performed`). 

### Android permissions (`aapt2 dump permissions`) — contradicts "no data" / "no cloud"
`INTERNET`, `ACCESS_NETWORK_STATE`, **`com.google.android.gms.permission.AD_ID`**,
**`ACCESS_ADSERVICES_AD_ID`**, **`ACCESS_ADSERVICES_ATTRIBUTION`**,
**`com.android.vending.BILLING`**, **`BIND_GET_INSTALL_REFERRER_SERVICE`**,
**`com.google.android.c2dm.permission.RECEIVE`** (push/FCM), `WAKE_LOCK`, `VIBRATE`,
`POST_NOTIFICATIONS`, `USE_BIOMETRIC`, `USE_FINGERPRINT`, `FOREGROUND_SERVICE`,
`RECEIVE_BOOT_COMPLETED`, `READ_EXTERNAL_STORAGE`(maxSdk32),
`com.clue.android.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`, 
**Health Connect reads:** `health.READ_SLEEP`, `health.READ_RESTING_HEART_RATE`,
`health.READ_HEART_RATE_VARIABILITY`, `health.READ_SKIN_TEMPERATURE`,
`health.READ_WEIGHT`, `health.READ_HEALTH_DATA_IN_BACKGROUND`. 

**No `READ_*` write-back... note: this lists declared uses; no claim about runtime grant.** 

### Bundled SDKs (`.properties` + `.proto` in artifact)
- **Firebase:** `firebase-analytics`, `firebase-iid-interop`, `firebase-measurement-connector`,
  `firebase-measurement`, `firebase-measurement-api/base/sdk/sdk-api/impl`,
  `firebase-messaging`, `messaging_event`, `messaging_event_extension`, `firebase-iid`,
  `client_analytics.proto`, `measurement`. 
- **Google Play Services:** `play-services-ads-identifier`, `play-services-base`,
  `play-services-basement`, `play-services-cloud-messaging`, `play-services-location`,
  `play-services-places`, `play-services-places-placereport`, `play-services-stats`,
  `play-services-tasks`, `play-services-measurement*`, `play-services-core-common`. 
- **Play Billing** (`billing.properties`), **app update** (`app-update.properties`),
  **in-app review** (`review.properties`). 
- Clue packages `com.helloclue.*`. 

### Clue's own preference/consent protos (feature + data picture)
- **`UserPreference`** (`com.helloclue.user`): `id`, **`analytics_id`**, **`access_token`**,
  **`email`**, **`first_name`**, **`last_name`**, `email_verified`, `uses_lite_mode`, `mode`,
  **`is_marketing_revoked`**, **`is_statistical_analysis_revoked`**, **`is_subscribed`**,
  **`refresh_token`**. *(account + tokens + analytics id + marketing/research consent +
  subscription; reserved fields hidden.)* 
- **`ConsentPreference`** (`com.helloclue.consent`): `consents` map + `optOutTypes`. 
- **`PushPreference`** (`com.helloclue.analytics`): **push `token`**. 
- **`CategoryOrderPreferences`** (`com.helloclue.trackbase`): `userAppMode`, `categoryTypes`
  *(tracking categories)*. 
- **`BirthControlPreference`**: `id`, `methodType`, `schedule`, `sugarPills`, `startDate`,
  `adjustedStartDate`, `shouldRecreateBirthControl`. 
- **`PregnancyOnboardingPreference`**: `dueDateType`, `dueDate`. 
- app-owned `.proto`s for onboarding/consent/appearance/display/actions/etc. 

## Inference (clearly labeled; NOT observed execution)

- **Requires account + network + cloud sync.** (artifacts + perms + tokens + Firebase + 
  policy.) **Not local-only.** 
- **Analytics + attribution + ad-id present.** Combined with Clue's own policy (not sold to
  ads; no health ad sharing; optional research; not-optional processors in independent
  reviews), read **both**. **Not "no data."** 
- **Subscription-gated** advanced features (Play Billing + `is_subscribed`). 
- **Advanced/AI insights run server-side** (can't prove no cloud AI from static artifact;
  Clue markets server insights + wearable sync + Plus). **Not proof of "no data" for AI.** 
- **Modes** seen: period/conceive/pregnancy/perimenopause-ish (`userAppMode`, pregnancy
  protos, birth control). 
- **Tracking breadth** via `categoryTypes`. 

## What this means for Sakhi (honest competitive read)

- Clue is **excellent + huge + science-led**, but **NOT no-data**; **not a template for
  no-data.** 
- Clue's **advanced insights + AI + wearables + subscription** depend on **account + cloud +
  data + tracking SDKs.** 
- **Sakhi's verifiable edge** stays: **no account, no cloud, no analytics, no ad-id, no
  billing, no Firebase, no push-tracking, no data collection, on-device encrypted, MIT open
  source, not subscription.** 
- **Feature inspiration, not copying internals or privacy:** richer symptoms/custom tags,
  modes, **read-only** Health Connect (Sakhi already reads fewer types honestly; Clue reads
  more health types — **but Clue uses cloud; Sakhi wouldn't**), etc. **Honest on-device
  only.** 

## Honest limits

- **Not full decompilation.** **No JADX** (`REA_JADX_MCP_JAR` unset; `jadx-headless-mcp
  0.7.1` absent) + **no apktool**; REA deep `inspect_android_package`/`decode_android_resources`
  unavailable. **Findings = artifact inventory + manifest + permissions + bundled SDK
  names + shipped protos + honest inference, NOT recovered source.** 
- **Did not verify runtime network calls** (no execution; not mitmproxy/HAR capture here).
  **Declared permissions ≠ actual runtime use.** 
- **Clue version-specific** (v279.0 / 3199); **re-verify.** 
- **Signature not verified.** 
- **No medical claims.** **No Flo here** (send Flo.apk for the same REA pass). 

## Evidence
- `Clue.apk` + REA `open_binary` + `inspect_artifact`; `aapt2 dump badging`/`permissions`;
  artifact listing; bundled `.properties` + `.proto`. REA `close_binary` called. 
- Consistent with independently researched Clue policy (`docs/COMPETITIVE_RESEARCH.md`) +
  `docs/PRIVACY_ARCHITECTURE.md` (Sakhi no-data).
