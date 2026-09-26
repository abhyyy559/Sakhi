# Partner Mode — Market Research Brief

**Date:** 2026-09-26
**Feature:** Consent-controlled partner mode for Sakhi (privacy-first, on-device, free-forever cycle tracker, India)
**Status:** Research only. No code written. A fresh reviewer/tester gate and Abhiram's approval are required before any implementation.

---

## 1. Current market: how competitors do partner/sharing modes (2026)

### Flo — "Flo for Partners"
- Partner links a Flo account to the user's via a **unique invite code**; the partner installs Flo and enters the code.
- Partner sees cycle/pregnancy predictions plus "insights and actions they can take to support you" (quizzes, polls, advice content).
- Flo's marketing claims "full privacy controls" and a **"stop sharing" option that immediately revokes partner access to all data** (PR Newswire launch announcement).
- Gated: partner features sit behind **Flo Premium** (~$49.99/yr per third-party comparisons). Requires Flo accounts on both sides and Flo's cloud.
- Trust context: 420M+ downloads (July 2026 figure), post-2021 privacy overhaul (Anonymous Mode via Oblivious HTTP), Mozilla's 2026 re-test found no cycle/symptom data reaching ad/analytics partners. Still: account-based, cloud-mediated, subscription-gated.

### Clue — "Clue Connect"
- Explicit consent checkbox: *"I agree to sharing my cycle data with my Clue Connect connections."* Then a **copyable invite code** sent to the other person out-of-band.
- **Scope-limited by design:** the connection sees basic phases — period days, fertile days, ovulation, PMS — in a simple calendar view. They **cannot** see mood, energy, pain, or any other tracked experiences.
- **One connection at a time; not bidirectional** — you cannot share your cycle and view someone else's simultaneously.
- Not available in Clue Pregnancy mode. Works in Period Tracking, Conceive, Perimenopause.
- Gated: **sharing requires Clue Plus** (~$9.99/mo); merely *viewing* someone's shared cycle is free. Both sides need Clue accounts.

### Others
- **Cycles (iOS):** "Partner Connect" — one of the first; shares predictions + fertile windows with a partner. iOS only, premium tier.
- **Glow:** partner mode exists; **Stardust:** "social sync"; **Ovia:** family sharing (employer-channel product).
- Third-party roundups (2026) consistently note the same cons across all of them: *"just shares data, no relationship advice"*, *"requires the partner to actively use the app"*, *"partner feature is secondary."*

### What's gated or missing everywhere
1. **Every competitor requires accounts + their cloud + a paid tier** to share. There is no accountless, offline-first partner mode on the market.
2. **No competitor offers scope granularity** beyond their fixed data class (Clue's is the narrowest; Flo's is the broadest and vaguest — "updates on your cycle and pregnancy").
3. **No competitor publishes a coercion-safety design** — no documented threat model for reproductive coercion, no panic/exit affordances, no consent-expiry.
4. Partner UX is couple-normative (marketing assumes stable heterosexual couples trying to conceive).

**Sakhi's opening:** an accountless, offline-first, free partner mode with explicit scopes and hard safety guardrails would be a genuine first — and the safety story, not the sharing, is the differentiator.

---

## 2. Gaps and competitor drawbacks

| Drawback | Who | Why it matters for Sakhi |
|---|---|---|
| Paywalled sharing | Flo (Premium), Clue (Plus) | Sakhi is free-forever; partner mode must cost nothing, which is itself a competitive edge |
| Account + cloud required | All | Sakhi has no accounts and makes zero network calls; competitors' architecture can't do what Sakhi can (true offline pairing) |
| Vague or broad scope | Flo ("updates on your cycle") | Users can't tell what's shared; Sakhi should name exact fields |
| One-size scope, no per-field control | All | No app lets the user share "period dates but not fertile window" |
| No consent expiry | All | Sharing is indefinite until manually revoked |
| No coercion threat model | All | Documented nowhere in competitor UX or privacy copy |
| Partner must use the same app, actively | All | Sakhi can do better: partner gets a read-only view, no account, no tracking app install required beyond Sakhi itself |
| Couple-normative framing | Flo especially | Sakhi's framing should be neutral: "someone you trust" (Clue's wording is the better model), not "your husband" |

