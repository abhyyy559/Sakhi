# Competitive research + complete feedback

> Goal set by you: a **proper architecture where we do not get users' information**, be
> **very clear about that**, explain it to users, **honest "AI" insights**, and **advanced
> features like Clue + Flo**, while being **open source + transparent**. This document is the
> research + complete feedback, then what we are building in Sakhi.

## 0. What you asked vs. what is honestly possible (read first)

- **"Reverse-engineer Clue + Flo."** Clue and Flo are **proprietary**; they are not open source.
  Real reverse-engineering needs **their actual artifacts** (APK/IPA + binaries) and a working
  **Reverse Engineer Anything (REA)** backend. Two blockers, stated plainly:
  1. **No Clue/Flo artifacts exist on this machine**, and fetching third-party proprietary APKs
     is unreliable + risky. **No Clue/Flo artifacts were analyzed.**
  2. **REA was restored, but its Android code-inspection provider is not configured** here:
     `inspect_android_package` requires `REA_JADX_MCP_JAR` (caller-supplied JADX, **not**
     auto-downloaded) and `decode_android_resources` requires **apktool**; neither is installed.
     REA reported `capability_unavailable`, not results.
  - **What REA *did* prove on real input:** its artifact-graph provider ran on **our own**
    `Sakhi-release-arm64.apk` (ZIP inventory; SHA-256 `284041c5…1e00590`, 392 nodes, valid APK),
    and REA was closed afterward. Per REA's own guidance, **Sakhi is complete source, so normal
    repo tools were used**, not REA decompilation.
  - **We did not fabricate any reverse-engineering output.** Everything about Clue/Flo below is
    **observation vs. inference vs. unknown**, from their **public privacy policies, terms,
    app-store listings, support docs, and independent reviews**, with sources. Verify current
    details before relying on them.
- **"Western Union."** **Not verified.** Western Union is a money-transfer company; no
  Western-Union period tracker was found. The two named apps are **Clue (BioWink)** and
  **Flo (Flo Health)**.
- **"Same advanced features + AI insights like Clue/Flo."** **Not honestly claimable.**
  Clue/Flo advanced insights + **AI** run on **their cloud**; their privacy policies require an
  **account + server-side data**. Sakhi's core promise is **no data collection + on-device**.
  **You cannot have cloud AI and no-data at once.** The honest target is **on-device insights**
  (see §4). **"Advanced like Clue/Flo" can mean *feature-rich*, not *server-AI + same privacy*.**
- **"brag" skill.** Not installed; not used.
- **Not medical.** Clue/Flo are wellness tools too; Flo's Symptom Checker is explicitly
  *informational, not diagnosis*; nothing here changes Sakhi's **not-medical-advice** stance.

## 1. Research method + sources

- **Sakhi (us):** complete Flutter source; `docs/CLAIM_AUDIT.md`, `docs/PRODUCT_EXPLAINER.md`,
  `docs/ROADMAP.md`; `app/android/app/src/main/AndroidManifest.xml`; `app/pubspec.yaml`;
  source grep for network/analytics; `CLAIM_AUDIT` cross-check; **REA artifact inventory** of
  our own APK; `git` history.
- **Clue:** official privacy policy + terms + support + Clue Plus pages; Google Play listing;
  independent reviews (Mozilla "Nothing Personal", BBC, ScienceInsights, Lua comparison,
  market roundups); sources inline below.
- **Flo:** official privacy policy + privacy FAQ + Anonymous Mode + certifications + privacy
  portal; Google Play listing; **FTC settlement records**; independent reviews (Mozilla, BBC,
  Lua, Healthline); sources inline below.
- **Other period trackers** named in sources (**Euki, drip, Lua, Glow, Veya, HeySis**, etc.):
  **researched at the level public sources allow; not reverse-engineered.** Euki in particular
  is **nonprofit + no account + local-only + open source + optional scheduled deletion**
  (Mozilla-recommended) — relevant precedent for your goal.
- **Feature catalogs** ("some other features you want" + Clue/Flo parity) are from public
  listings; **not** a reverse-engineered internal model.

## 2. The current market: why Clue + Flo "outperform" + are gated behind subscriptions

### Clue (BioWink) — science-led, huge, subscription, **not private-by-architecture**
- **Scale/fit:** ~100M+ downloads, 4.5★ (1.5M+ reviews), #1 "women-led," Berlin 2012, GDPR/EU
  hosting; iOS + Android; **not** contraception.
