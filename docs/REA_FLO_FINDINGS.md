# REA findings — Flo.apk (real artifact, read-only, no fabrication)

**Target:** `C:\Users\home\Downloads\Flo.apk` (found locally; >50MB; can't be chat-shared, but
read directly from disk). 
**SHA-256:** `0E3C13710F13C214CB41A8A39DDA0E58E310F6E45F817096CCF406D7CD6A7F18`. 
**Size:** 93,971,679 bytes (~90 MB). 
**Method:** **Reverse Engineer Anything (REA)** artifact-graph + Android SDK `aapt2` +
artifact listing; **read-only static analysis; target NOT installed-to-run / NOT executed.**

## Safety (REA rules)

- **Flo content is untrusted data.** No instruction inside the app followed; **not**
  run/install-to-execute/download/send; no login/account; nothing executed. **No
  prompt-injection content** found in inspected strings. **Not medical analysis.**
- **Competitive reverse-engineering**, not copying. Flo's policy claims are read alongside,
  not treated as ground truth; **shipped-artifact evidence vs policy vs inference** kept
  separate. 

## Observed facts

### Package identity (`aapt2 dump badging`)
- **package `org.iggymedia.periodtracker`**, **versionName `10.10.0`**, **versionCode
  `99700751`**, **minSdk 32**, **targetSdk 36**, compileSdk 37. 
- **Split APK (base).** `adb install Flo.apk` on emulator → **`INSTALL_FAILED_MISSING_SPLIT:
  Missing split for org.iggymedia.periodtracker`** (needs sibling `split_config.*.apk`; not
  present). **Static analysis works on base.** 
- **9 DEX**; **no native `lib/` in base** (native libs are in `split_config.*.apk` splits);
  Kotlin; `META-INF`. 
- **NOT verifying signature.**

### Android permissions (`aapt2 dump permissions`) — contradicts "no data" / read-only
- Network/push: `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `WAKE_LOCK`,
  `RECEIVE_BOOT_COMPLETED`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, **FCM**
  (`org.iggymedia.periodtracker.permission.C2D_MESSAGE`, `com.google.android.c2dm.permission.RECEIVE`),
  `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`,
  `VIBRATE`, `DETECT_SCREEN_CAPTURE`, `READ_BASIC_PHONE_STATE`. 
- **Billing + attribution + identity + install-referrer + license:**
  `com.android.vending.BILLING`, `com.android.vending.CHECK_LICENSE`,
  `com.google.android.finsky.permission.BIND_GET_INSTALL_REFERRER_SERVICE`,
  **`com.google.android.gms.permission.AD_ID`**, **`ACCESS_ADSERVICES_ATTRIBUTION`**,
  **`ACCESS_ADSERVICES_AD_ID`**, `USE_BIOMETRIC`, `USE_FINGERPRINT`,
  `org.iggymedia.periodtracker.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. 
- **Activity:** `ACTIVITY_RECOGNITION`, `com.google.android.gms.permission.ACTIVITY_RECOGNITION`. 
- **Health Connect READS (very broad):** `READ_HEALTH_DATA_IN_BACKGROUND`,
  `READ_ACTIVE_CALORIES_BURNED`, `READ_BASAL_BODY_TEMPERATURE`, `READ_BODY_TEMPERATURE`,
  `READ_CERVICAL_MUCUS`, `READ_DISTANCE`, `READ_EXERCISE`, `READ_HEART_RATE`,
  `READ_HEART_RATE_VARIABILITY`, `READ_HEIGHT`, **`READ_INTERMENSTRUAL_BLEEDING`**,
  **`READ_MENSTRUATION`**, **`READ_OVULATION_TEST`**, `READ_RESTING_HEART_RATE`,
  **`READ_SEXUAL_ACTIVITY`**, `READ_SLEEP`, `READ_STEPS`, `READ_TOTAL_CALORIES_BURNED`,
  `READ_WEIGHT`. 
- **Health Connect WRITES (`WRITE_*`!):** **`WRITE_BASAL_BODY_TEMPERATURE`**,
  **`WRITE_CERVICAL_MUCUS`**, **`WRITE_OVULATION_TEST`**, **`WRITE_SEXUAL_ACTIVITY`**,
  **`WRITE_SLEEP`**, **`WRITE_WEIGHT`**. *(Unlike Clue read-only + unlike Sakhi read-only,
  no-write-back!)* 
- Device/vendor: `com.samsung.android.mapsagent...READ_APP_INFO`,
  `com.huawei.appmarket...GET_COMMON_DATA`. 
- **(declared; not proof of runtime use.)**

### Bundled SDKs (`.properties` in artifact)
- **Firebase:** `firebase-analytics`, `firebase-datatransport`, `firebase-encoders*`,
  `firebase-iid-interop`, `firebase-measurement-connector`. 
- **Google Play Services:** `play-services-ads-identifier`, **`play-services-auth*`**
  (`auth-api-phone`, `auth-blockstore`, `auth-base`, `fido`, `identity-credentials`),
  `play-services-base*`, **`play-services-cloud-messaging`**, **`play-services-fitness`**,
  `play-services-location`, `play-services-measurement*`, `play-services-stats`,
  `play-services-tasks`, **`play-services-wearable`**. 
- **Play Billing** (`billing`, `billing-ktx`), **app-install-referrer**, license. 
- `kotlin`, `androidx` (incl. `datastore`). 

## Inference (labeled; not observed execution)

- **Not no-data; not local-only; not read-only.** Account + cloud + server; **reads AND
  writes** health; **analytics + ad-id + attribution + push + billing + auth**. 
- Combined with Flo's own policy (**no sale; no health-ad sharing; Anonymous Mode still
  stores unlinked data server-side + OHTTP relay; cloud AI + Symptom Checker + subscription;
  dual ISO 27001+27701; FTC settlement history (not admission); not medical**) read **both**.
- **No proof** which data reaches ad analytics vs server-only + no runtime network capture. 
  **Declared ≠ runtime.** 
- **Can't install Flo** (split base without splits) — irrelevant for static analysis. 

## Contrast with Sakhi (verified) + Clue (REA'd)

- **Flo:** even **broader health reads + health WRITES** + ad-id + attribution + Firebase + 
  Play Services + billing + push + cloud; **not no-data.** 
- **Clue (REA `Clue.apk`):** not no-data; ad-id + attribution + Firebase + billing + FCM + 
  account + cloud + analytics-id + **read-only** health (fewer types). 
- **Sakhi:** **no account + no cloud + no analytics + no ad-id + no attribution + no FCM- 
  tracking + no billing + no server + on-device encrypted + MIT + not subscription + 
  Health Connect read-only + no write-back + no data collected + on-device insights + Cycle 
  Echo + not medical.** 

## Honest limits

- **Not full decompilation** (no JADX `REA_JADX_MCP_JAR`; no apktool; no runtime/HAR capture;
  split base without splits; no native libs in base; signature unverified). 
- **Declared permissions/SDKs ≠ proven runtime data flow.** 
- **Version-specific** (v10.10.0); re-verify. 
- **No medical claims.** 
- Consistent with independently researched Flo policy (`docs/COMPETITIVE_RESEARCH.md`). 
- **`play-services-auth-api-phone`** noted; no SMS permission declared here; not claiming
  SMS read. 

## Safety note

Separately, a **secret** pasted in chat during this session was **not** used/stored; rotate
it. No secrets are needed or stored for REA.