---

## 3. SAFETY — reproductive-coercion risks and mitigations (critical section)

### The risk, plainly
A partner mode is a surveillance API for intimate partners. Reproductive coercion — controlling someone's sexual/reproductive choices through threats, monitoring, and control — is a recognized form of intimate partner violence (NNEDV/TA2TA, "Reproductive Coercion and Technology," 2022). Technology-facilitated abuse is common: abusers use a victim's phone, shared accounts, and health apps to track status and restrict choices. Period data is specifically called out as a privacy risk vector.

India-specific context (NFHS-5, 2019–21): **32% of ever-married women aged 18–49 have experienced physical, sexual, or emotional spousal violence**; only **14%** of women who experienced physical/sexual violence ever sought help. A newer 2023–24 survey puts ever-married women's experience of spousal physical/sexual violence at 22.3%. This is not an edge case for an India-first app — it is the operating environment.

Critics have made the specific argument against partner-tracking features: one widely-cited feminist critique calls them *"patriarchal surveillance of the female body"* that "reinstates the very thing [these apps] set out to undo," noting apps assume stable relationships and a desire for pregnancy (Smashboard). Whether or not one agrees with the framing, the design lesson is real: **a partner mode must be built so that it cannot be switched on by anyone but the data owner, cannot share more than the owner chose, and can be killed instantly and deniably.**

### How apps and experts mitigate — the pattern library

**A. Consent must be explicit, informed, and separate from setup**
- Clue's model is the baseline: a standalone checkbox with plain-language scope text, *before* any invite code is generated. Consent is a distinct screen, not a toggle buried in settings.
- Health-UX best practice (2026): "make consent granular and reversible… a short, plain-language line at the point of collection beats a privacy policy nobody opens." Name the category, state the purpose, identify what happens next.

**B. Default OFF, always**
- Partner mode must never be suggested during onboarding or enabled by default. The user discovers it; nothing prompts the partner.

**C. Hard scope limits — some data is NEVER shared**
- Clue's precedent: phases yes; mood/energy/pain never. Sakhi should go further: **never share raw logs, symptoms, notes, sexual-activity data, or exact history.** Share only derived summaries (e.g. "period expected in 3 days"), never the underlying dataset. Rationale: a derived summary is useful to a supportive partner and useless to a forensic one.

**D. One-tap, immediate, local revocation**
- Flo's "stop sharing" is the right promise: immediate effect. In Sakhi's offline architecture this is *stronger* than Flo's — revocation deletes the local pairing keys, so no further data can flow, with no server round-trip to trust.
- Honest limitation to state in-app: revocation stops *future* sharing; it cannot delete what the partner already saw or screenshotted. Design around this (see C).

**E. Expiry by default**
- No competitor does this. Sakhi should: shares expire (default 30 days, user-adjustable), with a quiet re-confirmation prompt to the owner only. Expiry converts "set and forget surveillance" into "ongoing affirmative consent."

**F. One connection, owner-visible**
- Clue's "one person at a time" is a safety feature: it prevents silent multi-party surveillance and keeps the mental model simple ("who can see my data right now: one named person").

**G. Deniability and quick exit**
- Standard pattern on intimate-partner-violence resource sites (NNEDV Safety Net guidance): a **quick-exit control** that instantly leaves the sensitive screen. Sakhi already has discreet notifications and app lock; partner settings should live behind the app lock and offer an innocuous-screen escape.
- Pairing flow should be deniable: no SMS/email invite that leaves a paper trail on a shared family plan — QR/manual codes shown on-screen only, nothing sent.

