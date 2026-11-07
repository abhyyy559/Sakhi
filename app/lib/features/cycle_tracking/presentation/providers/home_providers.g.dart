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

String _$currentCycleDayHash() => r'8d000704dcc49677cb6f1d8d91a145334ba0e8b1';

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

String _$currentPhaseHash() => r'41522e5661a22c9e842f8ec5a3b641295d3223b5';

/// Predicted next period start (date-only), or null when no cycle logged.
///
/// Baseline-aware: with too few logged intervals the ETA falls back to the
/// user's own onboarding answer, not 28 — so the ETA and the fertile
/// window (anchored to [averageCycleLengthValue]) can never disagree.

@ProviderFor(nextPeriodEta)
final nextPeriodEtaProvider = NextPeriodEtaProvider._();

/// Predicted next period start (date-only), or null when no cycle logged.
///
/// Baseline-aware: with too few logged intervals the ETA falls back to the
/// user's own onboarding answer, not 28 — so the ETA and the fertile
/// window (anchored to [averageCycleLengthValue]) can never disagree.

final class NextPeriodEtaProvider
    extends $FunctionalProvider<DateTime?, DateTime?, DateTime?>
    with $Provider<DateTime?> {
  /// Predicted next period start (date-only), or null when no cycle logged.
  ///
  /// Baseline-aware: with too few logged intervals the ETA falls back to the
  /// user's own onboarding answer, not 28 — so the ETA and the fertile
  /// window (anchored to [averageCycleLengthValue]) can never disagree.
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

String _$nextPeriodEtaHash() => r'4c4159330f1e7c129070a02af5972dc6823b841b';

/// Average cycle length in days (last 3 intervals, fallback 28).
/// Used for the home ring progress and predictions.

@ProviderFor(averageCycleLengthValue)
final averageCycleLengthValueProvider = AverageCycleLengthValueProvider._();

/// Average cycle length in days (last 3 intervals, fallback 28).
/// Used for the home ring progress and predictions.

final class AverageCycleLengthValueProvider
    extends $FunctionalProvider<int, int, int>
    with $Provider<int> {
  /// Average cycle length in days (last 3 intervals, fallback 28).
  /// Used for the home ring progress and predictions.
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
    r'29d4fd0523ec87e395f89901da7f024f85e819a9';
