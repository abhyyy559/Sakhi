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
/// The role can be switched anytime in Settings — tracker, supporter, or
/// explorer. Switching roles changes which screens are shown; nothing is
/// deleted and nothing leaves the device.
@riverpod
class UserRoleState extends _$UserRoleState {
  static const _rolePrefsKey = 'sakhi_user_role';
  static const _identityPrefsKey = 'sakhi_gender_identity';

  @override
  Future<UserRole> build() async {
    final prefs = await SharedPreferences.getInstance();
    return UserRole.fromStorage(prefs.getString(_rolePrefsKey));
  }

  /// Switch role — tracker, supporter, or explorer. Always writable.
  Future<void> setRole(UserRole role) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_rolePrefsKey, role.toStorage())) {
      throw StateError('The selected role could not be saved.');
    }
    state = AsyncData(role);
  }

  Future<GenderIdentity?> loadIdentity() async {
    final prefs = await SharedPreferences.getInstance();
    return GenderIdentity.fromStorage(prefs.getString(_identityPrefsKey));
  }

  Future<void> saveIdentity(GenderIdentity? identity) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = identity == null
        ? await prefs.remove(_identityPrefsKey)
        : await prefs.setString(_identityPrefsKey, identity.toStorage());
    if (!saved) throw StateError('The profile choice could not be saved.');
  }
}
