/// Pure, testable reminder-scheduling logic for Sakhi's on-device
/// notifications.
///
/// No plugins in this file: given cycle predictions and the current time, it
/// computes exactly which reminders should be scheduled and when. The
/// notification service takes this list and hands it to the OS. Everything
/// stays on the phone — predictions are computed locally, notifications never
/// carry health data anywhere.
library;

import 'package:sakhi/core/utils/date_utils.dart';

DateTime _shiftDay(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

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

/// The kinds of reminder the user can independently turn on or off.
enum ReminderKind { period, fertile, pms, logNudge }

/// Stable notification ids for each reminder kind.
abstract final class ReminderIds {
  static const int periodDue = 100;
  static const int fertileWindow = 101;
  static const int pms = 102;

  /// Log nudges occupy [logNudgeBase] .. [logNudgeBase] + 6 (one per day).
  static const int logNudgeBase = 200;

  /// Partner-mode consent expiry reminder (one per active grant).
  static const int partnerExpiry = 300;

  static bool isLogNudge(int id) => id >= logNudgeBase && id < partnerExpiry;

  static bool owns(int id) =>
      id == periodDue ||
      id == fertileWindow ||
      id == pms ||
      isLogNudge(id) ||
      id == partnerExpiry;
}

/// Predicted fertile window (date-only) from a period start and cycle length.
///
/// Ovulation is estimated at `cycleLength - 14` days after the period starts;
/// the fertile window spans the 5 days before ovulation through the day after.
/// The ovulation offset is clamped to >= 0 so degenerate inputs (e.g. a zero
/// cycle length from corrupt data) can't push ovulation before the period,
/// and the window start is clamped to the period start itself: for very
/// short cycles the raw fertile window would otherwise begin days before
/// the period it belongs to, which is confusing and not actionable.
({DateTime start, DateTime end}) predictedFertileWindow({
  required DateTime periodStart,
  required int cycleLength,
}) {
  final start = DateTime(periodStart.year, periodStart.month, periodStart.day);
  final ovulationOffset = (cycleLength - 14).clamp(0, 1 << 30);
  final ovulation = _shiftDay(start, ovulationOffset);
  final windowStart = _shiftDay(ovulation, -5);
  return (
    start: windowStart.isBefore(start) ? start : windowStart,
    end: _shiftDay(ovulation, 1),
  );
}

/// Copy personality for visible (non-discreet) reminders.
///
/// [gentle] is the calm default. [playful] is the Zomato-style, relatable
/// voice the product wants — warm and specific, never body-shaming, never a
/// medical claim, and never guilt about a missed log.
enum ReminderTone { gentle, playful }

/// Computes the reminders that should be scheduled right now.
///
/// Only future fire-times are included — a stale prediction never buzzes late.
/// [logNudgeDays] controls how many evenings of gentle "how are you feeling"
/// nudges are queued (default 7); each nudge is cancelled once the user logs.
///
/// When [discreet] is true, titles and bodies reveal nothing about cycles on
/// the lock screen — every reminder uses the same neutral copy. This is the
/// default: cycle details should never leak into a notification preview
/// unless the user explicitly opts into it.
///
/// [tone] only applies when [discreet] is false.
List<ScheduledReminder> computeReminders({
  required DateTime now,
  DateTime? nextPeriodStart,
  DateTime? fertileWindowStart,
  int logNudgeDays = 7,
  bool discreet = true,
  ReminderTone tone = ReminderTone.gentle,
  bool periodReminders = true,
  bool fertileReminders = true,
  bool pmsReminders = true,
  bool logNudges = true,
}) {
  final reminders = <ScheduledReminder>[];

  DateTime at(int hour, int minute, DateTime day) =>
      DateTime(day.year, day.month, day.day, hour, minute);

  /// Time to send a morning reminder tied to [day].
  ///
  /// If the natural 09:00 slot has already passed *today*, move it to
  /// tomorrow morning instead of dropping it — e.g. a period due in two
  /// days computed at noon must still produce an actionable reminder.
  /// Predictions older than that stay dropped (no stale "buzz late").
  DateTime? actionableMorning(DateTime day) {
    final fireAt = at(9, 0, day);
    if (fireAt.isAfter(now)) return fireAt;
    final fireDate = DateTime(day.year, day.month, day.day);
    final today = DateTime(now.year, now.month, now.day);
    if (fireDate == today) {
      return at(9, 0, _shiftDay(today, 1));
    }
    return null;
  }

  // Neutral copy used for every reminder in discreet mode.
  const discreetTitle = 'Sakhi';
  const discreetBody = 'A gentle reminder is waiting for you.';

  if (periodReminders && nextPeriodStart != null) {
    final fireAt = actionableMorning(_shiftDay(nextPeriodStart, -2));
    if (fireAt != null) {
      final days = daysBetween(fireAt, nextPeriodStart);
      reminders.add(
        ScheduledReminder(
          id: ReminderIds.periodDue,
          title: discreet ? discreetTitle : 'Period due soon',
          body: discreet
              ? discreetBody
              : tone == ReminderTone.playful
              ? 'Your period is expected in $days '
                    'day${days == 1 ? '' : 's'}. Time to restock, plan a slow '
                    'evening, and be nice to yourself. 🩸'
              : 'Your period is expected in $days '
                    'day${days == 1 ? '' : 's'}. '
                    'Stock up and be gentle with yourself.',
          dateTime: fireAt,
        ),
      );
    }
  }

  if (fertileReminders && fertileWindowStart != null) {
    final fireAt = actionableMorning(_shiftDay(fertileWindowStart, -1));
    if (fireAt != null) {
      final days = daysBetween(fireAt, fertileWindowStart);
      reminders.add(
        ScheduledReminder(
          id: ReminderIds.fertileWindow,
          title: discreet ? discreetTitle : 'Fertile window ahead',
          body: discreet
              ? discreetBody
              : tone == ReminderTone.playful
              ? days <= 0
                    ? 'Your estimated fertile window starts today. No pressure '
                          'either way — just a heads-up. 🌱'
                    : 'Your estimated fertile window starts tomorrow. No '
                          'pressure either way — just a heads-up. 🌱'
              : days <= 0
              ? 'Your fertile window starts today.'
              : 'Your fertile window starts tomorrow.',
          dateTime: fireAt,
        ),
      );
    }
  }

  // PMS check-in: three days before the expected period, when premenstrual
  // symptoms commonly show up. It is a comfort prompt, not a prediction of
  // your symptoms and not a medical assessment.
  if (pmsReminders && nextPeriodStart != null) {
    final fireAt = actionableMorning(_shiftDay(nextPeriodStart, -3));
    if (fireAt != null) {
      final days = daysBetween(fireAt, nextPeriodStart);
      reminders.add(
        ScheduledReminder(
          id: ReminderIds.pms,
          title: discreet ? discreetTitle : 'PMS check-in',
          body: discreet
              ? discreetBody
              : tone == ReminderTone.playful
              ? 'PMS may be around the corner. Cravings, naps and a hot '
                    'water bag are all valid. Your period is expected in '
                    '$days day${days == 1 ? '' : 's'}. \u{1F49B}'
              : 'PMS symptoms can show up in the few days before your '
                    'period. Be extra kind to yourself.',
          dateTime: fireAt,
        ),
      );
    }
  }

  final today = DateTime(now.year, now.month, now.day);
  for (var i = 0; i < (logNudges ? logNudgeDays : 0); i++) {
    final fireAt = at(20, 0, _shiftDay(today, i));
    if (fireAt.isAfter(now)) {
      reminders.add(
        ScheduledReminder(
          id: ReminderIds.logNudgeBase + i,
          title: discreet
              ? discreetTitle
              : tone == ReminderTone.playful
              ? '20 seconds for future you?'
              : 'How are you feeling today?',
          body: discreet
              ? discreetBody
              : tone == ReminderTone.playful
              ? 'Your cycle wants a tiny check-in. No essay needed — tap, '
                    'log, done. Future you will thank you. ✨'
              : 'A quick check-in keeps your predictions accurate.',
          dateTime: fireAt,
        ),
      );
    }
  }

  return reminders;
}
