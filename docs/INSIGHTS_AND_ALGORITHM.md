# Insights + the algorithm — honest, on-device, no-data

> Goal you set: real numbers + clear cycle/body understanding + hormones + a **complex
> algorithm** + advanced features, **without** taking user data. This page says **exactly
> what exists today, the one honest conflict, and the honest on-device design** — no
> cloud-AI claims, no medical claims, nothing invented.

## 0. The one honest conflict (not watering down)

You asked for an algorithm **"like Instagram or YouTube level."** Those are **server-side
recommendation engines** built on **massive cross-user data + identity + cloud + usage
tracking + (usually) ads.** That is **structurally incompatible** with Sakhi's promise:
**no account, no cloud, no analytics, no data collection, no ads, on-device.** 

You can't honestly have both. **Not building a fake.** The honest version:

- **On-device recommendation** from **your own data + bundled, sourced education.**
- **No cross-user collaborative filtering** (that needs shared user data + a server + identity).
- **No cloud AI / no LLM sending your logs anywhere.**
- **No medical/diagnosis; not accuracy-guaranteed.**

Your clear goal — **"giving numbers + actual data + helping users know their cycle + body +
hormones + education, while taking nothing"** — is **exactly an on-device explainable
insight engine.** Sakhi is building that.

## 1. What exists today (honest, in code)

**All insights are deterministic, explainable, computed on-device. No ML/cloud. No network.**

- **`CycleStats.from`** (`cycle_stats.dart`): average cycle, average period, shortest,
  longest, **regularity label + detail + variation**, **cycle count**, **cleaned gaps**
  (**duplicate/out-of-order/close starts collapsed**; plausible 20–45 day intervals;
  **no absurd "55 days"**), cycle history. Pure, tested.
- **`cycle_math.dart`**: shared arithmetic (`cycleIntervals`, `recentRange`, `sanePeriodLengths`,
  `cycleHistoryRows`, `figoVariationThresholdDays=9`, `veryRegularMaxVariationDays=2`,
  `fairlyRegularMaxVariationDays=5`, `min/max bleed`, recent windows). Deterministic.
- **Cycle prediction** (`cycle_phase.dart`): cycle day, **phase** (menstrual/follicular/
  ovulatory/luteal), next-period estimate; `phaseForDay`; `collapsePeriodStarts`;
  `minPeriodStartGapDays=10`; **not accuracy-guaranteed; not fertility/contraception; not medical.**
- **Cycle Echo** (`echo/`, `/echo`, `echo_screen.dart`): **our differentiator.** Patterns
  from **your own past days**; **not a guess; not a population average; every insight shows
  the evidence; not medical; not diagnosis; not hormone testing.** Pure-Dart, tested, on-device.
- **FIGO-*style* irregular-cycle flags** (`irregularity_flags.dart`, `irregularity_cards.dart`):
  transparent rule-based flags; **insights only; NOT a diagnosis; NOT screening; NOT
  contraception; NOT a medical device; adolescent guard; data gate; not a treatment rec;**
  honest wording; **never leaks to notifications/lock screen/widgets/partner auto-share;**
  **not medical.** NOT "clinical."
- **Hormone education** (`phase_hormone_screen.dart`, `hormone_phase`, `_HormoneStrip`,
  `phase_colors`): **typical hormone patterns by phase; clearly NOT measured levels; Sakhi
  does not test hormones; not medical.** User: "hormones how they are playing with them" —
  **honest = show *typical* patterns + your cycle phase; NOT claim to measure your hormones.**
- **Symptom tracking + counts** (`symptom_chip`, `symptomCountsProvider`, `_SymptomPatternsCard`):
  logged symptoms; on-device counts; **no diagnosis; correlation ≠ cause; not medical.**
- **Sleep/energy/flow/mood + Health Connect read-only context**: display-only; source of
  truth = manual logs; **never written back; never sent.**
- **Doctor PDF** (`doctor_report.dart`): on-device summary; **not a medical record/diagnosis.**

## 2. The current Insights page (what you called "not good") — honest assessment

`insights_screen.dart` currently shows, in order: **`_AverageHero`** (big avg cycle days +
"Your average cycle"), **`_EchoTeaser`**, **`IrregularitySection`**, **`_StatsGrid`** (Avg
cycle / Avg period / Range / Regularity; **2-col to avoid truncation**; "not enough data"
when empty), **`_HormoneStrip`**, **`SuppliesSection`**, **`_CycleHistoryCard`**,
**`_SymptomPatternsCard`**, **`_DoctorExportCard`**; empty state. 

**Honest gaps you're right about:** it's **mostly static stat cards**, not a rich insight
**feed**; **no recommendation/ranking**; hormone strip is basic; it doesn't show your
**own-history patterns** front-and-center; can't verify rendering here. **Rebuilding it.**

## 3. The honest on-device "complex" algorithm

**Name it honestly: explainable on-device insight engine. NOT "Instagram/YouTube"; NOT
cloud AI; NOT medical.** Design:

1. **Signals (your device only):** cycle starts/dates; period length; cycle length +
   variation; phase; logged symptoms/mood/flow/energy/sleep; notes (local); optional
   read-only Health Connect context; your own past patterns. 
2. **Feature extraction (pure Dart, tested):** collapsed starts; cleaned gaps; own-history
   baselines; recency; symptom↔phase co-occurrence; regularity; trend. 
3. **Scoring + ranking:** generate candidate insights; **score = relevance × novelty ×
   confidence × recency**; **rank**; **show top-N.** 
4. **Every insight MUST show evidence** (counts, dates, your numbers, source of education);
   **confidence label**; **"not medical"**; **not causal.** 
5. **Education recommendation:** match your current phase + patterns to **bundled, sourced**
   typical-pattern content; **no claim to measure hormones; not medical.** 
6. **Nothing leaves device. No training on you. No cross-user. No identity. No server.**

**What "Instagram/YouTube-level" would actually require (NOT honest here):** cross-user
data; identity; a server; cloud AI; ads; usage telemetry; (often) data sales; **breaks
no-data.** 

**"Allergan wave"** — **can't verify** what you mean; if it's a specific waveform/algorithm,
provide it. Not inventing.

**Hormones:** **typical patterns, NOT measured;** can't claim to read/diagnose your hormones.

**Awareness for users:** real numbers from your own logs + honest estimates + sourced
education + Cycle Echo + FIGO-style flags + **not medical** + "you know your body; check
with a clinician." 

## 4. Status + honest next

- **Have:** CycleStats, cycle math, predictions, **Cycle Echo**, FIGO-style flags, hormone
  education, symptoms, Health Connect read-only, doctor PDF. 
- **Rebuilding:** Insights page (cleaner, real numbers, hormone, honest, ranked insights). 
- **On-device profile added:** editable **username + local emoji/letter avatar**, on-device
  only. **Real photo** needs `image_picker` + **Windows Developer Mode / symlinks**; not
  wired. (`docs/PRIVACY_ARCHITECTURE.md`.) 
- **Not claiming:** cloud AI; Clue/Flo parity; medical; hormone measurement; accuracy
  guarantee; cross-user recommendations. 

*Not medical advice. Not a diagnostic tool. Public beta. On-device. No data collected.*
