// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_connect_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Display-only Health Connect context for [day] (local calendar day).
///
/// Refresh with `ref.invalidate(healthConnectDayContextProvider(day))`
/// after a reconcile or a permission change.

@ProviderFor(healthConnectDayContext)
final healthConnectDayContextProvider = HealthConnectDayContextFamily._();

/// Display-only Health Connect context for [day] (local calendar day).
///
/// Refresh with `ref.invalidate(healthConnectDayContextProvider(day))`
/// after a reconcile or a permission change.

final class HealthConnectDayContextProvider
    extends
        $FunctionalProvider<
          AsyncValue<HealthConnectDayContext>,
          HealthConnectDayContext,
          FutureOr<HealthConnectDayContext>
        >
    with
        $FutureModifier<HealthConnectDayContext>,
        $FutureProvider<HealthConnectDayContext> {
  /// Display-only Health Connect context for [day] (local calendar day).
  ///
  /// Refresh with `ref.invalidate(healthConnectDayContextProvider(day))`
  /// after a reconcile or a permission change.
  HealthConnectDayContextProvider._({
    required HealthConnectDayContextFamily super.from,
    required DateTime super.argument,
  }) : super(
         retry: null,
         name: r'healthConnectDayContextProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$healthConnectDayContextHash();

  @override
  String toString() {
    return r'healthConnectDayContextProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<HealthConnectDayContext> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<HealthConnectDayContext> create(Ref ref) {
    final argument = this.argument as DateTime;
    return healthConnectDayContext(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is HealthConnectDayContextProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$healthConnectDayContextHash() =>
    r'6b0e295c1f115ec97a5203967c7340758f9f6f1e';

/// Display-only Health Connect context for [day] (local calendar day).
///
/// Refresh with `ref.invalidate(healthConnectDayContextProvider(day))`
/// after a reconcile or a permission change.

final class HealthConnectDayContextFamily extends $Family
    with
        $FunctionalFamilyOverride<FutureOr<HealthConnectDayContext>, DateTime> {
  HealthConnectDayContextFamily._()
    : super(
        retry: null,
        name: r'healthConnectDayContextProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Display-only Health Connect context for [day] (local calendar day).
  ///
  /// Refresh with `ref.invalidate(healthConnectDayContextProvider(day))`
  /// after a reconcile or a permission change.

  HealthConnectDayContextProvider call(DateTime day) =>
      HealthConnectDayContextProvider._(argument: day, from: this);

  @override
  String toString() => r'healthConnectDayContextProvider';
}
