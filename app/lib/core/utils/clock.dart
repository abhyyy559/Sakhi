import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Injectable wall clock for deterministic, time-dependent rendering.
///
/// Production reads the real system time. Golden tests override this
/// provider with a fixed instant so greetings, date labels and "today"
/// highlights render identically on every run. Keeping the clock behind a
/// provider is the only place that needs to change for tests: consumers
/// keep their existing behaviour with no extra plumbing.
final nowProvider = Provider<DateTime>((ref) => DateTime.now());
