# Sakhi feature modules & key files

Working name; MIT; Android + iOS; **not medical**. This file maps each feature area to
its code so it can be handed to another model for a focused review. Paths are
relative to repo root; the app is `app/`, the static website is `public/`
(built from root `index.html` + `site.css` + `theme.js` + `docs-html/` by
`npm run vercel-build`).

## App structure

```
app/lib/
  main.dart                     bootstrap + MaterialApp(theme/darkTheme/themeMode)
  core/
    theme/                      sakhi_design.dart (SakhiColors), sakhi_redesign.dart (Redesign), app_theme.dart, phase_colors.dart, app_theme_controller.dart, theme_aware.dart
    lock/                       AppLockGate, LockScreen, PinPad, AppLockController
    notifications/              notification_service.dart, reminder_providers.dart
    database/                   app_database.dart (Drift), encrypted_database.dart (SQLCipher), database_provider.dart
    routing/                    app_router.dart
    branding/                   sakhi_wordmark.dart, loading_logo.dart, splash_video.dart, welcome_film.dart
    utils/                      clock.dart (nowProvider), date_utils.dart
  features/
    cycle_tracking/             main feature (see below)
    partner_mode/               local Wi-Fi partner sharing (see below)
    health_connect/             read-only Android Health Connect import
    settings/                   Settings screen, user_profile.dart, health_context.dart
    wellness/                   wellness screen
    widgets/                    home-screen widget snapshot (widget_snapshot.dart)
    mcp_bridge/                 optional on-device MCP bridge
app/test/                       300+ tests; goldens in app/test/screenshots/
```

## Cycle tracking (`app/lib/features/cycle_tracking/`)

**Domain (pure Dart, tested):**
- `domain/cycle_math.dart` cycleDaysBetween, intervals, averageCycleWindow=3, figoVariationThresholdDays=9, periodLengthForSpan…
- `domain/cycle_phase.dart` `phaseForDay`, `predictedNextPeriod`, `predictedFertileWindow`, `predictedOvulationDay`, `predictedPmsWindow`, `periodLengthForSpan`
- `domain/cycle_stats.dart`, `domain/insight_engine.dart` (deterministic insights; not medical)
- `domain/reminder_schedule.dart` `computeReminders`, `predictedNextPeriod` reminder timing, `ReminderTone`, discreet titles
- `domain/hormone_curves.dart` bundled textbook curve table + `HormoneId.roleLine`; `domain/phase_hormone_content.dart`
- `domain/irregularity_flags.dart`, `domain/user_role.dart`, `domain/age_range.dart`

**Data:**
- `data/repositories/cycle_repository.dart` `CycleRepository.addCycle/endCycle/deleteCycle`; `latestDisplayCycleProvider`, `cyclesStreamProvider`, `latestCycleStreamProvider`; rejects future period starts + starts within 10 days + duplicates
- `data/repositories/daily_log_repository.dart` `upsertLog`, `addSymptom`, `removeSymptom`, `getSymptomsForLog`; **future daily logs allowed**

**Presentation:**
- `presentation/providers/home_providers.dart` `currentCycleDayProvider` = `daysBetween(latest.startDate, now)+1`, `currentPhaseProvider`, `nextPeriodEtaProvider`, `averageCycleLengthValueProvider`
- `presentation/screens/home_screen.dart`, `calendar_screen.dart`, `log_period_screen.dart`, `onboarding_screen.dart`, `insights_screen.dart`, `phase_hormone_screen.dart`
- `presentation/widgets/hormone_cycle_chart.dart`, `hormone_mini_curves.dart`, `cycle_ring.dart`, `symptom_chip.dart`, `sakhi_nav_bar.dart`
- `lib/motion/` `SakhiRewards`, `SakhiLottie`, `SakhiFeedback`, `CycleRing` (motion; `prefers-reduced-motion`)

**Future-date bug (fixed):** `LogPeriodScreen._logPeriodStart` no longer clamps a future day to today; future days are check-in only; `CycleRepository.addCycle` rejects future starts. Regression tests: `app/test/log_period_future_test.dart`, `app/test/` cycle math/phase tests.

## Onboarding (`onboarding_screen.dart`)

5 pages: welcome → **role** (`UserRole` tracker/supporter/explorer) → **identity** (`GenderIdentity`, on-device only, never used for routing) → privacy → permissions → last period start (default `today()`, picker `firstDate=today-90`, `lastDate=today`) + optional `AgeRange`. Saves `_lastPeriodStart` via `addCycle`. No intro **Skip**. **Open item (not yet fixed): role page does not require identity; the copy doesn't yet encode tracker→female / supporter→either logic.**

