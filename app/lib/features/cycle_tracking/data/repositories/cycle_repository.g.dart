// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cycle_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Exposes the [CycleRepository]. Every write goes through drift's
/// stream queries, so `watch*` providers below re-emit automatically —
/// no manual invalidation needed.

@ProviderFor(cycleRepository)
final cycleRepositoryProvider = CycleRepositoryProvider._();

/// Exposes the [CycleRepository]. Every write goes through drift's
/// stream queries, so `watch*` providers below re-emit automatically —
/// no manual invalidation needed.

final class CycleRepositoryProvider
    extends
        $FunctionalProvider<CycleRepository, CycleRepository, CycleRepository>
    with $Provider<CycleRepository> {
  /// Exposes the [CycleRepository]. Every write goes through drift's
  /// stream queries, so `watch*` providers below re-emit automatically —
  /// no manual invalidation needed.
  CycleRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cycleRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cycleRepositoryHash();

  @$internal
  @override
  $ProviderElement<CycleRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CycleRepository create(Ref ref) {
    return cycleRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CycleRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CycleRepository>(value),
    );
  }
}

String _$cycleRepositoryHash() => r'5df365e4d73addf899871d1eacb84bf0bbef1e87';
