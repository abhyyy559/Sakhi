# Research brief: Irregular-cycle / PCOS-aware flags for Sakhi

**Date:** 2026-09-26
**Feature:** In-app detection of irregular cycle patterns with gentle, non-alarmist flags suggesting a doctor visit. Never a diagnosis.
**Sakhi constraints (non-negotiable):** on-device only, zero network calls, no account/cloud/analytics/ads, free-forever, "not medical advice" mandatory.

---

## 1. Current market: how competitors handle irregularity/PCOS (2026)

### Flo (flo.health) — PCOS Symptom Checker
- Has a **PCOS Symptom Checker**, described as medically reviewed (2023). It evaluates logged symptoms (irregular cycles, bloating, cravings, acne) and tells the user their symptoms **"could be a manifestation of PCOS"** — explicitly not a diagnosis, framed as an early alert.
- Generates shareable symptom reports for doctors. Core cycle tracking is free; deeper insights, AI assistant, and advanced predictions sit behind **Flo Premium**.
- Doctor-report export exists but is limited on the free tier (per 2026 comparison reviews).
- Privacy history is the industry's worst (see §5).

### Clue (helloclue.com, Berlin) — "Irregular Cycles" feature
- Launched an **"Irregular Cycles"** tool: a questionnaire plus a **dynamic Bayesian network** that estimates PCOS risk. Deliberately gated: only offered to users Clue classifies as clinically irregular **and not on birth control**.
- Clue's head of data science (Daniel Thomas) is on record: **"We err on the side of caution"** — even gray-zone cases get a "see your doctor" nudge.
- Separately, Clue lets users **turn off predictions entirely for irregular cycles**, acknowledging calendar predictions are useless for them. Third-party comparison testing puts calendar-based prediction accuracy for irregular PCOS cycles at **15–25% regardless of subscription tier**.
- No PCOS-specific tracking mode; it's a general tracker. Free tier carries regular Clue Plus upsell prompts (~$39.99/yr).

### Maya (Plackal Tech, India) — the local incumbent
- 10M+ downloads, 14 languages, offline logging, app-lock via password/biometric — the closest Indian analog to Sakhi's positioning.
- Historically claimed to **"predict PCOS by monitoring cycle fluctuations with the combination of symptoms and weight fluctuation"** (founder interview, ET HealthWorld). No published methodology; the claim is old and unverifiable today.
- Maya's own Health Survey (250k users): **~50% of Indian women have irregular cycles**; India ranked bottom of 18 countries for cycle health; 20%+ PCOS prevalence claimed.
- Current feature list is conventional: predictions, reminders, community, pregnancy mode. No transparent irregularity-flagging framework visible in 2026.

### Others
- **AskPCOS** (Monash University-backed): fully free, basic tracker, education-first, forums. Evidence-based but thin on features — a good tonal model, weak product.
- **Bearable / Go Go Gaia**: PCOS-friendly custom symptom tracking and correlation views; Gaia is iOS-only. 2026 comparison reviews rate Flo/Clue as "tries, less accurate" on irregular cycles and "limited" on doctor export.

**Net:** everyone either (a) runs an opaque risk model (Clue's Bayesian net, Flo's checker), (b) gates the useful parts behind Premium/Plus, or (c) makes unverifiable "PCOS prediction" marketing claims (Maya). Nobody offers transparent, rule-based, on-device, free irregularity flagging.

---

## 2. Gaps

1. **Paywalled health insight.** Flo Premium and Clue Plus gate the deeper pattern analysis. An irregularity flag that only appears after paying is a health-equity problem, acute in India.
2. **Prediction accuracy theater.** 15–25% accuracy for irregular cycles means the flagship "prediction" feature is the *least* reliable exactly for the users who need help most. Nobody is honest about this in-product except Clue's buried toggle-off.
3. **No transparent methodology.** Clue's Bayesian network and Flo's checker are black boxes. Users can't see *why* they were flagged, which breeds both false reassurance and false alarm.
4. **India-specific vacuum.** Maya's PCOS-prediction claim has no published method and hasn't visibly evolved. 50% irregularity + 17–20% PCOS prevalence (see §4) in India with no trustworthy local tool.
5. **Doctor handoff is weak.** Flo/Clue exports are "limited" per 2026 reviews. Sakhi already has a free on-device doctor PDF — the flags should feed it, not duplicate it.

---

## 3. Competitor drawbacks

