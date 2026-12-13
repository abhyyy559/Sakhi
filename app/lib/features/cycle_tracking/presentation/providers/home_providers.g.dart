// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Day number within the current cycle (1-based), or null when no cycle
/// is logged yet or the stream is still loading.

@ProviderFor(currentCycleDay)
final currentCycleDayProvider = CurrentCycleDayProvider._();

/// Day number within the current cycle (1-based), or null when no cycle
/// is logged yet or the stream is still loading.

final class CurrentCycleDayProvider
    extends $FunctionalProvider<int?, int?, int?>
    with $Provider<int?> {
  /// Day number within the current cycle (1-based), or null when no cycle
  /// is logged yet or the stream is still loading.
  CurrentCycleDayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentCycleDayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentCycleDayHash();

  @$internal
  @override
  $ProviderElement<int?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int? create(Ref ref) {
    return currentCycleDay(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int?>(value),
    );
  }
}

String _$currentCycleDayHash() => r'53210563946b7942900422d74c9c1f7ddc791231';

/// The current cycle phase, derived from the latest cycle start.
/// Null when no cycle is logged yet.

@ProviderFor(currentPhase)
final currentPhaseProvider = CurrentPhaseProvider._();

/// The current cycle phase, derived from the latest cycle start.
/// Null when no cycle is logged yet.

final class CurrentPhaseProvider
    extends $FunctionalProvider<CyclePhase?, CyclePhase?, CyclePhase?>
    with $Provider<CyclePhase?> {
  /// The current cycle phase, derived from the latest cycle start.
  /// Null when no cycle is logged yet.
  CurrentPhaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentPhaseProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentPhaseHash();

  @$internal
  @override
  $ProviderElement<CyclePhase?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CyclePhase? create(Ref ref) {
    return currentPhase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CyclePhase? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CyclePhase?>(value),
    );
  }
}

String _$currentPhaseHash() => r'bcc6197ea7b2afc6a4f53eb66ad19b124fff25a3';

/// Predicted next period start (date-only), or null when no cycle logged.

@ProviderFor(nextPeriodEta)
final nextPeriodEtaProvider = NextPeriodEtaProvider._();

/// Predicted next period start (date-only), or null when no cycle logged.

final class NextPeriodEtaProvider
    extends $FunctionalProvider<DateTime?, DateTime?, DateTime?>
    with $Provider<DateTime?> {
  /// Predicted next period start (date-only), or null when no cycle logged.
  NextPeriodEtaProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nextPeriodEtaProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nextPeriodEtaHash();

  @$internal
  @override
  $ProviderElement<DateTime?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime? create(Ref ref) {
    return nextPeriodEta(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime?>(value),
    );
  }
}

String _$nextPeriodEtaHash() => r'86aae3564729813af7aef27c912ec39916192379';

@ProviderFor(averageCycleLengthValue)
final averageCycleLengthValueProvider = AverageCycleLengthValueProvider._();

final class AverageCycleLengthValueProvider
    extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  AverageCycleLengthValueProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'averageCycleLengthValueProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$averageCycleLengthValueHash();

  @$internal
  @override
  $ProviderElement<int> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  int create(Ref ref) {
    return averageCycleLengthValue(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$averageCycleLengthValueHash() =>
    r'6ce293fb2c916df41f5d1c1fc3aa849a6fd1370e';
