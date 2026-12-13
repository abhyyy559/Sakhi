# Sakhi feature modules and tests

Paths in the app table are relative to `app/lib/`. Test filenames refer to
`app/test/`. See [feature checks](FEATURE_CHECKS.md) for the redesign and the
[release checklist](RELEASE_CHECKLIST.md) for platform checks.

| User journey | Source | Representative regression tests |
|---|---|---|
| Launch, onboarding and switching roles | `main.dart`, `core/branding/`, `core/routing/app_router.dart`, `features/cycle_tracking/presentation/screens/onboarding_screen.dart` | `experience_test.dart`, `user_role_test.dart`, `supporter_launch_scenarios_test.dart` |
| View or edit a profile, avatar or theme | `features/settings/presentation/settings_screen.dart`, `features/settings/user_profile.dart`, `core/theme/` | `user_profile_test.dart`, `theme_contrast_test.dart`, `screenshots_test.dart` |
| Unlock, recover or reset the local app | `core/lock/`, `core/database/encrypted_database.dart`, `core/database/local_data_reset.dart` | `app_lock_test.dart`, `app_lock_resume_test.dart`, `lockout_persistence_test.dart`, `database_encryption_test.dart` |
| Log periods, check in, browse the calendar | `features/cycle_tracking/data/`, `features/cycle_tracking/presentation/`, `core/utils/clock.dart` | `cycle_repository_test.dart`, `daily_log_dao_test.dart`, `log_period_future_test.dart`, `calendar_clock_test.dart` |
| See estimates and educational content | `features/cycle_tracking/domain/`, `features/insights/`, `features/wellness/`, `features/settings/health_context.dart` | `cycle_echo_test.dart`, `insight_engine_test.dart`, `irregularity_flags_test.dart`, `daily_plan_test.dart`, `phase_hormone_screen_test.dart` |
| Explore phase guides and estimates | `features/learn/`, `features/cycle_tracking/domain/forecast.dart` | `forecast_and_storage_test.dart`, `calendar_predictions_test.dart`, `redesign_journeys_test.dart`, `screenshots_test.dart` |
| Set reminder preferences | `core/notifications/`, `features/cycle_tracking/domain/reminder_schedule.dart` | `notification_service_test.dart`, `reminder_schedule_test.dart` |
| Import or disconnect Android Health Connect | `features/health_connect/` | `health_connect_test.dart`, `imported_health_test.dart` |
| Preview, pair, receive, update or revoke a summary | `features/partner_mode/domain/`, `features/partner_mode/data/`, `features/partner_mode/presentation/screens/` | `partner_ui_test.dart`, `partner_summary_test.dart`, `partner_transport_test.dart`, `partner_sync_test.dart` |
| Export or restore tracking data | `features/backup/`, `core/utils/stale_temp_files.dart` | `backup_archive_test.dart`, `backup_repository_test.dart` |
| Share a doctor PDF | `features/cycle_tracking/domain/doctor_report.dart`, `features/cycle_tracking/presentation/screens/insights_screen.dart` | `doctor_report_test.dart` |

## Product boundaries

- The user selects a role during onboarding. A supporter can receive an
  approved summary. The tracker can choose a period date or skip that step.
  Skipping leaves the history empty.
- Future dates cannot be logged. Legacy future entries stay out of current insights.
  The pregnancy preference pauses cycle forecasts.
- Partner sharing sends a snapshot. A new transfer requires another connection.
  See [Partner mode](PARTNER_MODE.md).
- The widget snapshot model in `features/widgets/domain/` has no native
  renderer. The MCP schema in `features/mcp_bridge/` has no live agent service.
- The website build starts at `tools/build-public.mjs` in the repository root.
  The generated `public/` and `docs-html/` directories are disposable.
  See [website setup](VERCEL.md).
