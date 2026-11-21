import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  /// Serializes every plugin mutation (refresh / cancel). Without this,
  /// a log-save's `cancelTodaysLogNudges` can interleave with the sync
  /// provider's `refreshReminders` (cancelAll + reschedule loop) and the
  /// cancelled nudge gets resurrected — or vice versa.
  Future<void> _mutex = Future.value();

  Future<void> _serialized(Future<void> Function() op) {
    final run = _mutex.then((_) => op());
    // Keep the chain alive even if one operation throws.
    _mutex = run.catchError((_) {});
    return run;
  }

  /// Reminders from the last successful [refreshReminders]; used to cancel
  /// e.g. today's log nudge once the user has logged.
  List<ScheduledReminder> _lastScheduled = const [];

  /// Ids of log nudges cancelled because the user already checked in, with
  /// the day they belong to. A later [refreshReminders] must not resurrect
  /// them: saving a log re-fires the sync provider, which would otherwise
  /// re-schedule today's nudge right after it was cancelled.
  final Set<int> _suppressedNudgeIds = {};
  DateTime? _suppressedNudgeDay;

  static const _channelId = 'sakhi_reminders';
  static const _channelName = 'Cycle reminders';
  static const _suppressedDayKey = 'sakhi_suppressed_nudge_day';
  static const _suppressedIdsKey = 'sakhi_suppressed_nudge_ids';

  /// Prepares the plugin and the Android notification channel. Idempotent.
  Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(
        tz.getLocation((await FlutterTimezone.getLocalTimezone()).identifier),
      );
    } catch (_) {
      // tz.local's default is often UTC, which would silently shift every
      // reminder by hours. Derive a fixed-offset zone from the platform's
      // current zone instead (DST transitions are unavailable, but the
      // wall-clock hour is right — far better than a silent wrong hour).
      final offset = DateTime.now().timeZoneOffset;
      tz.setLocalLocation(
        tz.Location('SakhiLocal', const [], const [], [
          tz.TimeZone(
            offset.inMilliseconds,
            isDst: false,
            abbreviation: 'LOCAL',
          ),
        ]),
      );
    }
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
      macOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    // Restore "already checked in" suppression across restarts so a morning
    // log cannot resurrect its nudge after a relaunch.
    final prefs = await SharedPreferences.getInstance();
    final savedDay = prefs.getString(_suppressedDayKey);
    if (savedDay != null) {
      _suppressedNudgeDay = DateTime.tryParse(savedDay);
      _suppressedNudgeIds.addAll(
        (prefs.getStringList(_suppressedIdsKey) ?? const <String>[])
            .map(int.tryParse)
            .whereType<int>(),
      );
    }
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
  /// the permission page owns asking, this service never nags. Nudges the
  /// user already satisfied today (see [cancelTodaysLogNudges]) are skipped
  /// so a refresh can't resurrect them.
  Future<void> refreshReminders(List<ScheduledReminder> reminders) {
    return _serialized(() async {
      if (!_initialized) return;
      try {
        if (!await Permission.notification.isGranted) return;
      } catch (_) {
        // No platform implementation (e.g. widget tests): stay quiet.
        return;
      }
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      if (_suppressedNudgeDay != null && _suppressedNudgeDay != today) {
        _suppressedNudgeIds.clear();
        _suppressedNudgeDay = null;
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_suppressedDayKey);
        await prefs.remove(_suppressedIdsKey);
      }
      // Cancel only IDs this service previously scheduled. A global
      // cancelAll() destroys notification kinds that are not in this
      // particular list — onboarding, for example, refreshes with cycle
      // reminders only, which would wipe partner-expiry reminders.
      for (final previous in _lastScheduled) {
        await _plugin.cancel(previous.id);
      }
      final effective = reminders
          .where((r) => !_suppressedNudgeIds.contains(r.id))
          .toList();
      for (final reminder in effective) {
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
      _lastScheduled = List.unmodifiable(effective);
    });
  }

  /// Cancels log nudges scheduled for today — the user already checked in.
  Future<void> cancelTodaysLogNudges(DateTime now) {
    return _serialized(() async {
      if (!_initialized) return;
      final today = DateTime(now.year, now.month, now.day);
      for (final reminder in _lastScheduled) {
        final day = DateTime(
          reminder.dateTime.year,
          reminder.dateTime.month,
          reminder.dateTime.day,
        );
        // Only log nudges. Partner-expiry reminders use ID 300, which also
        // satisfies ">= 200" but must never be suppressed by a check-in.
        if (reminder.id >= ReminderIds.logNudgeBase &&
            reminder.id < ReminderIds.partnerExpiry &&
            day == today) {
          await _plugin.cancel(reminder.id);
          _suppressedNudgeIds.add(reminder.id);
        }
      }
      if (_suppressedNudgeIds.isNotEmpty) {
        _suppressedNudgeDay = today;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_suppressedDayKey, today.toIso8601String());
        await prefs.setStringList(
          _suppressedIdsKey,
          _suppressedNudgeIds.map((id) => '$id').toList(),
        );
      }
    });
  }

  Future<void> cancelAll() {
    return _serialized(() async {
      if (!_initialized) return;
      await _plugin.cancelAll();
      _lastScheduled = const [];
      _suppressedNudgeIds.clear();
      _suppressedNudgeDay = null;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_suppressedDayKey);
      await prefs.remove(_suppressedIdsKey);
    });
  }
}
