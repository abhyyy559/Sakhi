// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_connect_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Shared repository instance.

@ProviderFor(healthConnectRepository)
final healthConnectRepositoryProvider = HealthConnectRepositoryProvider._();

/// Shared repository instance.

final class HealthConnectRepositoryProvider
    extends
        $FunctionalProvider<
          HealthConnectRepository,
          HealthConnectRepository,
          HealthConnectRepository
        >
    with $Provider<HealthConnectRepository> {
  /// Shared repository instance.
  HealthConnectRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'healthConnectRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$healthConnectRepositoryHash();

  @$internal
  @override
  $ProviderElement<HealthConnectRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HealthConnectRepository create(Ref ref) {
    return healthConnectRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HealthConnectRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HealthConnectRepository>(value),
    );
  }
}

String _$healthConnectRepositoryHash() =>
    r'7d8108f72fd75b8f73f85e712916a8914aef0cf6';
