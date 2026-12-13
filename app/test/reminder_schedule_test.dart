import 'package:flutter_test/flutter_test.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';

void main() {
  group('predictedFertileWindow', () {
    test('28-day cycle: ovulation day 15, window day 10-16', () {
      final window = predictedFertileWindow(
        periodStart: DateTime(2026, 1, 1),
        cycleLength: 28,
      );
      expect(window.start, DateTime(2026, 1, 10));
      expect(window.end, DateTime(2026, 1, 16));
    });

    test('30-day cycle shifts the window later', () {
      final window = predictedFertileWindow(
        periodStart: DateTime(2026, 1, 1),
        cycleLength: 30,
      );
      // Ovulation on day 17 (Jan 17); window Jan 12-18.
      expect(window.start, DateTime(2026, 1, 12));
      expect(window.end, DateTime(2026, 1, 18));
    });

    test('result is date-only even with a timed input', () {
      final window = predictedFertileWindow(
        periodStart: DateTime(2026, 1, 1, 15, 30),
        cycleLength: 28,
      );
      expect(window.start, DateTime(2026, 1, 10));
    });

    test('short cycle: window start never precedes the period start', () {
      // 14-day cycle → ovulation offset clamps to 0, so the raw window
      // would begin 5 days before the period it belongs to. Clamped.
      final window = predictedFertileWindow(
        periodStart: DateTime(2026, 1, 1),
        cycleLength: 14,
      );
      expect(window.start, DateTime(2026, 1, 1));
      expect(window.end, DateTime(2026, 1, 2));
    });

    test(
      'degenerate cycle length cannot push the window before the period',
      () {
        final window = predictedFertileWindow(
          periodStart: DateTime(2026, 1, 1),
          cycleLength: 0,
        );
        expect(window.start.isBefore(DateTime(2026, 1, 1)), isFalse);
        expect(window.start, DateTime(2026, 1, 1));
      },
    );
  });

  group('computeReminders', () {
    test('period-due reminder fires 2 days before at 9am', () {
      final now = DateTime(2026, 1, 1, 12);
      final reminders = computeReminders(
        now: now,
        nextPeriodStart: DateTime(2026, 1, 11),
        logNudgeDays: 0,
        discreet: false,
      );
      final period = reminders
          .where((r) => r.id == ReminderIds.periodDue)
          .single;
      expect(period.dateTime, DateTime(2026, 1, 9, 9, 0));
      expect(period.title, contains('Period'));
    });

    test(
      'a 09:00 slot already passed today moves to tomorrow, not dropped',
      () {
        // Computed at noon: the natural "2 days before" slot (today 09:00)
        // is gone. The reminder must still fire tomorrow morning.
        final reminders = computeReminders(
          now: DateTime(2026, 1, 1, 12),
          nextPeriodStart: DateTime(2026, 1, 3),
          fertileWindowStart: DateTime(2026, 1, 2),
          logNudgeDays: 0,
          discreet: false,
        );
        final period = reminders
            .where((r) => r.id == ReminderIds.periodDue)
            .single;
        final fertile = reminders
            .where((r) => r.id == ReminderIds.fertileWindow)
            .single;
        expect(period.dateTime, DateTime(2026, 1, 2, 9, 0));
        expect(period.body, contains('in 1 day'));
        expect(fertile.dateTime, DateTime(2026, 1, 2, 9, 0));
        expect(fertile.body, contains('starts today'));
      },
    );

    test('fertile-window reminder fires the day before at 9am', () {
      final now = DateTime(2026, 1, 1, 12);
      final reminders = computeReminders(
        now: now,
        fertileWindowStart: DateTime(2026, 1, 10),
        logNudgeDays: 0,
      );
      final fertile = reminders
          .where((r) => r.id == ReminderIds.fertileWindow)
          .single;
      expect(fertile.dateTime, DateTime(2026, 1, 9, 9, 0));
    });

    test('past predictions never produce reminders', () {
      final now = DateTime(2026, 1, 20, 12);
      final reminders = computeReminders(
        now: now,
        nextPeriodStart: DateTime(2026, 1, 11), // fire-time would be Jan 9
        fertileWindowStart: DateTime(2026, 1, 10), // fire-time would be Jan 9
        logNudgeDays: 0,
      );
      expect(reminders, isEmpty);
    });

    test('log nudges queue one per evening, skipping past ones', () {
      // 21:30 → today's 20:00 nudge is already past, so only 2 of 3 remain.
      final now = DateTime(2026, 1, 1, 21, 30);
      final reminders = computeReminders(now: now, logNudgeDays: 3);
      final nudges = reminders
          .where((r) => r.id >= ReminderIds.logNudgeBase)
          .toList();
      expect(nudges.map((r) => r.dateTime), [
        DateTime(2026, 1, 2, 20, 0),
        DateTime(2026, 1, 3, 20, 0),
      ]);
      // Ids stay pinned to their day offset (201, 202) so rescheduling
      // replaces the same slots instead of duplicating.
      expect(nudges.map((r) => r.id), [201, 202]);
    });

    test('stable ids across identical inputs', () {
      final now = DateTime(2026, 1, 1, 8);
      final a = computeReminders(
        now: now,
        nextPeriodStart: DateTime(2026, 1, 15),
      );
      final b = computeReminders(
        now: now,
        nextPeriodStart: DateTime(2026, 1, 15),
      );
      expect(a.map((r) => r.id), b.map((r) => r.id));
      expect(a.map((r) => r.dateTime), b.map((r) => r.dateTime));
    });

    test('no cycle data still yields log nudges', () {
      final now = DateTime(2026, 1, 1, 8);
      final reminders = computeReminders(now: now, logNudgeDays: 2);
      expect(reminders.length, 2);
      expect(reminders.every((r) => r.id >= ReminderIds.logNudgeBase), isTrue);
    });
  });

  group('pms reminder', () {
    test('fires three days before the expected period at 9am', () {
      final reminders = computeReminders(
        now: DateTime(2026, 1, 1, 12),
        nextPeriodStart: DateTime(2026, 1, 11),
        logNudgeDays: 0,
        discreet: false,
      );
      final pms = reminders.where((r) => r.id == ReminderIds.pms).single;
      expect(pms.dateTime, DateTime(2026, 1, 8, 9, 0));
      expect(pms.title, 'PMS check-in');
    });

    test('playful copy is a comfort prompt, never a medical claim', () {
      final reminders = computeReminders(
        now: DateTime(2026, 1, 1, 12),
        nextPeriodStart: DateTime(2026, 1, 11),
        logNudgeDays: 0,
        discreet: false,
        tone: ReminderTone.playful,
      );
      final pms = reminders.where((r) => r.id == ReminderIds.pms).single;
      final text = '${pms.title} ${pms.body}'.toLowerCase();
      expect(text, contains('pms'));
      for (final banned in ['diagnos', 'cure', 'treat ', 'guarantee']) {
        expect(text, isNot(contains(banned)));
      }
    });

    test('discreet pms reveals nothing about the cycle', () {
      final reminders = computeReminders(
        now: DateTime(2026, 1, 1, 12),
        nextPeriodStart: DateTime(2026, 1, 11),
        logNudgeDays: 0,
        discreet: true,
      );
      final pms = reminders.where((r) => r.id == ReminderIds.pms).single;
      expect(pms.title, 'Sakhi');
      expect(pms.body, 'A gentle reminder is waiting for you.');
    });

    test('no pms reminder without a next-period estimate', () {
      final reminders = computeReminders(
        now: DateTime(2026, 1, 1, 12),
        logNudgeDays: 0,
      );
      expect(reminders.where((r) => r.id == ReminderIds.pms), isEmpty);
    });
  });

  group('per-kind switches', () {
    test('each kind can be turned off independently', () {
      final all = computeReminders(
        now: DateTime(2026, 1, 1, 12),
        nextPeriodStart: DateTime(2026, 1, 11),
        fertileWindowStart: DateTime(2026, 1, 10),
        logNudgeDays: 2,
      );
      expect(
        all.map((r) => r.id),
        containsAll([
          ReminderIds.periodDue,
          ReminderIds.fertileWindow,
          ReminderIds.pms,
          ReminderIds.logNudgeBase,
          ReminderIds.logNudgeBase + 1,
        ]),
      );

      final onlyFertile = computeReminders(
        now: DateTime(2026, 1, 1, 12),
        nextPeriodStart: DateTime(2026, 1, 11),
        fertileWindowStart: DateTime(2026, 1, 10),
        logNudgeDays: 2,
        periodReminders: false,
        pmsReminders: false,
        logNudges: false,
      );
      expect(onlyFertile.map((r) => r.id), [ReminderIds.fertileWindow]);
    });
  });

  group('discreet mode', () {
    test('revealing copy requires an explicit opt-in', () {
      final now = DateTime(2026, 1, 1, 12);
      final reminders = computeReminders(
        now: now,
        nextPeriodStart: DateTime(2026, 1, 11),
        fertileWindowStart: DateTime(2026, 1, 10),
        logNudgeDays: 0,
        discreet: false,
      );
      final titles = reminders.map((r) => r.title).join(' ');
      expect(titles, contains('Period'));
      expect(titles, contains('Fertile'));
    });

    test('discreet reminders reveal nothing about cycles', () {
      final now = DateTime(2026, 1, 1, 12);
      final reminders = computeReminders(
        now: now,
        nextPeriodStart: DateTime(2026, 1, 11),
        fertileWindowStart: DateTime(2026, 1, 10),
        logNudgeDays: 1,
        discreet: true,
      );
      expect(reminders, isNotEmpty);
      for (final r in reminders) {
        expect(r.title, 'Sakhi');
        expect(r.body, 'A gentle reminder is waiting for you.');
      }
      // Fire times and ids are unchanged — only the copy is neutral.
      expect(
        reminders.map((r) => r.id),
        containsAll([ReminderIds.periodDue, ReminderIds.fertileWindow]),
      );
    });
  });

  group('playful tone', () {
    test('visible reminders can use the warmer voice', () {
      final now = DateTime(2026, 1, 1, 12);
      final reminders = computeReminders(
        now: now,
        nextPeriodStart: DateTime(2026, 1, 11),
        fertileWindowStart: DateTime(2026, 1, 10),
        logNudgeDays: 1,
        discreet: false,
        tone: ReminderTone.playful,
      );
      final bodies = reminders.map((r) => r.body).join(' ');
      expect(bodies, contains('restock'));
      expect(bodies, contains('No pressure either way'));
      expect(
        reminders.map((r) => r.title),
        contains('20 seconds for future you?'),
      );
    });

    test('discreet always wins over tone', () {
      final reminders = computeReminders(
        now: DateTime(2026, 1, 1, 12),
        nextPeriodStart: DateTime(2026, 1, 11),
        logNudgeDays: 2,
        discreet: true,
        tone: ReminderTone.playful,
      );
      expect(reminders, isNotEmpty);
      for (final r in reminders) {
        expect(r.title, 'Sakhi');
        expect(r.body, 'A gentle reminder is waiting for you.');
      }
    });

    test('playful copy stays non-medical', () {
      final reminders = computeReminders(
        now: DateTime(2026, 1, 1, 12),
        nextPeriodStart: DateTime(2026, 1, 11),
        fertileWindowStart: DateTime(2026, 1, 10),
        logNudgeDays: 2,
        discreet: false,
        tone: ReminderTone.playful,
      );
      final text = reminders
          .map((r) => '${r.title} ${r.body}')
          .join(' ')
          .toLowerCase();
      for (final banned in ['diagnos', 'cure', 'treat ', 'guarantee']) {
        expect(text, isNot(contains(banned)));
      }
    });
  });
}
