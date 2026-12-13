# How Sakhi handles your data

The mobile app keeps cycle history, daily logs, symptoms and imported health
records in an encrypted database on your phone. Tracking and predictions
work offline. Sakhi runs without a backend, sign-in, ads or analytics.

## 1. Sharing is optional

- Partner mode sends up to five derived fields to one paired device.
- A doctor PDF includes selected history. The file is readable by its recipient.
- An encrypted backup includes periods, logs and symptoms. You hold the passphrase.

The app keeps temporary files for sharing and attempts to clear old exports on the next launch. A doctor PDF is readable without a passphrase.
The system share sheet lets you choose the destination for exports. A recipient
or storage provider can keep a copy even after you erase your phone.
See [the product guide](PRODUCT_EXPLAINER.md) for details.

## 2. Information handled by the mobile app

| Thing | Collected? |
|---|---|
| Profile | Optional local display name, avatar or user-selected photo. These live outside the cycle database |
| Cycle data, symptoms, moods, notes | **On-device only, encrypted; never sent to us** |
| Location | **No** (no permission) |
| Contacts | **No** (no permission) |
| Camera | QR pairing uses the live image. The QR scanner does not save photos. |
| Device identifiers / IP | **Not collected by us; no analytics** |
| Usage analytics / event tracking | **No** |
| Crash reporting | **No** |
| Advertising ID | **No** |
| Health Connect on Android | Read-only, with per-type permission. Disconnect clears the imported cache. HealthKit is unavailable. |
| Purchase receipts | **No paid features; none** |

Tracking works offline. The app opens a local network connection for partner sharing. Supplies links open an external retailer in another app when selected. That app receives the visit. The link contains no cycle data.

## 3. Android permissions and dependencies

| Permission | Why | Data leaves? |
|---|---|---|
| `POST_NOTIFICATIONS` | local cycle reminders | No (on-device) |
| `RECEIVE_BOOT_COMPLETED` | restore scheduled reminders after restart | No |
| `USE_BIOMETRIC` | optional app lock | Device authentication result only |
| `CAMERA` | QR scanning for pairing | The scanner does not save a photo |
| `INTERNET` | Direct partner connection | The selected summary goes to the paired device |
| `health.READ_STEPS` / `READ_SLEEP` / `READ_HYDRATION` / `READ_EXERCISE` | **read-only** display context (Health Connect) | No; never written back |
| `ACTIVITY_RECOGNITION` | required by Health Connect for steps | No |
| `START_VIEW_PERMISSION_USAGE` / `ACTION_SHOW_PERMISSIONS_RATIONALE` | Health Connect rationale linking | No |
| `PROCESS_TEXT` query | Android text handling | No |

This table covers the app manifest. Native libraries also contribute
permissions such as network state, wake lock, vibration and fingerprint
access to the packaged APK. The Android scanner includes ML Kit barcode
scanning and Google data transport dependencies. Their presence alone
does not establish what traffic occurs. Verify the release build on a
device before making claims about third-party diagnostics or all network
connections.

The app does not request location, contacts, SMS or health write access.
Android disables automatic backup and excludes cloud backup and device transfer in its extraction rules. Check the resulting behavior on target devices.

## 4. Optional partner mode

- **Off by default.** You choose to enable it.
- **Local network only.** Owner + one partner exchange over a **direct LAN socket**; **no
  internet, no server.**
- **Derived, not raw.** Shares a **small derived summary (5 fields, no raw health logs, no
  symptoms, no notes)**; the partner payload excludes raw log entries.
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
- **No Sakhi cloud backup.** You can export an encrypted archive yourself.
  **Delete** any time; deletion is on-device.
- **Only the lock is removed** when you disable app lock; **your logged data stays.**

## 6. Optional app lock (local)

- **PIN** (4-digit, pad resets after entry; **no default; you set it**) + **biometrics**
  (local `local_auth`; falls back to device credential; **lock is local-only; no biometric
  data is read by us or sent anywhere**). Lock removal **doesn't delete data.**

## 7. Insights

The app uses deterministic calculations on locally logged history.
Cycle Echo shows evidence for its observations. Estimates and pattern flags
are informational. They cannot measure hormone levels or establish a
diagnosis. The beta has no cloud AI integration.

## 8. How to check the implementation

Start with the [feature map](FEATURE_MODULES.md), [claim audit](CLAIM_AUDIT.md)
and [release checklist](RELEASE_CHECKLIST.md). Compare the source manifest
with the packaged permissions after every native dependency change. For
a signed build at the repository root, Android SDK Build Tools provide the
following checks.

```sh
aapt dump permissions Sakhi-release-arm64.apk
apksigner verify --verbose Sakhi-release-arm64.apk
sha256sum -c Sakhi-release-arm64.apk.sha256
```

A checksum establishes that a file matches the published digest. It cannot
show how the app behaves on a device. Check pairing, OS backup, permissions,
and network behavior with synthetic data on the exact build being distributed.
No independent security certification or clinical validation is claimed.
