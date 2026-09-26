/// Pure, testable reminder-scheduling logic for Sakhi's on-device
/// notifications.
///
/// No plugins in this file: given cycle predictions and the current time, it
/// computes exactly which reminders should be scheduled and when. The
/// notification service takes this list and hands it to the OS. Everything
/// stays on the phone — predictions are computed locally, notifications never
/// carry health data anywhere.

/// A single reminder to schedule on-device.
class ScheduledReminder {
  const ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.dateTime,
  });

  /// Stable notification id, so rescheduling replaces rather than duplicates.
  final int id;
  final String title;
  final String body;

  /// Local time at which the reminder should fire.
  final DateTime dateTime;
}

/// Stable notification ids for each reminder kind.
abstract final class ReminderIds {
  static const int periodDue = 100;
  static const int fertileWindow = 101;

  /// Log nudges occupy [logNudgeBase] .. [logNudgeBase] + 6 (one per day).
  static const int logNudgeBase = 200;
}

/// Predicted fertile window (date-only) from a period start and cycle length.
///
/// Ovulation is estimated at `cycleLength - 14` days after the period starts;
/// the fertile window spans the 5 days before ovulation through the day after.
({DateTime start, DateTime end}) predictedFertileWindow({
  required DateTime periodStart,
  required int cycleLength,
}) {
  final start = DateTime(periodStart.year, periodStart.month, periodStart.day);
  final ovulation = start.add(Duration(days: cycleLength - 14));
  return (
    start: ovulation.subtract(const Duration(days: 5)),
    end: ovulation.add(const Duration(days: 1)),
  );
}

/// Computes the reminders that should be scheduled right now.
///
/// Only future fire-times are included — a stale prediction never buzzes late.
/// [logNudgeDays] controls how many evenings of gentle "how are you feeling"
/// nudges are queued (default 7); each nudge is cancelled once the user logs.
List<ScheduledReminder> computeReminders({
  required DateTime now,
  DateTime? nextPeriodStart,
  DateTime? fertileWindowStart,
  int logNudgeDays = 7,
}) {
  final reminders = <ScheduledReminder>[];

  DateTime at(int hour, int minute, DateTime day) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  if (nextPeriodStart != null) {
    final fireAt = at(9, 0, nextPeriodStart.subtract(const Duration(days: 2)));
    if (fireAt.isAfter(now)) {
      reminders.add(
        ScheduledReminder(
          id: ReminderIds.periodDue,
          title: 'Period due soon',
          body: 'Your period is expected in 2 days. Stock up and be gentle with yourself.',
          dateTime: fireAt,
        ),
      );
    }
  }

  if (fertileWindowStart != null) {
    final fireAt = at(
      9,
      0,
      fertileWindowStart.subtract(const Duration(days: 1)),
    );
    if (fireAt.isAfter(now)) {
      reminders.add(
        ScheduledReminder(
          id: ReminderIds.fertileWindow,
          title: 'Fertile window ahead',
          body: 'Your fertile window starts tomorrow.',
          dateTime: fireAt,
        ),
      );
    }
  }

  final today = DateTime(now.year, now.month, now.day);
  for (var i = 0; i < logNudgeDays; i++) {
    final fireAt = at(20, 0, today.add(Duration(days: i)));
    if (fireAt.isAfter(now)) {
      reminders.add(
        ScheduledReminder(
          id: ReminderIds.logNudgeBase + i,
          title: 'How are you feeling today?',
          body: 'A quick check-in keeps your predictions accurate.',
          dateTime: fireAt,
        ),
      );
    }
  }

  return reminders;
}
