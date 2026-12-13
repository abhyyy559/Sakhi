import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/reminder_schedule.dart';

/// Reconciles the local OS schedule with the user's current reminders.
class NotificationService {
  NotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  Future<void> _mutex = Future.value();
  DateTime? _suppressedDay;

  static const _channelId = 'sakhi_reminders';
  static const _channelName = 'Sakhi reminders';
  static const _suppressedDayKey = 'sakhi_suppressed_nudge_day';
  static const _legacyIdsKey = 'sakhi_suppressed_nudge_ids';

  Future<void> _serialized(Future<void> Function() op) {
    final run = _mutex.then((_) => op());
    _mutex = run.catchError((_) {});
    return run;
  }

  /// Never requests permission. Onboarding owns the opt-in prompt.
  Future<void> init() => _serialized(() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    const darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: darwin,
        macOS: darwin,
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    _suppressedDay = DateTime.tryParse(
      prefs.getString(_suppressedDayKey) ?? '',
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            _channelId,
            _channelName,
            description: 'Reminders you enabled on this device.',
            importance: Importance.defaultImportance,
          ),
        );
    _initialized = true;
  });

  Future<PermissionStatus> permissionStatus() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return Permission.notification.status;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final status = await ios?.checkPermissions();
    return status != null && (status.isEnabled || status.isProvisionalEnabled)
        ? PermissionStatus.granted
        : PermissionStatus.denied;
  }

  Future<PermissionStatus> requestPermission() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return Permission.notification.request();
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final granted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    return granted == true
        ? PermissionStatus.granted
        : PermissionStatus.permanentlyDenied;
  }

  /// Removes obsolete pending IDs across app restarts. Reusing an ID when
  /// scheduling replaces that reminder without affecting unrelated features.
  Future<void> refreshReminders(List<ScheduledReminder> reminders) =>
      _serialized(() async {
        if (!_initialized) return;
        final now = DateTime.now();
        final canNotify = (await permissionStatus()).isGranted;
        final desired = <int, ScheduledReminder>{
          if (canNotify)
            for (final reminder in reminders)
              if (reminder.dateTime.isAfter(now) &&
                  !(ReminderIds.isLogNudge(reminder.id) &&
                      _suppressedDay != null &&
                      isSameDay(reminder.dateTime, _suppressedDay!)))
                reminder.id: reminder,
        };
        for (final pending in await _plugin.pendingNotificationRequests()) {
          final replacement = desired[pending.id];
          if (ReminderIds.owns(pending.id) &&
              (replacement == null ||
                  pending.title != replacement.title ||
                  pending.body != replacement.body)) {
            await _plugin.cancel(pending.id);
          }
        }
        if (desired.isEmpty) return;
        // The OS must recognize the timezone name. On lookup failure convert
        // each already-local DateTime's instant to UTC for the one-shot alarm.
        var zone = tz.UTC;
        try {
          zone = tz.getLocation(
            (await FlutterTimezone.getLocalTimezone()).identifier,
          );
        } catch (_) {
          // UTC preserves the intended instant, including the device's offset.
        }
        for (final reminder in desired.values) {
          await _plugin.zonedSchedule(
            reminder.id,
            reminder.title,
            reminder.body,
            tz.TZDateTime.from(reminder.dateTime, zone),
            const NotificationDetails(
              android: AndroidNotificationDetails(_channelId, _channelName),
              iOS: DarwinNotificationDetails(),
            ),
            payload: ReminderIds.isLogNudge(reminder.id)
                ? dateOnly(reminder.dateTime).toIso8601String()
                : null,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          );
        }
      });

  /// Suppression applies even if the user logs before reminders are enabled.
  Future<void> cancelTodaysLogNudges(DateTime now) => _serialized(() async {
    final today = dateOnly(now);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_suppressedDayKey, today.toIso8601String());
    _suppressedDay = today;
    if (!_initialized) return;
    for (final pending in await _plugin.pendingNotificationRequests()) {
      if (ReminderIds.isLogNudge(pending.id) &&
          (pending.payload == today.toIso8601String() ||
              (pending.payload == null &&
                  pending.id == ReminderIds.logNudgeBase))) {
        await _plugin.cancel(pending.id);
      }
    }
  });

  Future<void> cancelAll() => _serialized(() async {
    await _plugin.cancelAll();
    _suppressedDay = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_suppressedDayKey);
    await prefs.remove(_legacyIdsKey);
  });
}
