# How Sakhi estimates a cycle

All inputs and calculations stay on the device. The primary inputs are the first days of logged periods. Symptoms, body measurements and wellness choices do not silently shift dates.

## From logs to an estimate

1. **Take a snapshot.** Work with local calendar dates through today. Ignore future starts, sort entries and retain the earliest start in each group of starts less than ten days from that retained date. Preserve the underlying history.
2. **Calculate intervals.** Measure gaps between consecutive retained starts using calendar days. The model uses intervals of 20–45 days. This is a modelling choice. Shorter or longer cycles remain visible in history and pattern checks.
3. **Choose a centre.** Add the median of up to three recent eligible gaps to the latest retained start. With two observations, round the midpoint down. With no eligible gaps use 28 days and mark the estimate as learning. Without a start there is no personal forecast. A missed date never gets rolled forward by a fictitious cycle.
4. **Look back.** For each eligible interval after the first, estimate its length using only prior eligible intervals. Average the absolute differences over the last six such comparisons. The default first guess and excluded gaps do not enter this average. It describes a selected part of past history and can understate future error.
5. **Show a planning range.** Use the largest of two days, half the spread of eligible gaps in the last six observed intervals rounded up, and the historical mean absolute error rounded up. Use a minimum of five days when there are fewer than three eligible intervals in that window or any gap was excluded. This is a heuristic, with no guaranteed coverage or probability.
6. **Explain the evidence.** Fewer than three usable gaps show “Still learning”. An omitted recent interval or a spread above five days gives “Timing varies”. Other histories show “Steady history”. A late estimate stays anchored to the original date. After three weeks the dashboard asks the user to check the dates.

For example, gaps of 28, 35, 28, 55 and 28 days retain a 28-day median. The model skips 55 for forecasting and still shows it in history. Earlier guesses missed by 7, 3 and 0 days for the eligible intervals after the first. The planning range extends five days on each side because one recent gap was excluded.

## Phases and reminders

- A valid recorded end date takes priority over the recent mean bleed duration and the initial five-day illustration. The estimate uses up to six valid spans between one and fourteen days.
- The three-day ovulatory illustration is centred 14 calendar days before the estimated next start. The illustrative fertile window starts five days before that centre and ends one day after. Bleeding takes precedence in the colour display. The 28-day teaching charts remain examples, with each hormone normalized to its own peak.
- Pregnancy mode removes period and fertile forecasts, including predicted fields in partner summaries and scheduled reminders. Previously shared copies are outside the device’s control.
- The centre and planning range are separate from descriptive averages in Insights. Cycle Echo compares days the person actually logged. Its associations cannot establish a cause.
- Health context, check-ins and feedback influence on-device suggestions. Pattern flags remain gated by age and history. No cloud service receives records for ranking.

The [NHS cycle guide](https://www.nhs.uk/conditions/periods/fertility-in-the-menstrual-cycle/) explains why timings vary. The model cannot confirm ovulation, prevent pregnancy or diagnose a condition. The educational material also draws on [WHO guidance on PCOS](https://www.who.int/news-room/fact-sheets/detail/polycystic-ovary-syndrome) and [NHS guidance on period pain](https://www.nhs.uk/symptoms/period-pain/).

## Verification

The implementation lives in `cycle_phase.dart`, `cycle_math.dart` and `forecast.dart`. The live provider is in `presentation/providers/home_providers.dart`. Tests cover fixed and alternating intervals, missing history, excluded gaps, leap dates, shuffled duplicates, every model length, late dates and pregnancy mode. Synthetic tests check software behaviour. Real-world accuracy still requires independent validation.
