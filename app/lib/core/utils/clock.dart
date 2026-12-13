import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injectable wall clock for deterministic, time-dependent rendering.
///
/// Production reads the real system time. Golden tests override this
/// provider with a fixed instant so greetings, date labels and "today"
/// highlights render identically on every run. Keeping the clock behind a
/// provider is the only place that needs to change for tests: consumers
/// keep their existing behaviour with no extra plumbing.
final nowProvider = Provider<DateTime>((ref) => DateTime.now());

/// The app root keeps this provider alive. Refresh on local midnight and on
/// resume (including timezone changes while the app was in the background).
final calendarClockRefreshProvider = Provider<void>((ref) {
  void refresh() {
    ref.invalidate(nowProvider);
    ref.invalidateSelf();
  }

  final now = ref.read(nowProvider);
  final midnight = DateTime(now.year, now.month, now.day + 1);
  var timer = Timer(midnight.difference(now), refresh);
  final listener = AppLifecycleListener(onResume: refresh);
  // A detached root can outlive the widget tree in a retained container.
  // Suspend the alarm immediately and recompute the day upon reattachment.
  ref.onCancel(() => timer.cancel());
  ref.onResume(() {
    // Riverpod invokes onResume when the first listener attaches, too.
    // Invalidate from the next event, outside its lifecycle callback.
    if (!timer.isActive) timer = Timer(Duration.zero, refresh);
  });
  ref.onDispose(() => timer.cancel());
  ref.onDispose(listener.dispose);
});

/// Injectable clock FUNCTION for deadline logic that must advance (the
/// brute-force lockout countdown). [nowProvider] is a fixed instant for
/// rendering; this provider returns the current time on every read.
///
/// Tests override it with a controllable clock so lockout expiry is fully
/// deterministic — no 1.5 s wall-clock race against a cold start.
final lockClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
