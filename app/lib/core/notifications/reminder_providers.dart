import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/notifications/notification_service.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/core/notifications/reminder_prefs.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/partner_mode/presentation/providers/partner_providers.dart';
import 'package:sakhi/features/settings/health_context.dart';

part 'reminder_providers.g.dart';

/// Shared on-device notification service.
@riverpod
NotificationService notificationService(Ref ref) => NotificationService();

/// The reminders that should currently be scheduled, derived from cycle data.
///
/// Recomputes whenever predictions change (new period logged, cycle history
/// updated). Pure data — the sync provider below hands it to the OS.
@riverpod
List<ScheduledReminder> cycleReminders(Ref ref) {
  final role = ref.watch(userRoleStateProvider).value;
  if (role == null || role == UserRole.supporter) return const [];
  final now = ref.watch(nowProvider);
  final nextPeriod = ref.watch(nextPeriodEtaProvider);
  final cycleLength = ref.watch(averageCycleLengthValueProvider);
  final latest = ref.watch(latestDisplayCycleProvider).value;
  final pregnant = ref.watch(healthContextProvider).pregnant;

  DateTime? fertileStart;
  if (latest != null && !pregnant) {
    fertileStart = predictedFertileWindow(
      periodStart: latest.startDate,
      cycleLength: cycleLength,
    ).start;
  }

  // Discreet by default: lock-screen previews never reveal cycle details
  // unless the user opts into it in Settings → Privacy.
  final discreet =
      ref.watch(appLockProvider).value?.discreetNotifications ?? true;

  return computeReminders(
    now: now,
    nextPeriodStart: nextPeriod,
    fertileWindowStart: fertileStart,
    discreet: discreet,
    // Discreet mode still wins; when the user opts into visible copy, use
    // the warmer, relatable voice.
    tone: ReminderTone.playful,
    // Per-kind switches from Settings → Reminders. The settings screen
    // invalidates this provider after a toggle so the schedule updates.
    periodReminders: ReminderPrefs.isOn(ReminderKind.period),
    fertileReminders: ReminderPrefs.isOn(ReminderKind.fertile),
    pmsReminders: ReminderPrefs.isOn(ReminderKind.pms),
    logNudges: ReminderPrefs.isOn(ReminderKind.logNudge),
  );
}

/// Keeps the OS notification schedule in sync with cycle data.
///
/// Runs on app start and re-runs whenever the predictions change, so newly
/// logged periods automatically move the reminders. No-op until the user
/// grants the notification permission.
@riverpod
Future<void> notificationSync(Ref ref) async {
  final service = ref.watch(notificationServiceProvider);
  final reminders = ref.watch(cycleRemindersProvider);
  final partner = ref.watch(partnerExpiryRemindersProvider);
  try {
    await service.init();
    if (ref.mounted) await service.refreshReminders([...reminders, ...partner]);
  } catch (_) {
    debugPrint('[notifications] Could not update the on-device schedule.');
  }
}