- **Why it outperforms on features:** huge **symptom vocabulary (200+)**, **modes** (Period,
  **Conceive**, **Pregnancy**, **Perimenopause**), **advanced predictions up to 12 months**,
  PMS/fertile, **Clue Connect** partner sharing, **wearables** (Oura/WHOOP/Fitbit/Withings/
  Apple Watch; Plus), **unlimited custom tags**, **expert content library**, **fast-track
  import**, **irregular-cycle** support, doctor PDF, **Chat With Your Data** (limited Plus
  beta, US/English; sourcing on "AI" is inconsistent), FSA/HSA, vouchers.
- **Subscription = the business model.** **Clue Plus ~$9.99/mo or ~$39.99/yr** (US; varies;
  ~$3.33/mo annual; partner-activated; **FSA/HSA**). Free = basic. **Costs are why advanced
  features are gated.** Known complaint: **frequent upgrade pop-ups**; confusing discount
  math. **Pricing is not guaranteed + varies.**
- **Privacy is strong *policy*, not *local-only*.** **Account required**; **core data
  processing can't be opted out**; health data **stored + processed on Clue servers / AWS in
  Ireland + Germany**; encrypted in transit + at rest; **not sold to ad networks**; **no ad
  health sharing**; **optional** research (de-identified) / analytics / advertising toggles;
  **non-optional analytics processors** in independent findings (e.g. Braze, Datadog); paid
  partner activation shares **non-health** signals; **de-identified research sharing**;
  **no US subpoena** claim; data-broker reports **"device uses Clue"** signal (not cycle
  data, Mozilla-noted); account deletion exists. **No full transparency of "no data" because
  there is data.** (Source: helloclue.com/privacy + terms + support + reviews.)
- **AI claims are not clean.** "Science-based predictions + insights"; **"Chat With Your
  Data"** Plus beta; market roundups disagree on whether a full **AI assistant** is listed.
  **Not medical.** No claim here that Clue runs advanced AI *without* sending data anywhere.

### Flo (Flo Health, UK) — biggest, community + AI, **account + cloud**, subscription, FTC history
- **Scale/fit:** **420M+/570M+** downloads; Flo Premium **6.6M+**; Android top-grossing
  health; iOS+Android+Wear OS; not medical; not contraception.
- **Why it outperforms on features:** **AI-powered predictions**; **24/7 Health Assistant**
  (Premium; *informational, not medical*); **Symptom Checker** (PCOS/endometriosis/fibroids
  *infoal, not medical; not UK/EU*); **Secret Chats** community (moderated; **not medical**;
  in current listing some show free, others Premium — inconsistent); **Flo for Partners**;
  **pregnancy / TTC / perimenopause**; **70–80+ symptoms**; **daily insight stories**;
  **expert content (100+)**; **wearables**; **Wear OS**; **personalized doctor's report**;
  **symptom patterns + cycle trends**; **Anonymous Mode**; account deletion; data export.
- **Subscription = business model.** **Flo Premium ~$39.99/yr or ~$11.49–$59.99/mo** (varies;
  promos; up to $59.99; **FSA/HSA**; Flo for Family). **Subscriptions only**; no data selling.
  Free core remains. Pricing not guaranteed + inconsistent across sources.
- **Privacy: NOT local-only.** **Account required**, but **Anonymous Mode** (no identifiers
  linked; **OHTTP relay via Cloudflare**; no IP; post-quantum; **data still reaches Flo
  servers, unlinked**, NOT on-device; some features off; support limited; can't beat a
  "rare" OHTTP bypass; note AppsFlyer pinged on first launch before Anonymous Mode was on,
  per Mozilla). **Health data stored on Flo servers**; encrypted in transit + at rest
  **AES-256 + TLS**; **no sale; no health sharing for ads/marketing; no employer/government
  sharing**; service providers; named ad/analytics partners in policy history (**FTC 2021/
  2022 settlement** re 2016–19 third-party sharing incl. Facebook Analytics + Flurry,
  ~**$59.5M combined**, **not admission of wrongdoing**; stopped sharing Jan 2021; **audited
  2022**); **dual ISO 27001 + ISO 27701**; GDPR. **No full transparency of "no data."**
  (Source: flo.health privacy + FAQ + Anonymous Mode + certifications + FTC + reviews.)
