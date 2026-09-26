# Research brief: commerce deep-links + partner-pairing transport

Date: 2026-09-26
Scope: two open items from the Sakhi blueprint, researched before any planning or code.
Standing rules honored: Sakhi is privacy-first, on-device, free-forever — no accounts, no cloud,
no analytics, no ads, no paid features (Abhiram's 2026-09-26 business-model decision).

---

## A. Commerce deep-links (period products, India)

Principle from the blueprint: links OUT to retailers, never in-app ordering, never an in-app
store. Sakhi must not handle carts, payments, or addresses.

### Which retailers support product deep-linking

| Retailer | Approach | Notes |
|---|---|---|
| Amazon.in | Plain `https://www.amazon.in/dp/{ASIN}` web links; on Android the Amazon shopping app (`com.amazon.mShop.android.shopping`) intercepts its own links when installed. Deterministic app-open via Android intent URL with browser fallback | Custom-scheme/intent pattern is community-documented, not an official public Amazon.in deep-link API; test per release |
| Flipkart | Same pattern: plain `https://www.flipkart.com/.../p/{id}` links; app package `com.flipkart.android`; Android intent URL with `S.browser_fallback_url` for graceful fallback | Share links from the Flipkart app are web URLs — the same links Sakhi would use |
| Blinkit | No verified public custom URI scheme found. Use plain `https://blinkit.com` product URLs and rely on Android app-link interception | Quick-commerce fit is excellent for "need pads tonight" moments, but linking is web-first |
| Nykaa | No verified public custom scheme found. Plain web product URLs | Relevant for cups / intimate-care products |
| 1mg / PharmEasy | Plain web URLs (same treatment) | Relevant for pain relief |

Recommended implementation pattern (Android, the primary target): fire a plain `https://`
product URL through `url_launcher` in **external** mode (never an in-app WebView — see
"What NOT to do"). Android resolves verified app links to the retailer's app when installed
and falls back to the browser otherwise. For Amazon/Flipkart specifically, an explicit
`intent://...#Intent;package=...;scheme=https;S.browser_fallback_url=...;end` URL gives a
deterministic app-or-browser outcome without a disambiguation dialog.

### Affiliate vs plain links — recommendation: PLAIN

- Amazon Associates India exists (`affiliate-program.amazon.in`); Health & Personal Care
  paid ~4.7% in the August 2026 fee schedule cited by affiliate press. Flipkart's affiliate
  program exists at roughly 1–12% by category. So the money is real but small: at a
  ₹300 average order and 4.7%, Sakhi would earn ~₹14 per purchase — meaningful only at
  very large scale.
- Trust cost is disproportionate to the revenue. Affiliate links work by **link
  decoration** — tracking parameters (`tag=`, `affid=`, `utm_*`) appended to the URL that
  tell the retailer exactly which app, campaign, and click the user came from (MDN web
  privacy docs describe this mechanism explicitly). For an app whose entire brand is
  "your cycle data never leaves your phone," decorating outbound links with trackers is
  a brand contradiction, even if cycle data itself is never transmitted.
- Users notice: URL-cleaning tools that strip exactly these parameters are a growing
  category, and privacy-conscious users distrust decorated links on sight.
- Disclosure burden: affiliate relationships require clear, up-front disclosure (India's
  ASCI influencer guidelines and the US FTC's endorsement rules both require it). A
  disclosure banner inside a privacy-first health app would read as an ad — because it is one.
- Abhiram's model decision rules this out twice over: **no ads, no paid features, and
  no feature gating**. Affiliate commerce is advertising by another name.

**Recommendation: ship plain, undecorated product links.** Zero tracking params, zero
redirect hops. If affiliate is ever reconsidered, it needs its own product decision with
prominent opt-in disclosure — not a quiet implementation detail.

### UX patterns in health apps

- Flo (380M+ users, femtech unicorn) monetizes through **premium subscriptions**, not
  commerce — its shop-equivalent is paywalled features, which Sakhi has explicitly ruled out.
  There is no strong precedent of a top cycle tracker running an in-app product shop;
  commerce-in-health-apps usually appears as content-adjacent "helpful links," not a storefront.
- The pattern that fits Sakhi: a small, clearly-labeled "Need supplies?" section (e.g. in
  Insights or pre-period reminders) with 3–6 hand-picked product categories — pads, tampons,
  menstrual cups, pain relief, heating pads — each row showing the product name, the
  retailer, and a "View in [retailer]" affordance. One tap, out of the app, done.
- Copy must be honest: "These are plain links. We earn nothing and track nothing."

### What NOT to do

1. **No in-app WebView checkout.** Payment credentials inside Sakhi's WebView is a
   security and trust failure; always hand off to the external browser/retailer app.
2. **No link shorteners or redirect services.** Each hop is another party that logs the
   click; some exist solely to add affiliate attribution.
3. **No tracking parameters** (`tag`, `affid`, `utm_*`, `ref=`) on Sakhi's links.
4. **Never put cycle or symptom data in a URL.** No `?symptom=cramps` query params, no
   pre-filled search terms derived from health data. The link target must be a static,
   hand-curated product page.
5. **No auto-navigation.** Links fire only on explicit user tap; never from a notification
   or background trigger.
6. **No implied endorsement or medical claims.** "Popular pain-relief options" is fine;
   "recommended for your cramps" is a medical claim Sakhi must not make.
7. **No price/availability scraping.** Prices change; Sakhi shows no prices, only links.
8. **Don't imply partnership.** No retailer logos presented as endorsements; text names only.

### Privacy copy needed when this ships

"Shop links open in your browser or the retailer's app. Nothing about your cycle ever
leaves Sakhi — these are plain links, we earn nothing from them."

---

## B. Partner-pairing transport decision (no accounts, no cloud)

Requirement: two phones pair with each other — no accounts, no servers, works offline —
as the transport under partner mode. Note the layering: **pairing (transport + trust
bootstrap) is not consent**. Consent scopes (what a partner may see), revocation, and
expiry are a separate product design on top of whatever transport is chosen.

### Options compared

| | QR-code bootstrap | Manual short code | BLE direct (flutter_blue_plus) | Google Nearby Connections | Local Wi-Fi (hotspot / Wi-Fi Direct) | NFC |
|---|---|---|---|---|---|---|
| Fully offline | Yes | Yes | Yes | Yes | Yes | Yes |
| Works on low-end Indian Android | Yes (needs camera) | Yes | Patchy (OEM BLE quirks) | Yes, if Play Services present | Friction-heavy (dialogs, OEM flakiness) | No — hardware missing on most sub-₹15k phones; Android Beam removed in Android 10 |
| Permissions UX | Camera (one-time, understood) | None | BT scan/connect/advertise (Android 12+) — scary set | Location must be ON + location permission — scariest prompt of all | Location + Wi-Fi dialogs | None, but irrelevant |
| Flutter maturity | High (`qr_flutter` + `mobile_scanner`, both maintained) | Trivial | Medium (complex GATT code is yours to write) | Medium (`nearby_connections` on pub.dev is Android-only and lives on community forks — maintenance risk) | Low (hand-rolled sockets + platform channels) | N/A |
| Implementation effort | Low | Very low | High | Medium | High | — |
| Range | Line of sight (one scan) | Human relay (any distance) | ~10–50 m | ~10–100 m (auto-upgrades to Wi-Fi) | ~50 m | ~4 cm |

### Analysis

- **QR code is the trust bootstrap, not the data channel.** The established pattern
  (2FA setup, WhatsApp Web, and documented pairing protocols) is: Device A shows a QR
  containing a single-use public key / nonce with a 5-minute expiry; Device B scans it;
  both screens show a short confirmation code the users verbally verify (Signal
  safety-number style). The QR solves *authentication* ("am I pairing with the phone in
  front of me?") with zero radios and one familiar permission.
- **Google Nearby Connections is the best-fit data transport.** It is a Play Services API
  built exactly for this: fully offline P2P, automatically picks Bluetooth / BLE / Wi-Fi,
  connections are encrypted, and the `P2P_POINT_TO_POINT` strategy matches 1:1 pairing.
  The Flutter plugin (`nearby_connections`, pub.dev) supports bytes and files on Android.
- **Caveats on Nearby Connections, recorded honestly:**
  1. Requires Google Play Services — fine on the vast majority of Indian Android phones,
     but not on de-Googled devices; needs a documented fallback.
  2. Requires Location/GPS to be switched ON for discovery — the single worst permission
     prompt for a privacy-first app. Needs careful rationale copy ("Location is used only
     to find your partner's phone nearby. It never leaves your device.").
  3. The Flutter plugin is community-maintained across forks (original repo vs
     mg-lsj / khylenko forks) — evaluate maintenance status at implementation time and
     be prepared to write a thin platform channel instead.
- **BLE direct is the "maximum control, maximum pain" option.** GATT server/client roles,
  MTU chunking, Android 12+ runtime Bluetooth permissions, background restrictions, and
  OEM-specific flakiness make it a multi-week testing burden for a two-phone pairing flow.
  Not recommended as v1.
- **Local Wi-Fi (hotspot/Wi-Fi Direct/NSD)** avoids Play Services but replaces one
  problem with three: Android 10+ restricts programmatic hotspot control (system dialogs),
  Wi-Fi Direct group negotiation is flaky across OEMs, and the UX is a multi-dialog maze.
- **NFC is ruled out** as a primary transport: hardware is absent on most budget phones
  in the Indian market (NFC typically appears at ~₹20k+), and Android Beam was removed in
  Android 10.
- **Manual short code** (6-digit, single-use, 5-minute expiry, rate-limited) is the right
  **fallback** for broken cameras / no-camera devices — cheap to build, works over any
  human relay (read aloud, SMS, WhatsApp).

### Recommendation

**QR-code trust bootstrap + Nearby Connections transport, with manual 6-digit code fallback.**

1. Pairing screen A: "Show my code" → QR with single-use keypair/nonce, 5-min expiry.
2. Pairing screen B: "Scan partner's code" → camera scan → both phones display a
   4-word/6-digit confirmation to verbally verify → encrypted Nearby Connections channel
   (`P2P_POINT_TO_POINT`) established → pairing keys stored in secure storage.
3. Fallback: "Enter code manually" for devices without a working camera.
4. Explicitly out of scope for the transport decision (but required before partner mode
   ships): consent scopes, per-scope revocation, pairing expiry/re-pairing, and unpairing
   that provably deletes shared material.

---

## C. BYOK honesty note

**Status: nothing to disclose.** Sakhi currently makes zero network calls and ships no AI
features, so there are no API keys — bring-your-own or otherwise — anywhere in the app.
The honest statement, if ever needed in-app or in marketing, is simply:

"Sakhi works completely offline. There are no AI features and no API keys — nothing to
bring, nothing to leak."

**Revisit triggers** (any of these means this section must be rewritten before shipping):
- Any cloud sync, backup, or account feature.
- Any AI/LLM-powered feature (insights, chatbot, predictions) — key storage, whose key,
  and what data leaves the device would all need disclosure.
- Any third-party SDK that makes network calls (crash reporting, attribution, affiliate
  SDKs — all currently banned by the product rules).
- Note: commerce deep-links (section A) and partner pairing (section B) are the first
  features that touch the network boundary at all — each needs its own honest copy at
  ship time (drafts included above).

---

## Sources consulted (2026-09-26)

- Amazon.in / Flipkart deep-linking: community implementation write-ups
  (github.com/kavanaghpatrick/dhm-guide-website/issues/116; blog.linko.me/amazon-mobile-deep-linking/;
  blinkurls.com/blog/best-url-shorteners-india-flipkart-shopee-deep-linking)
- Amazon Associates India fee schedule (Aug 2026, via rohansharma.blog) and program
  roundups (affiliate-program.amazon.in; aimindia.in; shopify.com/in/blog)
- Affiliate-link privacy mechanics: MDN Web Docs "Privacy" (link decoration / redirect
  tracking); cside.com affiliate-tracking security analysis
- Flo monetization/strategy: TechCrunch ($200M raise interview), Medium product analyses
- Nearby Connections: Google developer docs (developers.google.com/nearby/connections/overview);
  pub.dev/packages/nearby_connections and its community forks (mg-lsj, khylenko)
- QR pairing patterns: PairSync PRD, nova-exe device-pairing protocol docs (GitHub)
- NFC on budget Indian phones: mysmartprice / accio / techlusive price-list roundups
