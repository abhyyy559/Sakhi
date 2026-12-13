import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/cycle_tracking/presentation/widgets/custom_symptoms.dart';
import '../../features/settings/health_context.dart';
import '../../motion/motion.dart';
import '../notifications/reminder_prefs.dart';
import '../notifications/reminder_providers.dart';
import '../theme/app_theme_controller.dart';
import 'database_provider.dart';
import 'encrypted_database.dart';

/// Owns the whole Riverpod session so confirmed erasure can stop writers,
/// drop cached personal data and start onboarding with new providers.
class LocalDataReset extends StatefulWidget {
  const LocalDataReset({super.key, required this.child});
  final Widget child;

  /// Call after the owner has explicitly confirmed erasure.
  static Future<void> erase(BuildContext context) {
    final host = context.findAncestorStateOfType<_LocalDataResetState>()!;
    return host.erase(ProviderScope.containerOf(context, listen: false));
  }

  @override
  State<LocalDataReset> createState() => _LocalDataResetState();
}

class _LocalDataResetState extends State<LocalDataReset> {
  Future<void> Function()? _pending;
  bool _failed = false;
  bool _running = false;

  Future<void> erase(ProviderContainer session) async {
    if (_pending != null) return;
    final db = session.read(appDatabaseProvider);
    final notifications = session.read(notificationServiceProvider);
    // Capture operations issued by the old session before unmounting it.
    final healthWrites = session.exists(healthContextProvider)
        ? session.read(healthContextProvider.notifier).pendingWrites
        : Future<void>.value();
    final symptomWrites = CustomSymptoms.pendingWrites;
    _pending = () async {
      await markLocalErasurePending();
      await Future.wait([healthWrites, symptomWrites]);
      try {
        await db.close();
      } catch (_) {
        // A failed open has no usable connection to close.
      }
      await performStartFresh(cancelReminders: notifications.cancelAll);
      CustomSymptoms.notifier.value = const [];
      await Future.wait([
        SakhiFeedback.init(),
        ReminderPrefs.init(),
        appThemeController.load(),
      ]);
    };
    await _run();
  }

  Future<void> _run() async {
    if (_running) return;
    _running = true;
    setState(() => _failed = false);
    // Removing ProviderScope disposes active readers, transports and sync
    // listeners before deleting their files or cancelling OS reminders.
    await WidgetsBinding.instance.endOfFrame;
    try {
      await _pending!();
      if (mounted) setState(() => _pending = null);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_pending == null) return ProviderScope(child: widget.child);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!_failed) const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    _failed
                        ? 'Erasure did not finish. Try again to finish clearing this device.'
                        : 'Erasing local data…',
                    textAlign: TextAlign.center,
                  ),
                  if (_failed)
                    FilledButton(
                      onPressed: _run,
                      child: const Text('Retry erasure'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
