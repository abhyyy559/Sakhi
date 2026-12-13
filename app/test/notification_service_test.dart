import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:sakhi/core/notifications/notification_service.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';

/// A fresh NotificationService sees the same pending OS queue after restart.
class _NotificationPlugin implements FlutterLocalNotificationsPlugin {
  final pending = <int, PendingNotificationRequest>{};
  InitializationSettings? settings;
  int initializations = 0;

  @override
  Future<bool?> initialize(
    InitializationSettings initializationSettings, {
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async {
    settings = initializationSettings;
    initializations++;
    return true;
  }

  @override
  Future<List<PendingNotificationRequest>>
  pendingNotificationRequests() async => pending.values.toList();

  @override
  Future<void> cancel(int id, {String? tag}) async {
    pending.remove(id);
  }

  @override
  Future<void> zonedSchedule(
    int id,
    String? title,
    String? body,
    tz.TZDateTime scheduledDate,
    NotificationDetails notificationDetails, {
    required AndroidScheduleMode androidScheduleMode,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    expect(notificationDetails.iOS, isNotNull);
    pending[id] = PendingNotificationRequest(id, title, body, payload);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #resolvePlatformSpecificImplementation) {
      return null;
    }
    return super.noSuchMethod(invocation);
  }
}

class _Service extends NotificationService {
  _Service(super.plugin);
  bool granted = true;
  @override
  Future<PermissionStatus> permissionStatus() async =>
      granted ? PermissionStatus.granted : PermissionStatus.denied;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  ScheduledReminder reminder(int id, DateTime date) => ScheduledReminder(
    id: id,
    title: 'Sakhi',
    body: 'A reminder',
    dateTime: date,
  );

  test(
    'silent initialization and restart reconcile the actual OS queue',
    () async {
      final plugin = _NotificationPlugin();
      final first = _Service(plugin);
      await Future.wait([first.init(), first.init()]);
      expect(plugin.initializations, 1);
      expect(plugin.settings!.iOS!.requestAlertPermission, isFalse);
      final date = DateTime.now().add(const Duration(days: 2));
      await first.refreshReminders([reminder(ReminderIds.periodDue, date)]);
      plugin.pending[900] = const PendingNotificationRequest(
        900,
        null,
        null,
        null,
      );
      final restarted = _Service(plugin);
      await restarted.init();
      await restarted.refreshReminders([
        reminder(ReminderIds.partnerExpiry, date),
      ]);
      expect(
        plugin.pending.keys,
        unorderedEquals([900, ReminderIds.partnerExpiry]),
      );

      restarted.granted = false;
      await restarted.refreshReminders([reminder(ReminderIds.periodDue, date)]);
      expect(plugin.pending.keys, [900]);
    },
  );

  test('a completed check-in survives restarts and preserves other dates and reminders', () async {
    final plugin = _NotificationPlugin();
    final date = DateTime.now().add(const Duration(days: 2));
    final reminders = [
      reminder(ReminderIds.logNudgeBase, date),
      reminder(ReminderIds.logNudgeBase + 1, date.add(const Duration(days: 1))),
      reminder(ReminderIds.partnerExpiry, date),
    ];
    final first = _Service(plugin);
    await first.init();
    await first.refreshReminders(reminders);
    await first.cancelTodaysLogNudges(date);
    final restarted = _Service(plugin);
    await restarted.init();
    await restarted.refreshReminders(reminders);
    expect(
      plugin.pending.keys,
      unorderedEquals([
        ReminderIds.logNudgeBase + 1,
        ReminderIds.partnerExpiry,
      ]),
    );
  });
}
