# Research brief: Phase-wise hormone stats for Sakhi

**Date:** 2026-09-26
**Feature:** In each cycle phase view, show how key hormones typically change across the cycle AND what those changes reflect (energy, mood, skin, cramps, temperature, etc.).
**Sakhi constraints (non-negotiable):** on-device only, zero network calls, no account/cloud/analytics/ads, free-forever, "not medical advice" mandatory, educational content only — never presented as the user's measured levels.

---

## 1. Market: how competitors visualize/explain hormones (2026)

### Clue (Berlin) — the science-led model
- **Cycle Phase Insights**: a science-led feature giving an overview of the *current* cycle phase plus "real-time insight into what's happening hormonally and how that influences your mood, energy, focus, symptoms, and daily experience." Six hormonal subphases: early/late follicular, ovulation, early/mid/late luteal.
- Only shows the *current* phase (not past/future); accessible from Cycle View, Calendar tap, and Analysis tab; optional phase-change reminders.
- **Not shown if the user has a hormonal birth-control method set** — an honest scope limit Sakhi should copy.
- Drawback: deeper analytics sit behind **Clue Plus** (~$29.99/yr); hormone-specific insights are "not as in-depth as the more clinical apps" per 2026 reviews. 300+ expert articles are the real education layer.

### Flo — the paywalled mainstream option
- Phase-based insights and **AI pattern analysis that connects logged symptoms to hormonal phases** ("by the second month, Flo was pointing out when my headaches usually happened, if they lined up with my luteal phase").
- 70+ trackable symptoms; graphs and trend visuals for pattern-spotting.
- Drawback: **the best analysis and expert articles are locked behind Flo Premium** (~$49.99/yr); free tier pushes upsells. No transparent hormone curve visualization — it's symptom-correlation, not hormone education.

### Stardust — the visualization-first niche
- **Daily hormone visualizations** praised as "genuinely educational — you learn *why* a phase feels the way it does." Astrology framing is polarizing; free tier generous (~$25/yr premium).

### MyFlo (Alisa Vitti) — Cycle Syncing®, the prescriptive extreme
- Phase-specific recipes, workouts, productivity guidance as a structured program. **~$28/month or $280/year**, subscription from the start. Prescribes recommendations per phase; doesn't analyze your own data. The commercial face of "cycle syncing" culture.

### Maya (India) — the local incumbent
- Conventional: predictions, reminders, community, pregnancy mode. **No transparent hormone-education framework visible in 2026** — a gap for an India-first app.

### The gap
Nobody offers **free, transparent, on-device hormone education with honest uncertainty**: competitors either paywall the insight (Flo/Clue), dress it in astrology (Stardust), or sell prescriptive lifestyle programs on disputed science (MyFlo). Sakhi can own "here's the textbook pattern, here's what it may mean, here's what we don't know."

---

## 2. Medical accuracy — the hormone curves

### What the curves describe
A **typical 28-day ovulatory cycle** (day 1 = first day of bleeding, ovulation ~day 14). Only ~12% of women have a consistent textbook 28-day cycle with regular day-14 ovulation (Colenso-Semple et al., McMaster, J Physiol 2025 — the cohort was screened for 3 months to find regular cyclers). **The curves are a population-typical template, not a personal map.** That sentence must appear wherever the curves appear.

