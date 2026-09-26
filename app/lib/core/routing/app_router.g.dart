// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the user has completed onboarding, persisted across launches.
///
/// Stored in [SharedPreferences] — this is a plain local flag, not a secret.
/// Persisting it matters: without it, every cold start would re-run
/// onboarding and re-saving the first cycle would insert duplicate rows.

@ProviderFor(OnboardingState)
final onboardingStateProvider = OnboardingStateProvider._();

/// Whether the user has completed onboarding, persisted across launches.
///
/// Stored in [SharedPreferences] — this is a plain local flag, not a secret.
/// Persisting it matters: without it, every cold start would re-run
/// onboarding and re-saving the first cycle would insert duplicate rows.
final class OnboardingStateProvider
    extends $AsyncNotifierProvider<OnboardingState, bool> {
  /// Whether the user has completed onboarding, persisted across launches.
  ///
  /// Stored in [SharedPreferences] — this is a plain local flag, not a secret.
  /// Persisting it matters: without it, every cold start would re-run
  /// onboarding and re-saving the first cycle would insert duplicate rows.
  OnboardingStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'onboardingStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$onboardingStateHash();

  @$internal
  @override
  OnboardingState create() => OnboardingState();
}

String _$onboardingStateHash() => r'ff0c09af4eba232fefa2a71541ae58ecbe85e1c1';

/// Whether the user has completed onboarding, persisted across launches.
///
/// Stored in [SharedPreferences] — this is a plain local flag, not a secret.
/// Persisting it matters: without it, every cold start would re-run
/// onboarding and re-saving the first cycle would insert duplicate rows.

abstract class _$OnboardingState extends $AsyncNotifier<bool> {
  FutureOr<bool> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<bool>, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<bool>, bool>,
              AsyncValue<bool>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// App-wide router. Generated provider: `appRouterProvider`.

@ProviderFor(appRouter)
final appRouterProvider = AppRouterProvider._();

/// App-wide router. Generated provider: `appRouterProvider`.

final class AppRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// App-wide router. Generated provider: `appRouterProvider`.
  AppRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appRouterProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appRouterHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return appRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$appRouterHash() => r'ae391c877cdbce1385e92bba997f17094b57ddb0';
