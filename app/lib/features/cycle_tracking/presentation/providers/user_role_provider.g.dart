// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_role_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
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

@ProviderFor(UserRoleState)
final userRoleStateProvider = UserRoleStateProvider._();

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
final class UserRoleStateProvider
    extends $AsyncNotifierProvider<UserRoleState, UserRole> {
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
  UserRoleStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'userRoleStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$userRoleStateHash();

  @$internal
  @override
  UserRoleState create() => UserRoleState();
}

String _$userRoleStateHash() => r'4a4d4b76ad301c7b1c94525a41a0b9d82913bb23';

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

abstract class _$UserRoleState extends $AsyncNotifier<UserRole> {
  FutureOr<UserRole> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<UserRole>, UserRole>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<UserRole>, UserRole>,
              AsyncValue<UserRole>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