**H. Co-design and expert review**
- Euki (nonprofit, open-source, privacy-first reproductive health app) is the model: co-designed with users with lived experience, legal experts on privacy/reproductive rights, and technical security experts; no data collection at all; PIN protection; offline-friendly. Before shipping partner mode, Sakhi should seek review from an Indian women's-rights or digital-safety org, not just ship on internal judgment.

**I. In-app safety copy (not a lecture, a lifeline)**
- On the partner-mode setup screen, one plain-language block: what sharing does, that it can be stopped anytime, and where to get help (e.g. a national helpline number — 181 Women Helpline in India). This is standard in safety-critical health UX and costs one screen.

### Threats Sakhi's design must explicitly handle
1. **Coerced consent** ("turn it on or else") → mitigations: expiry forces re-consent; derived-only data limits damage; quick exit; no remote re-enable possible without physical access to her phone.
2. **Partner keeps watching after breakup** → mitigations: expiry + one-tap revoke; no cloud copy to linger.
3. **Partner shares her data onward** → mitigations: partner view is read-only with no export; honest copy that screenshots can't be prevented.
4. **Family/shared-device snooping** → mitigations: partner settings behind app lock; discreet notifications already cover previews.

---

## 4. Technical: pairing two phones with no accounts and no cloud

Sakhi's constraints: zero network calls today, no accounts, offline-first, Flutter, Android-first (India). The partner's phone also runs Sakhi (no separate app).

### Option A — QR-code pairing (recommended)
- Owner's phone displays a QR encoding a pairing payload: an X25519 public key + a short human-readable confirmation code.
- Partner scans it with their Sakhi app (camera permission, already a normal pattern).
- Both derive a shared secret (ECDH); all subsequent transfers are end-to-end encrypted.
- **Pros:** works fully offline; no extra permissions; no paper trail (nothing sent via SMS/email); proven in Flutter (Wisp, an MIT-licensed Flutter P2P app, uses exactly QR + 6-char codes for offline pairing).
- **Cons:** requires the two people to be physically together at pairing time. For this feature, that is a *safety property*, not a bug — remote pairing is precisely what enables coercive setup.

### Option B — Google Nearby Connections API
- Android's Nearby Connections (BT/WiFi, encrypted) via `nearby_connections` Flutter plugins.
- **Cons:** Android-only (no iOS path — Sakhi is Flutter cross-platform); the Flutter plugins are a graveyard of stale forks (several unmaintained since 2022–2024); **requires location permission on Android**, which is privacy-hostile for a privacy-first app and will scare exactly the users Sakhi serves. **Not recommended.**

### Option C — Local-WiFi socket (embedded HTTP/WebSocket server)
- One phone hosts a tiny local server (`shelf`/`dart:io`), the other connects; QR encodes the IP:port to skip typing.
- **Pros:** pure Dart, no extra permissions, no internet.
- **Cons:** both phones must be on the same Wi-Fi; Indian household Wi-Fi is common but not universal; more failure modes (AP isolation on some routers).
- **Verdict:** viable as the *transport under* Option A — i.e., QR carries both the key exchange and the connection address. Pair once via QR; sync opportunistically over local socket when together.

### Option D — Manual 6-character codes
- Fallback when the camera is unavailable: owner reads a short code aloud, partner types it.
- Same crypto underneath (code authenticates the key exchange, SAS-style). Keep as fallback, not primary.

### The honest architectural constraint
Without any relay server, **there is no real-time remote sync** — and Sakhi must not build one (a relay server would break the zero-network, no-account promise and create a surveillance honeypot). The partner's view updates when the phones are near each other, or the owner explicitly re-shares. Frame this as the design: *"Your partner only sees updates when you're together — or when you choose to send them."* Intermittent sync is a safety feature.

### Recommended stack
QR pairing (X25519 ECDH, `cryptography` package) → E2E-encrypted local socket sync (`dart:io`, same Wi-Fi or hotspot) → manual 6-char code fallback. No new network permissions beyond camera (for QR scan) — and camera use is one-shot, user-initiated.