### Alarmism (the big one)
- **NYT / Advisory Board (2019, still the reference case):** Prof. Jennifer Doust (clinical epidemiology, Bond University): *"You could be making a lot of people concerned they have a problem that they don't know will have absolutely no clinical consequences for them."*
- Concrete case: a user completed Flo's assessment; Flo said her acne + irregular cycle could indicate PCOS. Her cycle had changed because she **switched birth control** — context the app never asked about. She called it "irresponsible" and "a slippery slope."
- Clue's stated policy of erring on the side of caution *maximizes* false positives by design. For a free app with no clinician in the loop, this is the failure mode to avoid.

### Accuracy complaints
- Indian users (LocalSamosa roundup): predictions "often shift around," entries "don't always get interpreted in a way that makes sense." Standard 28-day models exclude irregular, PCOS, and hormone-condition users by construction.

### Privacy
- **Flo, 2021:** FTC settlement — shared intimate health data with Meta/Google/Flurry after promising privacy. Required to obtain affirmative consent and notify users.
- **Frasco v. Flo (2025):** Flo settled during trial (July 31, 2025); **Meta found liable** Aug 1, 2025 for violating California's Invasion of Privacy Act; combined **$59.5M settlement** (Google $48M, Flo $8M, Flurry $3.5M) announced Sept 2025.
- **Mozilla/BBC investigation (2026):** Flo *still* shares reproductive-health data (pregnancy status, birth control, mood, symptoms) with data pipeline firms including **RudderStack, not named in its privacy policy**.
- Structural: Flo and Clue **store health data on company servers** (Mozilla *Privacy Not Included*). Any cloud-stored *inference* ("likely PCOS") is a liability magnet — for subpoenas, breaches, and the next SDK scandal.
- Positive counterexample: **Euki** ships a decoy mode; Mozilla rates it well. Privacy-as-a-feature is proven to resonate.

---

## 4. Medical accuracy: what phone data can and cannot say

### The diagnostic reality (Rotterdam criteria, 2003; still the global standard, endorsed by the 2018/2023 international guidelines)
PCOS diagnosis requires **2 of 3**, *plus exclusion of mimics*:
1. **Oligo/anovulation** (infrequent or absent ovulation)
2. **Clinical or biochemical hyperandrogenism** (hirsutism, acne, alopecia *or* raised free testosterone / free androgen index)
3. **Polycystic ovaries on ultrasound** (≥20 follicles or volume >10 mL)
4. **Exclusions:** thyroid disease, hyperprolactinemia, non-classic congenital adrenal hyperplasia, androgen-secreting tumors, Cushing's.

### What a phone can observe
- **Leg 1 (partially):** cycle dates → frequency and regularity. This is real, objective, longitudinal data — the strongest thing an app has.
- **Leg 2 (weakly):** *self-reported* acne, unwanted hair growth, weight changes. Subjective, confounded (puberty, stress, contraception), and not biochemical.
- **Leg 3 (never):** no ultrasound. **Exclusions (never):** no labs.
- **Confounders the app cannot see:** hormonal contraception (the NYT case), postpartum/breastfeeding, perimenopause, thyroid disorders, eating disorders, intense athletics, major stress/illness, weight change. Any flag must name these.

### What "irregular" means (FIGO 2018, Munro et al.; ACOG-aligned)
For adults 18–45: normal frequency **24–38 days**; normal variation **≤7 days** (ages 26–41) or **≤9 days** (ages 18–25, 42–45). **Variation >9 days = irregular.** Infrequent = >38 days; frequent = <24 days; bleed >8 days = prolonged. Chronic abnormal bleeding = present most of the last 6 months.
- **Adolescents:** irregularity is often physiologic for years after menarche. The 2023 international guideline (Teede et al.) uses age-since-menarche-specific definitions precisely to **avoid overdiagnosis**. Sakhi must not flag teens the same way as adults.

### India numbers (for calibration, not for in-app display)
- National cross-sectional study (Ganie et al., **JAMA Network Open, Oct 2024**, n=8,993, 5 zones): PCOS prevalence **19.6% by Rotterdam**, 7.2% by NIH 1990, 13.6% by AE-PCOS criteria.
- Delhi college women 18–25: **17.4%** (BMC, ICMR-part-funded, 2024 review).
- Ministry of Science & Technology (2023): 3.7%–22.5% across regions.
- WHO global: 8–13% of reproductive-age women; **~70% undiagnosed worldwide**.
- So: high prevalence + high underdiagnosis in India = the flag has genuine public-health value *if* it drives doctor visits without manufacturing panic.

### The honest framing
The app can say: *"your logged pattern meets the clinical definition of irregular."* It can **never** say or imply PCOS. The correct mental model: **the app is a ruler, not a doctor.** It measures; the doctor interprets. One cautious sentence may note that persistent irregularity is *one of the things doctors check* when evaluating conditions like PCOS — that is factual, non-diagnosing, and the most useful true statement available.

---

