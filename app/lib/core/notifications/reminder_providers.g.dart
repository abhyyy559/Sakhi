// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reminder_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Shared on-device notification service.

@ProviderFor(notificationService)
final notificationServiceProvider = NotificationServiceProvider._();

/// Shared on-device notification service.

final class NotificationServiceProvider
    extends
        $FunctionalProvider<
          NotificationService,
          NotificationService,
          NotificationService
        >
    with $Provider<NotificationService> {
  /// Shared on-device notification service.
  NotificationServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationServiceHash();

  @$internal
  @override
  $ProviderElement<NotificationService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  NotificationService create(Ref ref) {
    return notificationService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NotificationService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NotificationService>(value),
    );
  }
}

String _$notificationServiceHash() =>
    r'96969bc13ba04fb7ab202af06271f196ab5a0e11';

/// The reminders that should currently be scheduled, derived from cycle data.
///
/// Recomputes whenever predictions change (new period logged, cycle history
/// updated). Pure data — the sync provider below hands it to the OS.

@ProviderFor(cycleReminders)
final cycleRemindersProvider = CycleRemindersProvider._();

/// The reminders that should currently be scheduled, derived from cycle data.
///
/// Recomputes whenever predictions change (new period logged, cycle history
/// updated). Pure data — the sync provider below hands it to the OS.

final class CycleRemindersProvider
    extends
        $FunctionalProvider<
          List<ScheduledReminder>,
          List<ScheduledReminder>,
          List<ScheduledReminder>
        >
    with $Provider<List<ScheduledReminder>> {
  /// The reminders that should currently be scheduled, derived from cycle data.
  ///
  /// Recomputes whenever predictions change (new period logged, cycle history
  /// updated). Pure data — the sync provider below hands it to the OS.
  CycleRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cycleRemindersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cycleRemindersHash();

  @$internal
  @override
  $ProviderElement<List<ScheduledReminder>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<ScheduledReminder> create(Ref ref) {
    return cycleReminders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ScheduledReminder> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ScheduledReminder>>(value),
    );
  }
}

String _$cycleRemindersHash() => r'183d9f75913d54abc9c14e24318a4bd738d51a07';

/// Keeps the OS notification schedule in sync with cycle data.
///
/// Runs on app start and re-runs whenever the predictions change, so newly
/// logged periods automatically move the reminders. No-op until the user
/// grants the notification permission.

@ProviderFor(notificationSync)
final notificationSyncProvider = NotificationSyncProvider._();

/// Keeps the OS notification schedule in sync with cycle data.
///
/// Runs on app start and re-runs whenever the predictions change, so newly
/// logged periods automatically move the reminders. No-op until the user
/// grants the notification permission.

final class NotificationSyncProvider
    extends $FunctionalProvider<AsyncValue<void>, void, FutureOr<void>>
    with $FutureModifier<void>, $FutureProvider<void> {
  /// Keeps the OS notification schedule in sync with cycle data.
  ///
  /// Runs on app start and re-runs whenever the predictions change, so newly
  /// logged periods automatically move the reminders. No-op until the user
  /// grants the notification permission.
  NotificationSyncProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'notificationSyncProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$notificationSyncHash();

  @$internal
  @override
  $FutureProviderElement<void> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<void> create(Ref ref) {
    return notificationSync(ref);
  }
}

String _$notificationSyncHash() => r'ec4338962645b05e638c87f4d98dab0557a7bc92';
