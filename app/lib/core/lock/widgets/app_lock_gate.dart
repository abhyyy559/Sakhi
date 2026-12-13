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
  /// Monotonic clock for the background timeout — wall-clock time can jump
  /// (NTP corrections, timezone changes), which would lock too early/late.
  final Stopwatch _backgroundStopwatch = Stopwatch();
  bool _coldStartLockApplied = false;

  /// A real `paused` happened since the last resume. `inactive` alone (auth
  /// sheet, notification shade, permission dialog) must not count as leaving
  /// the app — that distinction is what stopped the biometric relock loop.
  bool _sawPaused = false;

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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _sawPaused = true;
      _backgroundStopwatch
        ..reset()
        ..start();
    } else if (state == AppLifecycleState.resumed) {
      _backgroundStopwatch.stop();
      final away = _backgroundStopwatch.elapsed;
      final wasPaused = _sawPaused;
      _sawPaused = false;
      _backgroundStopwatch.reset();

      final lockAsync = ref.read(appLockProvider);
      if (lockAsync.hasError) {
        // Fail closed on resume too: a broken secure store must not leave
        // the app exposed when returning from the background.
        if (wasPaused && (ref.read(lockConfiguredProvider) ?? true)) {
          ref.read(lockedProvider.notifier).state = true;
        }
        return;
      }
      final settings = lockAsync.value;
      if (settings == null || !settings.lockEnabled || !settings.hasPin) {
        return;
      }
      // Already locked: nothing to do, and never re-lock the lock screen.
      if (ref.read(lockedProvider) == true) return;

      final notifier = ref.read(appLockProvider.notifier);
      final shouldLock = shouldRelockAfterResume(
        wasPaused: wasPaused,
        away: away,
        timeout: settings.lockTimeout,
        authPromptInProgress: notifier.biometricInProgress,
        authPromptFinishedAt: notifier.lastAuthPromptFinishedAt,
        lastUnlockAt: notifier.lastUnlockAt,
        now: DateTime.now(),
      );
      if (shouldLock) {
        ref.read(lockedProvider.notifier).state = true;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockAsync = ref.watch(appLockProvider);
    final locked = ref.watch(lockedProvider);
    // Cold start: resolve the tri-state lock exactly once, as soon as the
    // settings arrive. While it is null the veil below covers everything —
    // the lock state is never guessed. Deferred past build because the
    // widget may have built after settings already resolved (in which case
    // the old listen-based approach never fired).
    final settings = lockAsync.value;
    final lockConfigured = ref.watch(lockConfiguredProvider);
    if (!_coldStartLockApplied && (settings != null || lockAsync.hasError)) {
      _coldStartLockApplied = true;
      // Fail CLOSED on secure-storage errors. If a lock was configured (or
      // we cannot tell), keep the content behind the lock screen; the
      // device-credential "Forgot PIN?" path can always remove it. Showing
      // the app unlocked here would expose decrypted health data.
      final shouldLock = lockAsync.hasError
          ? (lockConfigured ?? true)
          : (settings!.lockEnabled && settings.hasPin);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(lockedProvider.notifier).state = shouldLock;
      });
    }
    // Explicit LTR for the overlay stack; the gate lives inside
    // MaterialApp.builder, so Directionality is also ambient.
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        // Keep navigation state, while excluding private descendants from
        // paint, accessibility, focus traversal and hit testing.
        Visibility(
          visible: locked == false,
          maintainState: true,
          child: widget.child,
        ),
        // Opaque veil while the lock state is unknown: no content flash,
        // no hint whether a lock is even configured.
        if (locked == null) const Positioned.fill(child: _LockVeil()),
        // The overlay gets its own Navigator: with MaterialApp.router, the
        // app's Navigator lives *below* the builder, so without this the
        // forgot-PIN showDialog would find no Navigator ancestor.
        if (locked == true)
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

/// Opaque neutral surface shown while the lock state is still loading.
/// Deliberately blank — reveals nothing about the user's data or whether
/// a lock is configured.
class _LockVeil extends StatelessWidget {
  const _LockVeil();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
