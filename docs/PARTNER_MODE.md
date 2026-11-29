# Partner mode — honest scope

## What ships today

Partner mode is **local-first**, not internet. It shares a small, user-chosen
summary with a trusted person **over the local Wi-Fi network**, end-to-end
encrypted, with revocable consent. It is **not** a cloud account, not a medical
feature, and not cross-internet sharing.

Canonical references: `docs/research-partner-mode.md`,
`docs/ARCHITECTURE.md`, `docs/PRIVACY_ARCHITECTURE.md`.

## Requested change: "not only local Wi-Fi; work on anything like Flo"

**Not built.** Honest analysis, not a claim.

To work on any network like other apps, partner sharing would need an **optional
cloud relay/backend + accounts/identity + a mailbox**, because two phones are
not on the same network. That collides with hard-won promises:

- Today: **no server, no account, no cloud default.** Partner is peer-to-peer
  on local Wi-Fi.
- **E2EE sync + readable sharing + server-side processing + “no data stored”
  cannot all be true.** A relay would store (at least) ciphertext + metadata
  (account/device id, blob size, timestamps); a readable/presence/notification
  layer would store more.
- **Not medical.** A partner feature must not imply medical monitoring,
  contraception advice, or fertility tracking of someone else.
- The user you'd share with must also **consent**; you can't make sharing work
  "on anything" while keeping it invisible to them.

## If this is a real requirement

It is a **scope + privacy architecture decision**, not a bug fix. Honest options:

1. **Keep local Wi-Fi E2EE** (today; simplest privacy).
2. **Add optional cloud partner relay** as a **separate opt-in**, E2EE ciphertext
   where possible, clearly labelled, off by default, with accounts + consent +
   revocation + deletion; **not** claimed “no data stored.” Requires backend +
   human accounts/secrets + security review (`docs/CLOUD_SETUP.md`). **Not
   built; not promised.**
3. **Hybrid:** local Wi-Fi today + optional internet relay later; keep the
   local path honest.

We will **not** silently change partner-mode copy to claim internet sharing.
The app, landing, and docs continue to say **local Wi-Fi only** until (2) is
built, verified, and honestly relabelled. Testing with friends on a real
Android device is user-driven; partner sharing has not been verified on two
real devices here.
