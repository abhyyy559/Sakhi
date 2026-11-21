# Cycle Echo — design spec (2026-11-22)

## Concept

"Your own days, explained." A period tracker can tell you a date; Echo tells
you what your own entries show, with the evidence attached. It makes a private
tracker feel like a companion that reasons, without a cloud model or a medical
claim.

## Data flow

1. `DailyLogDao.watchAll()` and `watchAllSymptoms()` stream local rows.
2. `echoReportProvider` maps Drift rows into pure `EchoLog` objects and joins
   symptom names by `dailyLogId`.
3. `buildEchoReport()` (pure Dart, no Flutter/Drift) assigns each log a cycle
   index and phase, then applies four deterministic rules.
4. `EchoScreen` at `/echo` renders the report; Insights links to it.

## Rules (no ML, no black box)

- **Mood by phase:** a phase needs at least 3 logged mood days and must differ
  from the user's overall mood mean by at least 0.6 (5-point scale).
- **Sleep and mood:** at least 3 days each above/below 7 hours, with a 0.6
  difference in mean mood. Stated as association, never cause.
- **Symptom by phase:** at least 2 occurrences in the same phase across at
  least 2 distinct cycles, and a majority of that symptom's days in that
  phase.
- **Energy trend:** first logged cycle vs later ones, at least 3 days each,
  difference at least 0.7.
- **Gate:** fewer than 2 period starts or fewer than 6 daily logs → no
  insights; an explicit "keep logging" card.

Every insight carries `evidence` (exact date + logged value), a confidence
label (`clear` for 4+ days, `possible` for 2–3) and a non-medical suggestion.

## Safety constraints

- No diagnosis, risk score, probability or hormone measurement.
- No network calls, no analytics, no new permissions.
- Copy is hedged: "in your logged days", "association, not proof of cause".
- Banned-phrase regression test covers PCOS score, risk score, probability,
  hormone-level claims and guarantees.

## Verification

- `test/cycle_echo_test.dart`: data gate, all four rules with evidence,
  banned-phrase scan, determinism.
- Full suite after integration: 245 passed / 4 skipped / 0 failed;
  `flutter analyze` clean; goldens regenerated for the new Insights card.

## Non-goals for this version

No cloud inference, no BYOK model, no symptom prediction, no export, no
diagnosis, no push notification about an insight.
