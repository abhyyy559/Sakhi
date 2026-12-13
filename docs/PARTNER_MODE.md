# Partner mode — honest scope

## What ships today

Partner mode is **local-first**, not internet. It shares a small, user-chosen
summary with a trusted person **over the local Wi-Fi network**, end-to-end
encrypted, with revocable consent. It is **not** a cloud account, not a medical
feature, and not cross-internet sharing.

Canonical references: `docs/research-partner-mode.md`,
`docs/ARCHITECTURE.md`, `docs/PRIVACY_ARCHITECTURE.md`.

## Sharing and updating

1. The tracker chooses the fields and expiry and reviews the preview.
2. On the same private network, the supporter opens Connect and uses the QR
   or the manual pairing details. Both people check the confirmation code.
3. The supporter receives a read-only snapshot. A tracker must explicitly
   share again for changes to arrive. The supporter must accept the update.
4. Revocation on the tracker device stops future transfers with that grant.
   It cannot remove a snapshot another person has already received. The
   supporter can remove the saved share locally.

Older pairings without saved device keys need a new pairing. Remove the old
saved share, stop sharing on the tracker, then pair again and compare codes.
The app does not silently trust a replacement device.

## Network limits

The transfer uses a private IPv4 interface. A private address alone does
not establish that two devices are on the same Wi-Fi subnet. Client isolation,
VPNs and firewall policies can interfere. Verify the two-phone steps in the
[release checklist](RELEASE_CHECKLIST.md) before claiming device support.

Remote sharing would require a separately designed identity and relay service
with its own consent, revocation and retention rules. This beta has no relay,
background synchronization or partner accounts.
