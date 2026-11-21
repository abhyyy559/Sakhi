# Roadmap — candidates, not promises

**v0.1 beta (now):** local tracking, encrypted DB, on-device predictions,
reminders, app lock, Health Connect read-only import, consent-controlled
partner summary, doctor PDF, redesigned screens + motion system. Distributed as
a sideload APK. No store listing.

Everything below is a **candidate for a future version**, not a commitment.
Each item needs its own design, test plan and release decision.

## v0.2 — finish the beta properly
- Two-phone partner-mode verification (pairing, re-share, revoke) on real devices.
- Real-device reminder delivery across sleep/restart/timezone changes.
- Cold-start performance pass on a low-end Android phone.
- Rename + trademark/store availability search, then a single identifier update.

## v0.3 — data ownership and resilience
- Explicit in-app export/import of an encrypted backup the user controls.
- "Erase & start fresh" walkthrough with clearer key-loss messaging.
- Localization for Hindi and other Indian languages.
- Accessibility audit: larger type, talk-back labels, reduced-motion paths.

## v1.0 — store-ready release
- Play Store listing after the rename, signing key in CI secrets, privacy
  labels and a documented data-safety form (no data collected).
- Physical-device test matrix and a published test report.
- Promote the beta to stable only after the above are actually done.

## Explored, deliberately not shipped yet
- **BYOK AI insights:** user's own key talks directly to their provider. Not
  implemented; would require careful privacy copy ("data goes to your chosen
  provider"), so it is not in this beta.
- **Cycle Echo:** shipped in this beta as an on-device explainable engine.
  Future work is deeper evidence views and user-controlled export — not a
  cloud model.
- **MCP/commerce bridge:** schema stub only; no agent control, no checkout.
- **Cloud sync:** contradicts the privacy model; not planned.
- **Fertility/medical claims:** out of scope by design.