- **AI is honestly labeled-ish** ("AI-powered predictions", "Health Assistant", "Symptom
  Checker", "Symptom patterns") **but requires server data + Premium + not medical.**

### The pattern your feedback caught
Clue/Flo are **great products**, but **(a)** "advanced/AI insights" are **subscription-gated**
and **(b)** run on **their cloud + account**. **You cannot copy that AND keep "no data."**
The **open-source + no-data + not-subscription** combination is a real, verifiable
differentiator — exactly your instinct. Euki already proves a local-only open-source tier
exists in-market.

## 3. Reverse-engineering / transparency verdict

- **Clue/Flo internals: not obtainable here; not reverse-engineered; nothing fabricated.**
  Public docs already tell you the important part: **they collect + store health data on
  their servers + account; not local-only; not fully "no data."**
- **Sakhi itself is verifiable open source (MIT)**; no analytics/ads SDKs; no network SDKs;
  no cloud; **no server to send to.** See `docs/PRIVACY_ARCHITECTURE.md`. The app currently
  has **no real AI/ML** — insights are **deterministic, explainable, on-device.**
- **Reproducible checks** anyone can run: read `AndroidManifest.xml`; grep `lib/` for
  `http/Dio/WebSocket/Firebase/analytics`; run REA `inspect_android_package` /
  `inspect_artifact` on our APK (with `REA_JADX_MCP_JAR`+apktool); run `flutter test`;
  `docs/CLAIM_AUDIT.md`.

## 4. Honest "AI insights" + advanced features for Sakhi (NOT Clue/Flo parity)

We should **not** say "AI like Clue/Flo" if we don't have it. We should **not** send data to
a cloud LLM. Two honest layers:

**What we already honestly have (keep, polish):**
- deterministic predictions (cycle day/phase/next-period; **not** accuracy-guaranteed);
- **Cycle Echo** (our differentiator): patterns from **your own past days**, **not a guess,
  not a population average**, **every insight shows evidence**, not medical;
- **FIGO-*style* irregular-cycle flags** (insights only, not diagnosis; not a contraception
  or screening claim; adolescent guard; not a medical device);
- cycle stats (avg/variation/regularity; honest wording; no absurd "55 days");
- on-device **doctor PDF** (not a medical record);
- on-device **reminders**.

**To get Clue/Flo *advanced* while staying honest, add on-device only (clearly labeled):**
- richer symptom vocabulary + **custom tags** (no required fields);
- symptom-cycle correlation insights with **evidence shown** (no causal/medical claims);
- optional **on-device** model later (e.g. `flutter_onnxruntime`/TFLite trained on *your own
  on-device data*; **nothing leaves device**; clearly "beta, not medical"; **not cloud AI**);
- **honest "AI insights" wording = "explainable on-device insights," not a black-box, not
  medical, not guaranteed accuracy.** If we say "AI," we must say where it runs + its limits.
- modes/roles already exist; **do not** claim Clue/Flo-level pregnancy/conception tracking
  we don't have.

**We should NOT claim:** Clue/Flo parity; cloud AI; "advanced AI like Clue/Flo" while
no-data; medical/diagnosis; contraception; guaranteed accuracy; symptom→condition matching
as diagnosis.

## 5. Complete feedback (what to fix/improve in Sakhi)

### A. Your actual goal is already ~80% matched — and is a defensible edge
Sakhi already: **no account, no cloud, no analytics, no ads, MIT open source, encrypted
on-device DB, no network (except LAN partner + external browser), no data collection.**
Clue/Flo cannot claim this. **Make it provable + louder** (this turn).

### B. Honesty corrections (FIXED here)
Your `docs/CLAIM_AUDIT.md` already flags these. App + my video had contradictions; corrected:
- NOT "your data never leaves your phone" / "nothing leaves" / "nothing synced" /
  "nothing to send" / "zero data retention." Use the **partner exception**.
- NOT "no paid features" if… actually Sakhi says no paid features + open source — **keep**, but
  **no store release**; still "public beta"; no fabricated pricing; **no claim we match
  Clue/Flo pricing or features.**
- **Fixed in app:** onboarding "No account, no cloud. Everything stays on this phone." →
  adds no-analytics + partner exception; **Cycle Echo** "nothing leaves your phone" →
  "Cycle Echo runs entirely on your phone"; **Settings** "Everything stays on this phone" →
  "Your logs stay on this phone" (partner caveat already on next line).
- **Fixed in video:** insights "nothing leaves it" removed; privacy "nothing to send" →
  no-account/no-cloud/no-analytics/no-ads/no-server; partner "no health detail ever sent" →
  "no raw logs; derived summary over local network."

### C. One precise privacy story everywhere
No account · no cloud sync · no analytics · no ads · no tracking · encrypted on-device DB ·
no server. **Only optional partner mode** sends a **derived 5-field summary, no raw logs, over
local Wi-Fi, to one paired device, revocable** (can't recall what partner saw). Health
Connect read-only; never written back. Doctor PDF on-device; sharing = your choice. Supplies
links open external browser; **no health data**. **Not medical.** (Detail +
`docs/PRIVACY_ARCHITECTURE.md`.)

### D. The two honest improvements you asked for
1. **AI insights → on-device explainable** (§4). Not cloud; not medical; label limits; keep
   Cycle Echo; don't claim Clue/Flo parity. 
2. **Open source + transparency →** MIT already; publish clearly; verify no data; honest
   `PRIVACY.md`; honest claims; reproducible checks. **Cannot make GitHub repo public from
   here**; **store release blocked** (rename/trademark + CI signing keys + real-device QA).

### E. Feature parity opportunities (honest, on-device, optional — roadmap, not built)
Clue/Flo advanced features we *could* add **on-device** without breaking no-data:
- more symptoms + custom tags; symptom↔phase **correlation with evidence**; 
- longer-term **own-history** predictions (still not accuracy-guaranteed); 
- **period-poverty/product-cost** tracking (local); hydration/sleep/mood already partly;
- **wearables** read-only (Health Connect already; no data leaves); 
- **cycle-sharing** already (partner); **not** community/secret chats (would need a server + 
  identity + moderation → **contradicts no-data**; explicitly out); 
- **pregnancy/TTC** modes would need new honest scope + medical review (not claimed now); 
- **content library** (static bundled, no data); 
- **fast-track import** (local CSV; not claim Clue/Flo import compatibility).
**None imply medical/diagnosis/contraception. None send data. None require subscription.**

### F. Architecture quality
Sakhi is **local-first + clean separation** (Riverpod, repository, pure-Dart domain, encrypted
Drift/SQLite3MC, typed `CycleLogException`, no network layer). Keep; document; **remove
contradictory strings** (done); add `PRIVACY_ARCHITECTURE.md`; keep `CLAIM_AUDIT.md` updated.

### G. Honest limits of this research
- **Not reverse-engineered** Clue/Flo (proprietary + no artifacts + REA provider not
  configured); no fabricated internals. 
- Pricing/features are **public + change + region-specific**; re-verify before any comparison
  marketing. 
- **Can't verify** GitHub repo public, store presence, real advanced AI accuracy, medical
  review, ISO/GDPR posture **for Sakhi** (none claimed), or actual end-to-end behavior on
  real hardware here. 
- **No real AI/ML in Sakhi**; "AI insights" target is **on-device explainable**, not built as
  a model yet.

## 6. What we're developing in Sakhi now (open source + transparent + no-data)

1. **Consistent, precise privacy claims** (app + video + docs); fixed contradictions (§B).
2. **`docs/PRIVACY_ARCHITECTURE.md`** — full no-data architecture + permissions + how it's
   verified + honest limits.
3. **Keep `docs/CLAIM_AUDIT.md`** as source of truth.
4. **Honest "AI insights"** wording + roadmap (§4); **not** claiming Clue/Flo parity or cloud.
5. **Open-source transparency** (MIT; reproducible checks; `PRIVACY.md`; `CLAIM_AUDIT.md`).
6. **Video corrected** (`Sakhi-launch-film.mp4` re-rendered honestly).
7. **Also flagged for you (not done here):** fix your **launch-video stat cards** (your note)
   with cleaner layout; make GitHub repo public; real-device QA; store prep; honest rename/
   trademark; real on-device AI model evaluation; not-medical review.

## Sources (public; verify current)

- Clue privacy + terms + Plus + support + Google Play + reviews: `helloclue.com/privacy`,
  `helloclue.com/terms`, `helloclue.com/clue-plus`, `support.helloclue.com`,
  `play.google.com/...com.clue.android`, Mozilla Nothing-Personal Clue review, BBC, Lua
  comparison, market roundups.
- Flo privacy + FAQ + Anonymous Mode + certifications + FTC + Google Play + reviews:
  `flo.health/privacy-policy`, `flo.health/privacy-portal/faq`, `flo.health/anonymous-mode`,
  `flo.health/privacy-portal/certification`, `flo.health/newsroom/flo-response-ftc-settlement-update`,
  FTC records, `play.google.com/...org.iggymedia.periodtracker`, Mozilla, BBC, Healthline, Lua.
- Private local-only open-source precedent: **Euki** (Mozilla-recommended).
- Women's-health stats used earlier in the film: **IARC GLOBOCAN 2022, WHO, IARC 2025, NICE,
  worldwide meta-analyses (dysmenorrhea), period-poverty research** (see film + video README).
- **Sakhi self-audit:** `docs/CLAIM_AUDIT.md`, source, `AndroidManifest.xml`, REA on own APK.

*Not medical advice. Not a diagnostic tool. Not medical-grade. Sakhi is public beta; not a
store release; no guarantees.*
