import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/widgets/lock_screen.dart';

/// Wraps the app and shows [LockScreen] over everything when locked.
///
/// Locks on cold start (when the app lock is enabled) and when the app
/// returns from the background after [LockTimeout] has elapsed.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  DateTime? _backgroundedAt;
  bool _coldStartLockApplied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _applyColdStartLock(AppLockSettings settings) {
    if (_coldStartLockApplied) return;
    _coldStartLockApplied = true;
    if (settings.lockEnabled && settings.hasPin) {
      ref.read(lockedProvider.notifier).state = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final wentBackgroundAt = _backgroundedAt;
      _backgroundedAt = null;
      if (wentBackgroundAt == null) return;
      final settings = ref.read(appLockProvider).value;
      if (settings == null || !settings.lockEnabled || !settings.hasPin) {
        return;
      }
      final away = DateTime.now().difference(wentBackgroundAt);
      if (away.inSeconds >= settings.lockTimeout.seconds) {
        ref.read(lockedProvider.notifier).state = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(lockedProvider);
    // Lock on cold start as soon as settings load (ref.listen in build is
    // auto-disposed on rebuild — the documented pattern).
    ref.listen(appLockProvider, (_, next) {
      final settings = next.value;
      if (settings != null) _applyColdStartLock(settings);
    });
    // Explicit LTR for the overlay stack; the gate lives inside
    // MaterialApp.builder, so Directionality is also ambient.
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        widget.child,
        // The overlay gets its own Navigator: with MaterialApp.router, the
        // app's Navigator lives *below* the builder, so without this the
        // forgot-PIN showDialog would find no Navigator ancestor.
        if (locked)
          Positioned.fill(
            child: Navigator(
              onGenerateRoute: (_) =>
                  MaterialPageRoute(builder: (_) => const LockScreen()),
            ),
          ),
      ],
    );
  }
}
