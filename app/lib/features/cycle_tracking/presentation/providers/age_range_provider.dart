import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';

/// Optional age range, stored on-device only (SharedPreferences).
///
/// Used solely to tune health insights — e.g. the adolescent guard for
/// irregular-cycle flags. Never leaves the phone; there is no account,
/// no cloud, nothing to send it to. Null (or [AgeRange.undisclosed])
/// means "not shared" and engages the adolescent guard.

const _ageRangePrefsKey = 'sakhi_age_range';

Future<AgeRange?> loadAgeRange() async {
  final prefs = await SharedPreferences.getInstance();
  return AgeRange.fromStorage(prefs.getString(_ageRangePrefsKey));
}

Future<void> saveAgeRange(AgeRange? range) async {
  final prefs = await SharedPreferences.getInstance();
  if (range == null) {
    await prefs.remove(_ageRangePrefsKey);
  } else {
    await prefs.setString(_ageRangePrefsKey, range.toStorage());
  }
}

/// Manual [FutureProvider] (not `@riverpod`) — build_runner is not being
/// re-run for this change; see the manual-provider note in
/// cycle_repository.dart.
final ageRangeProvider = FutureProvider<AgeRange?>((ref) async {
  return loadAgeRange();
});