### Encodable data: relative levels (0–100), 10 sample points
Each hormone normalized to **its own maximum** (100 = that hormone's cycle peak). **Never plot hormones on a shared absolute axis** — units differ (pg/mL vs ng/mL vs mIU/mL) and a shared axis would be actively misleading. Use per-hormone mini-curves or one chart with "relative level" per series.

Derived from the standard teaching dataset (Foglia/ExploreBiology day-by-day table, consistent with clinical reference ranges: prepladder/Vida Fertility — day 2–3 FSH 5–20, LH 2–10, estradiol 20–50 pg/mL; ovulatory LH 25–100 surge, estradiol >200; day-21 progesterone 5–20 ng/mL):

| Cycle day | Phase | Estrogen | Progesterone | LH | FSH | Testosterone* |
|---|---|---|---|---|---|---|
| 1 | Menstrual | 13 | 5 | 12 | 50 | 20 |
| 4 | Menstrual | 30 | 8 | 24 | 78 | 35 |
| 7 | Follicular | 57 | 10 | 16 | 78 | 50 |
| 10 | Follicular | 87 | 13 | 21 | 61 | 70 |
| 12 | Follicular | 100 | 13 | 40 | 100 | 90 |
| 13 | Ovulatory | 96 | 15 | 100 | 72 | 100 |
| 14 | Ovulatory | 87 | 17 | 77 | 50 | 95 |
| 17 | Luteal | 52 | 48 | 13 | 44 | 70 |
| 21 | Luteal | 11 | 100 | 4 | 39 | 55 |
| 28 | Late luteal | 11 | 7 | 9 | 44 | 30 |

\*Testosterone: approximate/illustrative curve — rises across the follicular phase, peaks at midcycle (~43.6 ng/dL total T), declines across the luteal phase (Huang et al., *Fertility & Sterility* 2022, PMID 36371319, LC-MS/MS in 21 healthy women; corroborated by Rothman et al. 2011, PMID 21070796). Day-by-day shape is interpolated, not measured — label it "approximate."

### The story each curve tells (for copy)
- **Estrogen:** low during bleeding → steady climb through the follicular phase → sharp pre-ovulatory peak (~day 12) → brief dip → moderate secondary rise mid-luteal → falls steeply before menstruation.
- **Progesterone:** near-zero until ovulation → climbs steeply after ovulation → dominant hormone of the mid-luteal phase (~day 21) → collapses if no pregnancy → bleeding begins.
- **LH:** low and flat most of the cycle → **one dramatic spike** (~day 13, the LH surge) that triggers ovulation → back to baseline within days.
- **FSH:** elevated early (recruits follicles) → dips as estrogen rises → small peri-ovulatory bump → low through the luteal phase → begins rising again just before the next bleed.
- **Testosterone:** gentle rise to a midcycle peak, gradual luteal decline. Modest amplitude vs. the gonadotropins — include only if the UI can avoid implying it's a "male hormone spike."

### Disputed / handle-with-care
- **Exact ovulation day** varies widely (day 10–20+ is normal); the day-13/14 LH surge is a template anchor, not a prediction.
- Testosterone's day-by-day shape is interpolated from phase-level data — never present as measured daily values.
- Absolute values vary enormously between individuals and assays (LC-MS/MS reads lower than old immunoassays — Rothman 2011); that is precisely why the UI must use **relative** curves.

---

## 3. What hormonal changes reflect — established vs. folk

### WELL ESTABLISHED (safe to state plainly)
1. **Cramps ← prostaglandins.** Late-luteal progesterone withdrawal triggers endometrial release of PGF2α/PGE2 → uterine contractions + vasoconstriction + ischemia → cramps, worst on days 1–2. Pain intensity correlates with prostaglandin concentration; NSAIDs work by blocking their synthesis. (RACGP/AJGP dysmenorrhea review; PMC primary-dysmenorrhea pathophysiology reviews.)
2. **BBT rise ← progesterone.** Core body temperature runs **0.3–0.7 °C higher in the luteal phase**; progesterone is thermogenic (hypothalamic set-point), estrogen slightly lowers temperature. (PMID 33123618, *Temperature* review.)
3. **PMS clusters in the late luteal phase.** Bloating, breast tenderness, irritability, mood swings, headache, appetite change in the 7–10 days before bleeding (ACOG criteria: luteal-phase timing + symptom-free remainder of cycle). **Mechanism is genuinely debated** — withdrawal vs. abnormal sensitivity to normal hormone *change* (NIMH Schmidt experiments: in susceptible women, *both* add-back and withdrawal can provoke symptoms; natural-cycle hormone levels mostly don't differ between PMDD and non-PMDD women). Honest copy: "PMS symptoms cluster here; the exact mechanism is still being studied."
4. **Libido often peaks peri-ovulation.** Weight of evidence (LH-test-confirmed longitudinal studies; Roney & Simmons UCSB review; 2024 multi-cycle study) supports a midcycle rise in sexual desire, driven by rising estradiol (+ testosterone) while progesterone is still low; desire tends to dip mid-luteal. **Always with "many people notice… varies a lot between individuals."**
5. **Menstrual migraine ← estrogen withdrawal.** Established trigger for a susceptible subgroup (Raffaelli et al. 2023; Pavlovic et al. 2016).
6. **Wearable signals track the luteal phase:** sleeping heart rate climbs, HRV dips lowest pre-menstrually, skin temperature runs warm — tracks progesterone in within-person studies (pooled wearable evidence). Mark as "emerging, from wearable studies" if shown.

### COMMONLY EXPERIENCED, EVIDENCE MIXED (say "some people notice," never deterministic)
- Energy/mood lift in the late follicular phase; lower energy during bleeding (partly anemia-adjacent blood loss, partly just… bleeding).
- Skin changes across the cycle (luteal breakouts plausibly androgen/progesterone-related; evidence is thin — apps overstate this).
- Sleep disruption pre-menstrually; appetite/food-craving shifts.

### CLAIMS TO AVOID (apps say these; the evidence doesn't support them)
1. **"Cycle-sync your workouts for better muscle gains."** DEBUNKED: McMaster 2025 (Colenso-Semple, *J Physiol*) — cycle phase had zero effect on muscle protein synthesis. Do not prescribe phase-based training for hypertrophy/strength.
2. **"Your cognition/productivity changes across phases."** A 2025 meta-analysis "does not support myths that women's cognitive abilities change across the menstrual cycle" (objective performance; perceived performance may shift). Never imply someone is less capable in any phase.
3. **"Estrogen makes your skin glow / makes you happier"** as deterministic statements. Estrogen modulates serotonin systems, but direct mood claims are folk-heavy; psychiatrist Andrew Novick: hormonal influence is "subtle" and "part of a much larger story" — sleep, mental health, exercise, and nutrition dominate.
4. **"Hormones explain all your moods/motivation."** Same source — never present hormones as the key to all moods.
5. **Precise fertile-window claims from calendar data alone** — 15–25% accuracy for irregular cycles. The curves are educational, not a fertility oracle.
6. **"You are infertile/fertile today"** — Sakhi is not a contraceptive device; Clue's Play listing carries this warning and Sakhi must too if ovulation is ever dated.
7. **"Balance your hormones" product language** — implies a diagnosable imbalance the app cannot assess; also a short hop to supplement marketing Sakhi will never do.
8. **Astrology-personality framing** (Stardust's lane) — not Sakhi's voice.

### Suggested per-phase "what you might notice" (all phrased as maybes)
- **Menstrual (days ~1–5):** cramps (prostaglandins, worst days 1–2 — established); lower energy; hormones at their lowest.
- **Follicular (~6–13):** estrogen climbing; many notice steadier energy and mood as bleeding ends.
- **Ovulatory (~13–15):** LH surge → ovulation; estrogen near peak; many notice higher desire; brief estrogen dip can bring a day of spotting/mood wobble for some.
- **Luteal (~16–28):** progesterone dominant → warmer body temp (+0.3–0.7 °C), possible bloating/breast tenderness; late luteal: PMS cluster for many (mechanism still studied); hormone withdrawal → bleeding restarts the cycle.

---

## 4. Safety / copy rules

1. **"Typical pattern" framing everywhere.** Header line on every hormone view: *"This shows a typical pattern, not your measured levels. Sakhi doesn't test hormones — yours may differ."* Only ~12% of cycles match the textbook template; say so once, plainly.
2. **"Not medical advice"** on the section, consistent with the rest of the app.
3. **Irregular cycles:** the curves assume an ovulatory cycle. If the user has an active irregularity flag (Sakhi already ships FIGO-aligned flags), show a banner: *"These curves describe a typical ovulatory cycle. Your pattern has been flagged as irregular, so take this as background — not a map of your month."* Link to the flag detail. Never overlay the template on their personal calendar as if it fits.
4. **Hormonal contraception:** like Clue, suppress or caveat the curves when hormonal birth control is in use (Sakhi doesn't currently track contraception — if/when it does, this rule activates).
5. **No diagnosing, no prescribing:** describe, don't advise. "Some people find heat helps cramps" is fine; "take ibuprofen" is prescribing — avoid. (Noting *why* NSAIDs work mechanistically is education; recommending them is advice. Keep the line.)
6. **No fertility claims, no contraception use-case.** If ovulation is ever dated in UI, carry Clue-style "not a contraceptive" language.

---

## 5. Privacy

**Nothing sensitive.** This is static, bundled educational content — the same curves and text for every user, computed from zero personal data. No new data collection, no new permissions, no network. The feature does not read the user's logs to render (phase position comes from existing local cycle data already used by the calendar). Confirm in copy if useful: "This page uses no personal data."

---

## 6. Business-model fit (free-forever, no ads)

Educational depth is pure differentiation with zero marginal cost:
- Flo/Clue paywall the good stuff (Premium/Plus) — Sakhi giving it free is the sharpest possible contrast: *"understand your cycle" shouldn't be a subscription.*
- Stardust proves demand for hormone visualization; MyFlo proves people pay $28/mo for phase content — Sakhi offers the honest, evidence-graded core for free.
- Trust compounding: evidence-graded claims ("established" vs "still being studied") build exactly the credibility the category lost to alarmism and paywalled insight.
- No upsell surface, no affiliate surface, no data surface. The asset is the product's reputation.

---

## 7. Build recommendation

### Where it surfaces
- **Phase detail views** (Sakhi already has phase-aware theming + calendar): tapping a phase (or a "Why this phase feels this way" affordance on the calendar/Insights screen) opens a phase card.
- **Insights screen**: a compact "Your hormones this cycle" strip linking to the full phase cards.
- Reuse the existing phase color system for the curves — visual continuity with the phase theming.

### Content structure per phase card
1. **Header:** phase name + typical day range + the "typical pattern, not your levels" line.
2. **Hormone mini-curves:** the current phase highlighted on small multiples (one mini-curve per hormone, current-phase window shaded). Per-hormone normalization (0–100 relative), labeled "relative level."
3. **"What's happening":** 2–3 plain sentences on the hormone moves (from §2's story-per-curve).
4. **"What you might notice":** 3–5 bullets from §3, each phrased as a maybe; tag each with an evidence grade — *well established* / *commonly reported* / *still being studied*. This grading IS the differentiator; no competitor does it.
5. **Caveat slot:** irregular-flag banner (§4.3) when applicable; "not medical advice" footer.

### Visualization in Flutter (minimal deps)
- **CustomPainter** — recommended. The curves are static data; a small custom painter drawing 4–5 smooth (Catmull-Rom or quadratic-bezier) series with a phase-window highlight needs no dependency, matches Sakhi's theme exactly, and keeps the APK lean. ~150 lines.
- **fl_chart** — acceptable fallback if the team wants interactivity (touch tooltips), but it adds weight for what is fundamentally a static illustration. Prefer CustomPainter.
- Data: encode the §2 table as a `const` list in the domain layer (e.g. `hormone_curves.dart`), values 0–100, with per-point day labels. Builder interpolates smoothly; never imply measured precision (round to integers, no decimals).

### Interaction with existing irregularity flags
- Flags and curves are complementary, not contradictory: flags say "your pattern is unusual," curves say "here's the usual pattern for context."
- Rule: **any active irregularity flag → the §4.3 banner on every hormone view.** Dismissal of the banner is per-session (don't persist — the caveat should reappear; it's load-bearing honesty).
- The doctor PDF already notes variation >9 days; no change needed there.

### What NOT to build
- No per-day "your estrogen is HIGH today" personalization — we don't measure it.
- No fertile-window countdown derived from the template curves.
- No symptom-prediction ("expect cramps tomorrow").
- No workout/diet prescriptions per phase (debunked — §3).
- No hormone "scores," balances, or imbalances language.
- No sharing/export of the educational content into partner mode as if it were personal data (it's static; partner sharing rules from the partner-mode brief still apply to personal data only).

---

## Sources
- Hormone day-by-day teaching dataset (Foglia/ExploreBiology, adapted): http://fchsbiology.weebly.com/uploads/1/3/7/0/13701553/labmenstrualcycle.pdf
- Clinical reference ranges: https://www.prepladder.com/neet-pg-study-material/physiology/menstrual-cycle-hormones-estrogen-progesterone ; https://vidafertility.com/en/female-hormone-analysis-lh-fsh-estradiol-prolactin-progesterone-amh/
- Testosterone midcycle peak (LC-MS/MS, n=21): Huang et al., Fertil Steril 2022 — https://pubmed.ncbi.nlm.nih.gov/36371319/ ; Rothman et al. 2011 — https://pmc.ncbi.nlm.nih.gov/articles/PMC3005029/
- BBT +0.3–0.7 °C luteal (review): https://pubmed.ncbi.nlm.nih.gov/33123618/
- Prostaglandins → dysmenorrhea (mechanism + NSAID evidence): https://pmc.ncbi.nlm.nih.gov/articles/PMC8943241/ ; https://www1.racgp.org.au/ajgp/2024/january-february/dysmenorrhea
- PMS/PMDD mechanism debate (NIMH Schmidt experiments; 2025 replication): https://github.com/freegym/freegym-wiki/blob/HEAD/Womens-Health/Menstrual%20&%20Hormonal%20Health/35-does-estrogen-withdrawal-explain-more-than-migraines.md ; https://pmc.ncbi.nlm.nih.gov/articles/PMC6888463/
- E2/P4 withdrawal → perimenstrual mood worsening (RCT): https://www.nature.com/articles/s41398-022-02294-1
- Libido peri-ovulatory peak (reviews + LH-confirmed studies): https://labs.psych.ucsb.edu/roney/james/roneysimmons.published.pdf ; https://biologyinsights.com/does-sex-drive-increase-during-ovulation/
- Cycle-syncing workouts debunked (McMaster, J Physiol 2025): https://news.mcmaster.ca/researchers-debunk-common-beliefs-about-cycle-syncing-and-muscles/
- Cognitive-performance myths meta-analysis; Novick "subtle" quote: https://parlournews.com/cycle-syncing-should-women-really-be-adapting-work-around-their-menstrual-phases/
- Clue Cycle Phase Insights (6 subphases, hidden with hormonal BC): https://support.helloclue.com/hc/en-us/articles/30091944010141-How-can-I-learn-about-my-different-cycle-phases
- Flo premium phase insights / AI symptom-phase analysis; Stardust hormone visuals; MyFlo pricing: https://www.go-go-gaia.com/blog/cycle-syncing-app-guide.html ; https://medium.com/@anadumitrescucycle/best-period-apps-for-hormonal-balance-insights-in-2026-track-and-understand-your-cycle-like-a-pro-674ff1b4e4fb
