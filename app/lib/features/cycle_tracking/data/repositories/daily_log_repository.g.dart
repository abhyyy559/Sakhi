// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'daily_log_repository.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(dailyLogRepository)
final dailyLogRepositoryProvider = DailyLogRepositoryProvider._();

final class DailyLogRepositoryProvider
    extends
        $FunctionalProvider<
          DailyLogRepository,
          DailyLogRepository,
          DailyLogRepository
        >
    with $Provider<DailyLogRepository> {
  DailyLogRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dailyLogRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dailyLogRepositoryHash();

  @$internal
  @override
  $ProviderElement<DailyLogRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DailyLogRepository create(Ref ref) {
    return dailyLogRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DailyLogRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DailyLogRepository>(value),
    );
  }
}

String _$dailyLogRepositoryHash() =>
    r'1c4b2883cd38238c84fbeafcff7e2a84a287d28d';