## 5. Privacy: on-device vs cloud for health inferences

- **Sakhi's position is the strongest in the market:** zero network calls, no account, no analytics. An irregularity inference computed on-device **never becomes a record on someone else's server**. After Frasco v. Flo, this isn't a nice-to-have — it's the central trust argument.
- **India's DPDP Act (2023)** treats health data as sensitive personal data with heightened consent and breach-notification duties. On-device processing sidesteps the heaviest obligations by never collecting it at all.
- **Rules for this feature:**
  - Flags computed locally from the existing Drift database; no new network, no new SDK.
  - Flag state must **never** appear in notification text (discreet mode already guarantees neutral copy — keep it that way; a "your cycles are irregular!" push preview would be a privacy and dignity failure).
  - No analytics events on flags (there are no analytics; keep it that way).
  - Flags must not auto-share into partner mode or any export. The doctor PDF may *mention* the observed irregularity (it already notes variation >8 days) because the user explicitly taps "share" — user-initiated export is consent.
  - Never log flag history to anywhere the lock screen or widgets could surface.

---

## 6. Business-model fit (free-forever, no ads, no paid features)

This feature **cannot and should not be a monetization hook** — and that's the point. Its value:

1. **Differentiation.** Every competitor either paywalls insight (Flo/Clue) or runs an opaque model. "Free, transparent, on-device irregularity flags" is a one-line story no competitor can tell.
2. **Trust → retention.** A flag that is honest about its limits ("we measured X; only a doctor can interpret it") builds the exact trust the category has lost (FTC, Frasco, Mozilla 2026). Trust is Sakhi's acquisition channel.
3. **Compounds the doctor PDF.** The already-built free PDF export becomes more valuable when the app helps the user notice *why* to bring it to a doctor. The two features are a loop: flags → PDF → doctor visit.
4. **Open-source reputation value.** Per the Higgsfield-style model: the product itself is the asset. A well-engineered, medically-honest screening aid is portfolio-grade work that attracts contributors and goodwill — the monetization surface is the ecosystem, not the user.
5. **Anti-pattern to avoid:** never use flags as an upsell funnel ("unlock your full hormone report") — that would destroy the trust premium and copy Flo's most-criticized mechanic.

---

## 7. Recommendation: what to build and what NOT to build

### Detection rules (conservative, transparent, FIGO-aligned)
- **Data gate:** require **≥6 logged cycles** before any flag. Fewer is noise; Rotterdam-relevant patterns need time. Show a quiet "keep logging — patterns need at least 6 cycles" hint before that, never a flag.
- **Rule A — infrequent:** ≥2 cycles **>38 days** in the last 6 → flag "infrequent periods."
- **Rule B — highly variable:** **range (longest − shortest) >9 days** across the last 6 cycles → flag "highly variable cycles." (Aligns with FIGO; note: the existing doctor PDF uses >8 days — standardize on >9 for consistency or keep both documented. Recommend >9.)
- **Rule C — long gap:** **>90 days** since last logged period start with no new log → gentle "long gap" check-in (pregnancy, breastfeeding, contraception change, or missed logging are all more likely than pathology — say so).
- **Rule D — frequent:** ≥2 cycles **<24 days** in the last 6 → flag "frequent periods."
- **Adolescent guard:** if the user is under ~18 or within 2 years of menarche (if known), **do not flag**; show only the "cycles are often irregular in the first years — keep tracking" note (2023 guideline anti-overdiagnosis).
- **No scores.** No percentages, no "risk meter," no Bayesian black box. Each flag cites the exact observed numbers ("your last 6 cycles ranged from 24 to 41 days").

### Copy tone (calm, plain, non-alarmist) — example
> **Title:** "Your cycles have been quite variable lately"
> **Body:** "Your last 6 cycles ranged from 24 to 41 days — more variation than the usual ≤9 days. Stress, illness, weight changes, new contraception, or breastfeeding can all do this, and it's often nothing serious. But if it keeps up, it's worth mentioning to a doctor — bring your history (Insights → Doctor visit summary) and they'll know what to check. **This isn't a diagnosis** — it's just something we noticed in your logs. Nothing was uploaded or shared."

