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
/// The role is a ONE-TIME onboarding choice. Once [lockRole] has been called
/// (at the end of onboarding), [setRole] is a no-op — switching roles later
/// was an over-complicated feature and is intentionally removed.
@riverpod
class UserRoleState extends _$UserRoleState {
  static const _rolePrefsKey = 'sakhi_user_role';
  static const _identityPrefsKey = 'sakhi_gender_identity';
  static const _roleLockedKey = 'sakhi_role_locked';

  bool _locked = false;

  @override
  Future<UserRole> build() async {
    final prefs = await SharedPreferences.getInstance();
    _locked = prefs.getBool(_roleLockedKey) ?? false;
    return UserRole.fromStorage(prefs.getString(_rolePrefsKey));
  }

  /// Lock the role after onboarding completes. Irreversible on-device.
  Future<void> lockRole() async {
    _locked = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_roleLockedKey, true);
  }

  /// One-time onboarding choice. After [lockRole] this is a no-op.
  Future<void> setRole(UserRole role) async {
    if (_locked) return;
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
