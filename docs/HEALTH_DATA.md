# Imported health data — what Sakhi actually reads, and where it's shown

You were confused; this is the honest map. **Not medical.** Imported data is
read-only context, never a diagnosis, never a guarantee, and not “everything.”

## What is actually imported today

### Android — Health Connect (read-only, per-type opt-in)

Sakhi reads **exactly four types**, read-only, only with explicit permission,
into the on-device encrypted DB. `app/lib/features/health_connect/`:

| Type | Unit | Meaning |
|---|---|---|
| **steps** | count | daily step total |
| **sleep** | hours | last night's sleep (sessions that ended that day, summed) |
| **hydration** | liters | water intake logged in the source app |
| **exercise** | minutes | workout sessions that day |

**Not imported:** calories burned, heart rate, weight, body temperature,
resting heart rate, distance, nutrition, SpO2, or “everything.” A request to
show calories/water/everything is **not built**. “Water count” = hydration
liters from the source; Sakhi does not invent water.

Honesty: Android **Activity Recognition** is requested for steps (Health
Connect silently denies steps otherwise); revocation deletes imported data;
read-only; nothing is written back to Health Connect; not medical.

### iOS — HealthKit

**Not implemented.** iOS builds exist, but **no HealthKit import** ships.
“iOS users will get it” is **not a current claim**. Apple Health import is a
**roadmap target**, not built.

## Which screen?

Pick one primary, don't scatter it.

- **Today:** imported data lives on a **dedicated Health Connect screen** +
  a small context card, **and** a **read-only “Imported (read-only)” card on
  Insights** (`_ImportedHealthCard`) showing only the 4 real fields +
  “read-only, not medical,” hidden when nothing is imported. Backed by tested
  pure-Dart `app/lib/features/cycle_tracking/domain/imported_health.dart`
  (`ImportedHealthSummary`, `importedHealthLines`; `app/test/imported_health_test.dart`).
  It does **not** alter cycle predictions. **Not** a medical dashboard.
  Rendering on a real device is unverified.
- **Recommended (not built here):** keep the **dedicated screen as source of
  truth**, and add a **single read-only “Imported (read-only)” card on
  Insights** (and/or Home) showing only the **4 real fields** + “from Health
  Connect, read-only, not medical.” **Do not** add calories/water we don't
  import. **Do not** put it behind PIN by default, but offer **discreet /
  hide-on-shared-screen** since it can be sensitive.
- **“Inside screen or password/insights are dashboard?”** Clarifying: there is
  no required PIN to *see* imported data, but app lock can hide everything;
  don't claim a separate medical dashboard. Keep **one** choice, don't
  duplicate on many screens.

## Honesty

- No “everything that kind of stuff will be getting back.” Only the 4 fields.
- No calories unless a real source field is added + verified.
- No medical interpretation; no diagnosis; not used to guarantee anything.
- Local-first; imported copy is on-device; optional cloud would be separate +
  off by default + not medical.

## Not done / blocked

iOS HealthKit; calorie/heart-rate/weight import; a new dashboard screen;
verification on a real device + a real source app. User-driven testing.
