# Sakhi — how it actually works (plain language)

**Status: public beta.** Built and tested, not store-released. Read this before
repeating any claim about the app. No medical advice, no diagnosis, no magic.

## The one-sentence version

Sakhi is a period tracker that keeps your logs in an encrypted database on your
phone, computes predictions locally, and has **no account, no server, no
analytics and no ads**.

## "Database" — where your data lives

- The app uses **Drift over SQLite** — a normal database, stored inside the app
  on your device, not in a cloud.
- The file is encrypted at rest with **SQLite3MultipleCiphers in SQLCipher-v4
  compatible mode** (not the licensed Zetetic SQLCipher binary). The 256-bit
  key is generated once and kept in the phone's **Keystore/Keychain** via
  `flutter_secure_storage`.
- On startup the app opens the database with the key, checks that it can really
  read encrypted data, and refuses to run if encryption is unavailable.
- Tables: `cycles` (period starts/ends), `daily_logs` (mood, energy, sleep,
  notes), `symptoms`, `health_connect_records` (read-only import cache),
  partner consent tables, and a reserved `mcp_actions` table that has **no
  runtime code** yet.
- **Data retention is deliberate, not zero:** your logs stay on the device
  until you delete them. We have no server and keep no copy. "Zero data
  retention" would be false — we don't make that claim.

## "Authentication" — there is no login

- Sakhi has **no accounts, passwords or sign-in**. Nothing is sent anywhere to
  identify you.
- The **app lock** is a screen lock: a 4-digit PIN stored as a salted SHA-256
  hash (never the raw PIN), plus optional biometrics. "Forgot PIN?" requires
  your **device** credential (phone PIN/pattern/biometric) and then removes the
  app lock; it does not recover the PIN.
- An app lock is not encryption and not multi-factor authentication. It stops
  casual glances; the database encryption is the separate protection for data
  at rest.
- If secure storage fails, the app **fails closed** (locks) rather than showing
  your data. That can lock out a user with a degraded keystore; the
  device-credential recovery path is the escape hatch.

## Notifications

- All reminders are scheduled **locally** with `flutter_local_notifications`;
  there is no push server and no device token.
- Types: period-due, fertile-window, daily check-in nudges, and partner-expiry
  reminders. You can turn categories off.
- **Discreet notifications are on by default**: lock-screen previews say
  "Sakhi — a gentle reminder is waiting", not cycle details. Revealing copy is
  opt-in.
- Reminders use your phone's local timezone. If timezone detection fails, the
  app schedules the equivalent UTC instant for each reminder.

## Partner mode

- You explicitly choose up to **five derived fields** (period dates, fertile
  window, ovulation day, PMS window, next-period estimate). Raw logs, symptoms,
  moods and notes are **never** in the payload.
- Pairing uses X25519 key exchange, HKDF-SHA256 key derivation and AES-256-GCM
  encryption, a QR bootstrap and a verbally confirmed code.
- Transfer is **opportunistic same-Wi-Fi LAN TCP**, one snapshot at a time.
  There is no continuous sync, no relay and no cloud. The partner's view is
  read-only and the summary must be re-shared to update.
- Revoking access deletes the stored key and closes any in-memory session on
  this device. It cannot recall a summary already seen on the partner's phone.
- Pair devices on the same private IPv4 network. Firewalls, isolated Wi-Fi clients,
  or a network change can interrupt a transfer. Two-phone verification is pending.

## Health Connect (Android)

- Read-only import of steps, sleep, hydration and exercise for display context.
  The app never writes back to the OS health store.
- Only granted types are queried; data is cached locally in the encrypted DB
  and marked fresh/stale. Disconnect stops further imports and clears the
  cache. You can manage OS permissions separately in Health Connect.
  Manual entries remain the source of truth.

## Doctor PDF

- Generated on-device from your logged history and shared through the OS share
  sheet. A temporary file stays in the app cache so the receiving app can
  read it. Sakhi tries to clear old exports on the next launch. The recipient
  can keep a copy after it is removed from your phone.

## Encrypted backup and restore

Settings can export period history, daily logs and symptoms to a file encrypted
with a passphrase you choose. The system share sheet controls where it goes.
Restore previews the contents and defaults to merging. Choosing Replace
removes existing periods, logs and symptoms in the same database transaction.
Partner keys, device settings and Health Connect imports are excluded.

## Cycle Echo (the differentiating feature)

On-device, explainable pattern engine at `/echo`, reachable from Insights.
It looks only at days **you** logged and reports things like "in your
follicular days, your mood rating averaged X of 5", together with the exact
dates and values used. It has rules, not a black box: plausible cycle lengths
only, a median instead of a mean, and a minimum number of logged days before
it says anything. No cloud, no diagnosis, no risk score, no probability and no
hormone claim — every card says where the observation came from.

## Health claims (deliberately narrow)

- Cycle flags are **insights**, not diagnoses. They need at least six complete
  cycles, are skipped for adolescents/undisclosed age, and carry no risk score
  or probability.
- Hormone screens show **typical textbook patterns**, not your measured hormone
  levels. Sakhi does not test hormones.
- Predictions are estimates from your logged dates and can be wrong. Never use
  this app as contraception or medical advice.

## mcp_bridge

A reserved schema/audit table only. There is **no runtime MCP bridge**, no
agent control or checkout. The supplies section opens ordinary retailer links
in an external app when the user taps them.

## What beta means here

- The logic is covered by automated tests and the release APK builds, but
  **two-phone partner transfer and real-device reminder delivery have not been
  personally verified yet**.
- "Sakhi" is a working title with a name collision; rename/trademark work is
  outstanding, so there is no store listing.
- Feedback and bugs are expected. Do not rely on this beta as your only copy of
  important health information.
