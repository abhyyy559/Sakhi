import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injectable wall clock for deterministic, time-dependent rendering.
///
/// Production reads the real system time. Golden tests override this
/// provider with a fixed instant so greetings, date labels and "today"
/// highlights render identically on every run. Keeping the clock behind a
/// provider is the only place that needs to change for tests: consumers
/// keep their existing behaviour with no extra plumbing.
final nowProvider = Provider<DateTime>((ref) => DateTime.now());

/// Injectable clock FUNCTION for deadline logic that must advance (the
/// brute-force lockout countdown). [nowProvider] is a fixed instant for
/// rendering; this provider returns the current time on every read.
///
/// Tests override it with a controllable clock so lockout expiry is fully
/// deterministic — no 1.5 s wall-clock race against a cold start.
final lockClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