---

## 5. Privacy: consent scopes, expiry, per-field controls, audit

### Scope presets (owner picks one; default = narrowest)
1. **"Period timing only"** (default): next expected period date + "due in N days." Nothing else.
2. **"Cycle phases"**: period dates + fertile window + ovulation prediction. (Mirrors Clue Connect's scope — the market-validated middle ground.)
3. **Custom**: per-field toggles for: period dates, fertile window, ovulation day, PMS window. Each toggle names exactly what the partner will see, in plain language.

### Never shared, under any scope
Raw cycle logs, symptom logs, mood/energy/pain entries, notes, sexual-activity data, full history, anything beyond the current + next cycle. Only derived summaries leave the device.

### Expiry and renewal
- Default 30-day expiry, adjustable (7 / 30 / 90 days / until revoked).
- On expiry, sharing stops silently; the owner gets a discreet notification offering renewal. No auto-renewal.
- Renewal re-shows the scope summary — consent is re-affirmed against the *current* scope, not the original one.

### Revocation
- One tap, "Stop sharing," immediate local effect: pairing keys deleted, partner's app shows "sharing ended" on next contact.
- Honest in-app copy: *"This stops future updates. Anything already shown can't be taken back."*

### Audit trail (local only)
- Append-only on-device log: when sharing started/stopped, scope changes, expiry renewals, and what summary was last sent (store a hash + timestamp, not the content — the content is visible in the app anyway).
- The owner can open "What does my partner see?" at any time and see the exact current shared view — a mirror preview. This is the single most trust-building UI in the feature.

### Partner-side privacy
- Partner view is read-only, inside their Sakhi app, behind their own app lock if enabled.
- No export, no share, no screenshots-prevention theater (can't be enforced) — but no forward button either.
- Partner sees a persistent banner: *"Shared by [owner's chosen display name]. They can stop sharing anytime."* — makes the consent asymmetry visible to both sides.

---

## 6. Business-model fit: free-forever, no ads

- Partner mode has **zero marginal server cost** (no relay, no accounts, no push infra) — it is pure on-device engineering. It fits free-forever perfectly.
- Competitors gate sharing behind Premium/Plus. Sakhi offering it free is a sharp, marketable contrast: *"Sharing shouldn't be a subscription."*
- No ads, no data sale, no "partner insights" upsell. The feature must never become a funnel — no prompts to "invite your partner" in onboarding or paywalls around scopes.
- Cost is one-time engineering + a safety review. There is no ongoing infra to fund, which is exactly why this feature suits Sakhi's model better than it suits Flo's.

---

## 7. Concrete recommendation

### Build this
1. **Pairing:** QR-code pairing with X25519 ECDH key exchange; 6-char manual code fallback. Physical-proximity pairing only — no remote invites, no SMS/email trail.
2. **Transport:** E2E-encrypted local sync over same-Wi-Fi socket when phones are near; explicit re-share otherwise. No relay server, ever.
3. **Consent flow (exact):**
   - a. Owner opens Partner settings (behind app lock) → screen explains in plain language what sharing does + safety note + helpline (181).
   - b. Owner picks scope preset or custom toggles → sees a **mirror preview** ("This is exactly what they'll see").
   - c. Owner picks expiry (default 30 days).
   - d. Owner taps "Generate pairing code" → QR + 6-char code shown on-screen only.
   - e. Partner scans/enters in their Sakhi → partner sees read-only shared view with consent banner.
   - f. Owner's settings show: who (display name), scope summary, expiry countdown, "What they see" mirror, "Stop sharing" button, audit log.
4. **Safety guardrails:** default OFF; never suggested in onboarding; one connection at a time; derived summaries only (never raw logs/symptoms/notes); 30-day default expiry with re-consent; one-tap local revocation; quick-exit from partner screens; discreet notifications cover all partner-related alerts; safety copy + helpline on the setup screen; external review by an Indian digital-safety/women's-rights org before launch.
5. **Audit:** local append-only log of grants, scope changes, renewals, revocations + mirror preview.

### Do NOT build
- ❌ Remote/cloud pairing or invite links (creates a paper trail and enables coercive remote setup).
- ❌ Any relay or sync server (breaks zero-network promise; becomes a data honeypot).
- ❌ Real-time always-on sync (that's surveillance infrastructure; intermittent sync is the point).
- ❌ Sharing raw logs, symptoms, moods, notes, or full history under any scope.
- ❌ Partner-side export/forward of shared data.
- ❌ Auto-renewal, indefinite sharing, or multi-partner connections.
- ❌ "Invite your partner" prompts, onboarding nudges, or any growth-loop mechanics around this feature.
- ❌ Pregnancy/abortion-related sharing modes (Clue disables Connect in pregnancy mode for good reason — the stakes and legal risks are highest there; revisit only with legal review).
- ❌ Do not ship without the external safety review (section 3H).

### Suggested build order (for the implementation agent)
1. Crypto/pairing module (X25519 via `cryptography`, QR payload format) + unit tests.
2. Consent + scope + expiry data model (Drift tables) + audit log.
3. Owner-side UI: setup flow, mirror preview, settings, revoke.
4. Partner-side read-only view.
5. Local sync transport (QR bootstrap → socket sync).
6. Safety copy, quick exit, discreet-notification coverage.
7. External safety review → address findings → reviewer/tester gates → commit.

---

## Sources
- Flo App Store listing (Flo for Partners description) — https://apps.apple.com/us/app/flo-cycle-period-tracker/id1038369065
- Flo for Partners launch (PR Newswire) — https://www.prnewswire.co.uk/news-releases/flo-for-partners-now-available-unlocking-better-sex-conception-and-communication-among-couples-301961797.html
- Clue Connect support docs — https://support.helloclue.com/hc/en-us/articles/29049992708509-How-to-share-cycle-data-with-a-partner-friend-or-family-member and https://support.helloclue.com/hc/en-us/articles/14582034397597-How-can-I-share-my-cycle-with-someone-using-Clue-Connect
- Clue Plus features (Clue Connect gating) — https://support.helloclue.com/hc/en-us/articles/15007319214493-What-premium-features-are-part-of-Clue-Period-Tracking
- Third-party partner-app comparison (2026) — https://thevibecheck.app/compare/best-period-trackers-for-men
- NNEDV/TA2TA, "Reproductive Coercion and Technology" (2022) — https://ta2ta.org/wp-content/uploads/2025/10/1144-nnedv-repro-coercion-tech-2022.pdf
- SheThePeople/King's College study on period-app data risks — https://www.shethepeople.tv/us/privacy-violation-by-period-tracking-apps-kings-college-study-4584376
- Tactical Tech, "Cycles of Control" — https://tacticaltech.org/news/latest/cycles-of-control/
- Smashboard feminist critique of partner tracking — https://smashboard.org/what-lies-behind-the-feminist-facade-of-period-tracking-apps/
- Euki (privacy-first, co-designed reproductive health app) — https://eukiapp.org/euki-blog/new-release-care-navigator and https://github.com/euki-inc/euki-android/blob/HEAD/README.md
- NFHS-5 spousal-violence data — https://www.newindianexpress.com/amp/story/nation/2022/Aug/19/women-have-more-sex-partners-than-men-in-11-states-and-union-territories-in-india-nfhs-5-survey-2489246.html and https://scroll.in/article/1093586/indias-decline-in-domestic-abuse-masks-regressive-attitude-towards-gender-equality
- Wisp (Flutter, MIT, offline QR pairing) — https://github.com/vigov5/wisp
- nearby_connections Flutter plugin family — https://github.com/ammarj23/nearby_connections
- Mozilla/Flo privacy re-test (2026) — https://thefutureofthings.com/29857-the-real-trade-off-behind-flo-healths-personalized-period-tracking/
