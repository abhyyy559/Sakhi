# Claim audit — what we can and cannot say

Applies to README, landing page, in-app copy and the beta launch video.
Verdicts are about **current code**, not marketing ambition.

| Claim | Verdict | Say instead |
|---|---|---|
| "No account, no cloud, no analytics, no ads" | TRUE | Keep. No analytics/ad SDKs exist in `pubspec.yaml` or `lib/`. |
| "Your data never leaves your phone" | FALSE as written | "Your data stays on your phone **unless you explicitly use partner mode** to share a 5-field derived summary over Wi-Fi." Fix all occurrences, including Settings and Insights PDF copy. |
| "Zero data retention" | FALSE | "We retain no copy on any server. Your logs are kept on your device until you delete them." |
| "100% on-device" | MOSTLY TRUE | "All tracking and prediction is on-device. The only outbound path is the optional partner summary." |
| "Encrypted at rest" | TRUE, with precision | "SQLCipher-v4-compatible SQLite3MultipleCiphers, key in OS Keystore/Keychain." Do not say Zetetic SQLCipher. |
| "Bank-grade / military-grade / unbreakable" | FALSE | Remove. No security certification or audit exists. |
| "Nothing leaves" / "Nothing synced" | OVERSTATED | Add the partner-mode exception. |
| "Your PDF never leaves the phone" | FALSE as written | "The PDF is made on-device; once you share it, you control where it goes." |
| "FIGO-aligned flags" | TRUE with limit | "Rules follow FIGO-style thresholds, insights only; not a diagnosis." |
| "Hormone phases / levels" | NEEDS CARE | "Typical patterns, not measured levels — Sakhi does not test hormones." |
| "Predictions are accurate" | UNPROVEN | "Estimates from your logged dates; accuracy on real devices is still being checked." |
| "Doctor-ready summary" | TRUE | "A clean PDF of your logged history — not a medical record or diagnosis." |
| "Works offline" | TRUE | Keep. |
| "X25519 + AES-256-GCM partner mode" | TRUE | Add "HKDF-derived key, verbal code confirmation, LAN only, manual re-share." |
| "One-tap revoke deletes keys" | TRUE locally | "Stops future sharing on your device; cannot recall what a partner already saw." |
| "Store-ready / released" | FALSE | "Public beta, sideload APK only; rename + trademark search outstanding." |
| "Zero bugs / production perfect" | FALSE | "Beta: 240 tests pass, analyzer clean; physical two-phone and device-reminder QA pending." |

## Rules for the launch video and all future copy

1. Use **beta**, not "launch/live/final" when referring to availability.
2. Never imply medical advice, diagnosis, fertility guarantee or contraception.
3. Never claim zero retention, unbreakable security or guaranteed accuracy.
4. Show the privacy model as a diagram: phone → encrypted DB → optional LAN
   summary to one partner → no server anywhere.
5. Label anything not yet verified as "planned" or "in testing".
