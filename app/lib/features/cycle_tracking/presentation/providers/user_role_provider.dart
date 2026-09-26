import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';

part 'user_role_provider.g.dart';

/// The user's chosen role, persisted on-device in [SharedPreferences].
///
/// This is a plain local preference, not a secret. Defaults to
/// [UserRole.tracker] when never set — the full experience is the safe
/// default for users upgrading from a version before roles existed, or
/// for onboarding skipped before the role question.
///
/// The gender-identity answer is stored alongside (same file, separate
/// key) but exposed only as load/save helpers: it is a demographic
/// field and must never drive routing.
@riverpod
class UserRoleState extends _$UserRoleState {
  static const _rolePrefsKey = 'sakhi_user_role';
  static const _identityPrefsKey = 'sakhi_gender_identity';

  @override
  Future<UserRole> build() async {
    final prefs = await SharedPreferences.getInstance();
    return UserRole.fromStorage(prefs.getString(_rolePrefsKey));
  }

  Future<void> setRole(UserRole role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_rolePrefsKey, role.toStorage());
    state = AsyncData(role);
  }

  Future<GenderIdentity?> loadIdentity() async {
    final prefs = await SharedPreferences.getInstance();
    return GenderIdentity.fromStorage(prefs.getString(_identityPrefsKey));
  }

  Future<void> saveIdentity(GenderIdentity? identity) async {
    final prefs = await SharedPreferences.getInstance();
    if (identity == null) {
      await prefs.remove(_identityPrefsKey);
    } else {
      await prefs.setString(_identityPrefsKey, identity.toStorage());
    }
  }
}
