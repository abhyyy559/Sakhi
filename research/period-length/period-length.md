# Research paper — period (menstrual bleeding) length

**Question:** is a period "1–2 days max," or ~5 days? Is Sakhi's menstrual model honest?

## Findings (sourced, NOT medical advice)

**Typical menstrual bleeding lasts ~2–7 days; average ~4–5 days. "1–2 days max" is NOT
supported.** 1–2-day periods exist for some people but are not the norm.

- **NHS (UK):** period **2–7 days, usually ~5 days**; heaviest first 2 days. ("Periods"; "Period problems".)
- **MedlinePlus (US NIH):** **3–7 days**; light or heavy; regularity takes years. ("Menstruation".)
- **Cleveland Clinic:** flow/spotting **2–7 days**; most people **3–7**. ("How Long Should Your Period Last?"; "Menstrual Cycle".)
- **Wikipedia (largest menstrual-app-data study):** **mean cycle 29.3 days; bleeding typically 2–7 days.**
- **Menorrhagia (eMedicine/Medscape, medical source):** normal cycle 21–35; **bleeding avg 7 days**, flow 25–80 mL; >7 = menorrhagia → see clinician. *(informational; not medical advice.)*
- **Short (1–2 day) periods** can occur; **longer/shorter than typical isn't automatically abnormal**; **"not medical."**
- **Sakhi's own honest research** (`docs/CLAIM_AUDIT.md`, `docs/PRIVACY_ARCHITECTURE.md`, `docs/INSIGHTS_AND_ALGORITHM.md`).

## What Sakhi currently does (verified in code)

- **`sanePeriodLengths`** (`cycle_math.dart`): inclusive `start..end`, `days = between(start,end)+1`, keeps **1..maxSanePeriodDays (14)**; **1-day (start==end) → 1, kept;** drops `end==null`, `days<=0`, `days>14`. **No hardcoded 5.**
- **`avgPeriod`** = user's **own** logged data. **If you log 1–2 days, it shows 1–2.** 
- **Default menstrual calendar rendering:** `phaseForDay` returns **menstrual = day ≤ 5** (`if (day <= 5) return CyclePhase.menstrual;`); `phaseForDay(cycleStart, date)` **does not take actual period length.** Calendar uses `PeriodCycle(start,end)` + `phaseForDay`. 
- **No "1–2 day max" enforcement.** 

## Honest finding / bug

- **User reported app shows ~5-day bleeding; user believes 1–2.** 
- **Research:** typical **2–7 (~4–5)**; app uses **user's own logged** length; app `phaseForDay` **menstrual=day1-5**. 
- **NOT correct to force "1–2 days."** But there IS a real modeling gap: **`phaseForDay` marks menstrual through day 5 even for a 1–2-day logged period.** 

## Recommendation (honest, buildable, not medical)

1. **Don't force 1–2.** Keep typical 2–7 + own-data. **Don't claim accuracy.** 
2. **Make menstrual span respect actual period length:** `phaseForDay(cycleStart, date, periodEnd)` → menstrual only while within logged end; **default fallback ~4–5 when end unknown** (research ~4–5); **not always day1-5.** 
3. **Honest wording:** "typical 2–7 days; yours is yours; not medical." 
4. **Verify with tests + render check + real data; can't verify user's own periods from here.**

## Verdict for user

You're half-right: **app can show ~5** (menstrual=day1-5 + research ~4–5 + if you log 5 days). **But research doesn't say max 1–2.** If *your* periods are 1–2 days, **log end dates** + it should show 1–2 (pending fix #2); **today `phaseForDay` may still paint day1-5.** **Not a "1–2 days" app bug per research; a menstrual-span modeling gap.**