- One factual bridge sentence is allowed: *"Persistent irregularity is one of the things doctors look at when checking for conditions like PCOS."* Never: "you may have PCOS," "could be a manifestation of PCOS" (Flo's phrasing — the one that drew the NYT criticism), or any risk percentage.

### Where it surfaces
- **Insights screen:** a dismissible card, neutral styling (no red, no badges, no counts). One card per active flag; collapses to a single line when dismissed.
- **Doctor PDF:** the existing irregularity note stays; optionally append the flag's observed numbers. No new alarmist language.
- **Never:** push notifications, lock-screen text, widgets, partner-mode auto-share, onboarding scare copy.

### What NOT to build
1. No "PCOS risk score" or percentage — the single most irresponsible artifact in this space.
2. No ML/Bayesian black box — unverifiable, and Clue already owns that (poorly).
3. No diagnosing language anywhere, including "might have," "signs of," "symptoms of PCOS."
4. No flags for adolescents without the age guard; no flags on <6 cycles.
5. No symptom-based PCOS inference (acne/hair/weight self-reports are too confounded; cycle dates are the defensible signal).
6. No cloud, no analytics, no flag state in notifications or widgets.
7. No paywall, no "unlock full report" funnel — ever.
8. No urgent styling: no red, no exclamation badges, no "act now" language. Irregularity is usually benign; the UI must look like it believes that.

### Suggested build order
1. Domain: `IrregularityFlags` pure-Dart evaluator over cycle history (unit-testable, no UI).
2. Insights card UI (dismissible, honest copy, "not medical advice" line).
3. Wire the flag's numbers into the existing doctor-PDF irregularity note.
4. Tests: threshold boundaries, <6-cycle gate, adolescent guard, discreet-notification invariance (flag text never leaks into reminder copy).

---

## Sources
- Flo PCOS Symptom Checker coverage: lemon8-app.com discovery pages (2024–2025)
- Advisory Board / NYT (2019): "Did your period-tracking app say you have a disorder?" — https://www.advisory.com/daily-briefing/2019/11/11/pcos
- Clue Irregular Cycles + Bayesian network: wherrelz.com (TechCrunch via Wherrelz); predictions toggle: https://Helloclue.com/fr/articles/about-clue/new-in-clue-turning-off-predictions-for-irregular-cycles
- Clue Play Store listing (Aug 2026): irregular/PCOS/perimenopause tracking claims
- 2026 comparison table (Flo/Clue/Maya/AskPCOS/Bearable/Gaia): https://www.go-go-gaia.com/blog/best-pcos-tracking-app.html
- Maya founder interview (PCOS prediction claim; 50% irregularity survey): https://health.economictimes.indiatimes.com/news/industry/heres-how-women-can-track-their-overall-personal-health-through-mobile-phone/55372071
- Maya Health Survey (50% irregular, 20%+ PCOS): https://health.economictimes.indiatimes.com/news/diagnostics/more-than-50-of-women-in-india-have-irregular-menstrual-cycles/58065688
- Indian users on prediction accuracy: https://www.localsamosa.com/people-culture/best-period-tracking-app-8988229
- Rotterdam criteria: https://pmc.ncbi.nlm.nih.gov/articles/PMC7328349/ ; https://www.houstonendocrine.com/what-is-endocrinology/polycystic-ovary-syndrome/pcos-diagnosis
- FIGO normal menstruation (Munro 2018; FIGO 2022 ovulatory disorders): https://obgyn.onlinelibrary.wiley.com/doi/10.1002/ijgo.14331
- FIGO thresholds summary: https://github.com/freegym/freegym-wiki/blob/HEAD/Womens-Health/Menstrual%20&%20Hormonal%20Health/25-menstrual-cycle-as-fifth-vital-sign.md
- India PCOS prevalence (Ganie et al., JAMA Network Open Oct 2024, n=8,993): https://discovery.researcher.life/article/sat365-prevalence-of-polycystic-ovary-syndrome-pcos-in-health-system-and-insurer-records-vs-the-prevalence-in-the-population-evidence-for-the-significant-underdiagnosis-and-undertreatment-of-pcos/b7f2deada2393d4b855d256bd8816bea
- Delhi 17.4% study: https://www.thehindu.com/sci-tech/health/study-finds-174-prevalence-of-pcos-in-delhis-college-going-women/article69641755.ece
- Flo FTC 2021 settlement; Frasco v. Flo timeline ($59.5M, Meta liable Aug 2025): https://allaboutlawyer.com/flo-app-lawsuit-meta-guilty-in-59-5m-privacy-case-after-period-tracker-shared-intimate-data-file-your-settlement-claim-now/
- Mozilla/BBC 2026 (RudderStack sharing): https://www.geo.tv/latest/677671-flo-app-found-sharing-users-sensitive-data-heres-what-women-should-know
- Period-tracker privacy roundup 2026 (Euki decoy, Flo/Clue server storage): https://www.bhaskarenglish.in/tech-science/news/period-tracking-apps-privacy-data-security-risks-2026-138556186.html
- Google/Flo $56M settlement (Sept 2025): https://dig.watch/updates/google-and-flo-health-settle-health-data-privacy-suit-for-56-million