## Partner mode (`app/lib/features/partner_mode/`)

- `domain/partner_summary.dart` shareable aggregate; `domain/partner_sync.dart`, `domain/pairing_crypto.dart`, `domain/partner_sharing.dart`, `domain/partner_connection.dart`
- `data/repositories/partner_repository.dart`, `partner_pairing_service.dart`, `partner_pairing_server.dart`, `partner_share_store.dart`
- `presentation/screens/partner_screen.dart`, `partner_setup_screen.dart`, `partner_pairing_screen.dart`, `partner_scan_screen.dart`
- Supporter **connects + views only**; sharing granted by tracker. Local Wi-Fi only; no internet partner. Honest status string `Not synced yet.`

## Health Connect (`app/lib/features/health_connect/`)

Read-only; types steps/sleep/hydration/exercise; `health_connect_gateway.dart`, `health_connect_repository.dart`, `health_connect_dao`, `health_connect_foreground_sync.dart`; never writes back, never uploads, never changes cycle; disconnect deletes imported rows. Screens `health_connect_screen.dart` + transparency copy; Insights `_ImportedHealthCard`. Android `minSdk 26`. **No iOS HealthKit.**

## Notifications (`app/lib/core/notifications/` + `reminder_schedule.dart`)

- `notification_service.dart` flutter_local_notifications; channel `sakhi_reminders`; Android `@mipmap/ic_launcher`; no exact-alarm; no network; permission-gated (`Permission.notification.isGranted`); serialized `_serialized` mutex; `_suppressedNudgeIds` persisted; discreet by default.
- `reminder_providers.dart` `notificationServiceProvider`, `cycleRemindersProvider`, `notificationSyncProvider` (watched in `main.dart`; re-runs on prediction change; best-effort, logs `[notifications] init failed…`).
- `reminder_schedule.dart` `computeReminders`, `ScheduledReminder`, `daysUntil`, period/fertile/log-nudge/PMS types, `ReminderTone`.
- **No in-app notification inbox / “notifications working” indicator yet.** Verification today = OS permission + scheduled list; device QA via Android `adb shell cmd notification` / `dumpsys notification`. Settings has “Discreet notifications”. Onboarding permissions page owns asking; service never nags. `cancelTodaysLogNudges` called on log save; `notificationServiceProvider.notificationService`.
- **Not verified on your phone in this session.** No SMS/email/cloud pushes.

## Settings / profile (`app/lib/features/settings/`)

`settings_screen.dart` (Appearance/System-Light-Dark, role + Switch role, app lock, discreet notifications, Health Connect, version), `user_profile.dart`, `app_theme_controller.dart`. **Open item: name + profile picture customization after onboarding not built.**

## Theming (`app/lib/core/theme/`)

Single source of truth `SakhiColors.brightness` mirrored in `MaterialApp.builder`; `SakhiColors`/`Redesign` brightness-aware; `accentText`; `buildAppTheme`/`buildDarkAppTheme`. Website mirrors with CSS variables `[data-theme=dark]` + `theme.js`. **Light mode unchanged; dark = same tokens inverted.**

## Predictions / export

- Prediction: `cycle_phase.dart`, `cycle_math.dart`, `insight_engine.dart`, `reminder_schedule.dart`; honest “typical pattern, not measured” hormone chart.
- Export: `_DoctorExportCardState._export()` in `insights_screen.dart` + `app/lib/features/cycle_tracking/domain/doctor_report.dart` `buildDoctorReportPdf(DoctorReportData)`; writes `sakhi-cycle-summary-YYYYMMDD.pdf` to temp dir, shares via `SharePlus`/`XFile` (FileProvider), NOT deleted immediately (`sweepStaleDoctorReportPdfs` at launch). PDF uses bundled fonts; says **not medical**. **Reported “export not working” is NOT re-verified in this Module-1 pass; listed for Module 4.**

## Deferred / not built

Community (posts/tips, no chat), cloud sync, native home-screen widgets (partial `widgets/widget_snapshot.dart`), iOS HealthKit, real profile photo, profile name editing. SFX optional; Lottie assets in `app/assets/lottie`, SFX in `app/assets/sfx`, brand in `assets/motion/design`, `Sakhi-assets by claude/Sakhi-Everything`.
