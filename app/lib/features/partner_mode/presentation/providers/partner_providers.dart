import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/home_providers.dart';
import 'package:sakhi/features/partner_mode/data/repositories/partner_repository.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';

part 'partner_providers.g.dart';

/// Derives the shareable summary input from the owner's cycle data.
///
/// Derived values only — this provider never touches daily_logs or
/// symptoms. Period dates come from the current cycle row's start/end
/// dates (current cycle only, capped at 10 days).
@riverpod
PartnerSummaryInput partnerSummaryInput(Ref ref) {
  final latest = ref.watch(latestDisplayCycleProvider).value;
  final avgLength = ref.watch(averageCycleLengthValueProvider);
  // The owner's own prediction — the partner summary must never contradict
  // what the owner sees on Home.
  final predictedNext = ref.watch(nextPeriodEtaProvider);
  if (latest == null || predictedNext == null) return PartnerSummaryInput();
  final start = dateOnly(latest.startDate);
  final today = dateOnly(ref.watch(nowProvider));
  final end = latest.endDate == null
      ? (today.isBefore(calendarOffset(start, 9))
            ? today
            : calendarOffset(start, 9))
      : dateOnly(latest.endDate!);
  final periodDates = <DateTime>[];
  for (
    var d = start;
    !d.isAfter(end) && !d.isAfter(today);
    d = calendarOffset(d, 1)
  ) {
    periodDates.add(d);
    if (periodDates.length >= 10) break;
  }
  return PartnerSummaryInput.derive(
    latestPeriodStart: start,
    avgCycleLength: avgLength,
    currentPeriodDates: periodDates,
    predictedNext: predictedNext,
    now: today,
  );
}

/// The live shared summary for an active connection: current input +
/// the owner's consented fields. This is exactly what the partner sees
/// (and what the mirror preview renders).
@riverpod
Future<PartnerSummary> livePartnerSummary(Ref ref, int connectionId) async {
  final repo = ref.watch(partnerRepositoryProvider);
  final input = ref.watch(partnerSummaryInputProvider);
  final enabled = await repo.enabledFields(connectionId);
  return buildPartnerSummary(input: input, enabledFields: enabled);
}

/// Runs the expiry sweep whenever the partner area is opened: past-expiry
/// grants are stamped expired (sharing stops) and audited. Returns the
/// ids that just expired.
@riverpod
Future<List<int>> partnerExpirySweep(Ref ref) {
  return ref.watch(partnerRepositoryProvider).sweepExpired();
}

/// Expiry countdown text for the dashboard, e.g. "12 days left".
String expiryCountdown(DateTime? expiresAt, {DateTime? now}) {
  if (expiresAt == null) return 'Until you stop it';
  final days = daysBetween(
    dateOnly(now ?? DateTime.now()),
    dateOnly(expiresAt),
  );
  if (days < 0) return 'Expired';
  if (days == 0) return 'Expires today';
  if (days == 1) return '1 day left';
  return '$days days left';
}

/// One discreet reminder the day before a partner grant expires, so the
/// owner is asked (in-app, not in the notification) whether to renew.
/// Neutral copy — no partner details ever appear in notification text.
@riverpod
List<ScheduledReminder> partnerExpiryReminders(Ref ref) {
  final connection = ref.watch(activeConnectionProvider).value;
  final expiresAt = connection?.expiresAt;
  if (expiresAt == null) return const [];
  final fireAt = DateTime(
    expiresAt.year,
    expiresAt.month,
    expiresAt.day,
  ).subtract(const Duration(days: 1)).add(const Duration(hours: 9));
  if (fireAt.isBefore(DateTime.now())) return const [];
  return [
    ScheduledReminder(
      id: ReminderIds.partnerExpiry,
      title: 'Sakhi',
      body: 'A gentle reminder is waiting for you.',
      dateTime: fireAt,
    ),
  ];
}
