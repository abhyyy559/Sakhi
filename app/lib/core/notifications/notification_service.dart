import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';

/// On-device notification scheduling for Sakhi's cycle reminders.
///
/// Everything stays on the phone: predictions are computed locally (see
/// `reminder_schedule.dart`) and the OS fires the notifications. No network,
/// no account, no analytics — and no extra permissions beyond the
/// notification permission itself (scheduling is intentionally inexact, so
/// `SCHEDULE_EXACT_ALARM` is never requested).
class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  /// Reminders from the last successful [refreshReminders]; used to cancel
  /// e.g. today's log nudge once the user has logged.
  List<ScheduledReminder> _lastScheduled = const [];

  static const _channelId = 'sakhi_reminders';
  static const _channelName = 'Cycle reminders';

  /// Prepares the plugin and the Android notification channel. Idempotent.
  Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(
        tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier),
      );
    } catch (_) {
      // Fall back to the default local location; scheduling still works.
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
      macOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: 'Gentle on-device reminders for your cycle.',
            importance: Importance.defaultImportance,
          ),
        );
    _initialized = true;
  }

  /// Replaces every scheduled reminder with [reminders].
  ///
  /// Silently does nothing when the notification permission isn't granted —
  /// the permission page owns asking, this service never nags.
  Future<void> refreshReminders(List<ScheduledReminder> reminders) async {
    if (!_initialized) return;
    try {
      if (!await Permission.notification.isGranted) return;
    } catch (_) {
      // No platform implementation (e.g. widget tests): stay quiet.
      return;
    }
    await _plugin.cancelAll();
    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        reminder.id,
        reminder.title,
        reminder.body,
        tz.TZDateTime.from(reminder.dateTime, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
    _lastScheduled = List.unmodifiable(reminders);
  }

  /// Cancels log nudges scheduled for today — the user already checked in.
  Future<void> cancelTodaysLogNudges(DateTime now) async {
    if (!_initialized) return;
    final today = DateTime(now.year, now.month, now.day);
    for (final reminder in _lastScheduled) {
      final day = DateTime(
        reminder.dateTime.year,
        reminder.dateTime.month,
        reminder.dateTime.day,
      );
      if (reminder.id >= ReminderIds.logNudgeBase && day == today) {
        await _plugin.cancel(reminder.id);
      }
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
    _lastScheduled = const [];
  }
}
