// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'partner_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Derives the shareable summary input from the owner's cycle data.
///
/// Derived values only — this provider never touches daily_logs or
/// symptoms. Period dates come from the current cycle row's start/end
/// dates (current cycle only, capped at 10 days).

@ProviderFor(partnerSummaryInput)
final partnerSummaryInputProvider = PartnerSummaryInputProvider._();

/// Derives the shareable summary input from the owner's cycle data.
///
/// Derived values only — this provider never touches daily_logs or
/// symptoms. Period dates come from the current cycle row's start/end
/// dates (current cycle only, capped at 10 days).

final class PartnerSummaryInputProvider
    extends
        $FunctionalProvider<
          PartnerSummaryInput,
          PartnerSummaryInput,
          PartnerSummaryInput
        >
    with $Provider<PartnerSummaryInput> {
  /// Derives the shareable summary input from the owner's cycle data.
  ///
  /// Derived values only — this provider never touches daily_logs or
  /// symptoms. Period dates come from the current cycle row's start/end
  /// dates (current cycle only, capped at 10 days).
  PartnerSummaryInputProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'partnerSummaryInputProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$partnerSummaryInputHash();

  @$internal
  @override
  $ProviderElement<PartnerSummaryInput> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PartnerSummaryInput create(Ref ref) {
    return partnerSummaryInput(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PartnerSummaryInput value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PartnerSummaryInput>(value),
    );
  }
}

String _$partnerSummaryInputHash() =>
    r'18ebe565c3c85a60519473cd43f4c5a5709a1e1d';

/// The live shared summary for an active connection: current input +
/// the owner's consented fields. This is exactly what the partner sees
/// (and what the mirror preview renders).

@ProviderFor(livePartnerSummary)
final livePartnerSummaryProvider = LivePartnerSummaryFamily._();

/// The live shared summary for an active connection: current input +
/// the owner's consented fields. This is exactly what the partner sees
/// (and what the mirror preview renders).

final class LivePartnerSummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<PartnerSummary>,
          PartnerSummary,
          FutureOr<PartnerSummary>
        >
    with $FutureModifier<PartnerSummary>, $FutureProvider<PartnerSummary> {
  /// The live shared summary for an active connection: current input +
  /// the owner's consented fields. This is exactly what the partner sees
  /// (and what the mirror preview renders).
  LivePartnerSummaryProvider._({
    required LivePartnerSummaryFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'livePartnerSummaryProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$livePartnerSummaryHash();

  @override
  String toString() {
    return r'livePartnerSummaryProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PartnerSummary> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PartnerSummary> create(Ref ref) {
    final argument = this.argument as int;
    return livePartnerSummary(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is LivePartnerSummaryProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$livePartnerSummaryHash() =>
    r'f4abc956c6f0791f8f1cf9743276266160f0b99e';

/// The live shared summary for an active connection: current input +
/// the owner's consented fields. This is exactly what the partner sees
/// (and what the mirror preview renders).

final class LivePartnerSummaryFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PartnerSummary>, int> {
  LivePartnerSummaryFamily._()
    : super(
        retry: null,
        name: r'livePartnerSummaryProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The live shared summary for an active connection: current input +
  /// the owner's consented fields. This is exactly what the partner sees
  /// (and what the mirror preview renders).

  LivePartnerSummaryProvider call(int connectionId) =>
      LivePartnerSummaryProvider._(argument: connectionId, from: this);

  @override
  String toString() => r'livePartnerSummaryProvider';
}

/// Runs the expiry sweep whenever the partner area is opened: past-expiry
/// grants are stamped expired (sharing stops) and audited. Returns the
/// ids that just expired.

@ProviderFor(partnerExpirySweep)
final partnerExpirySweepProvider = PartnerExpirySweepProvider._();

/// Runs the expiry sweep whenever the partner area is opened: past-expiry
/// grants are stamped expired (sharing stops) and audited. Returns the
/// ids that just expired.

final class PartnerExpirySweepProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<int>>,
          List<int>,
          FutureOr<List<int>>
        >
    with $FutureModifier<List<int>>, $FutureProvider<List<int>> {
  /// Runs the expiry sweep whenever the partner area is opened: past-expiry
  /// grants are stamped expired (sharing stops) and audited. Returns the
  /// ids that just expired.
  PartnerExpirySweepProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'partnerExpirySweepProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$partnerExpirySweepHash();

  @$internal
  @override
  $FutureProviderElement<List<int>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<int>> create(Ref ref) {
    return partnerExpirySweep(ref);
  }
}

String _$partnerExpirySweepHash() =>
    r'9f2a7a78cb67929ab7cc98d7f1960a18c1e4da62';

/// One discreet reminder the day before a partner grant expires, so the
/// owner is asked (in-app, not in the notification) whether to renew.
/// Neutral copy — no partner details ever appear in notification text.

@ProviderFor(partnerExpiryReminders)
final partnerExpiryRemindersProvider = PartnerExpiryRemindersProvider._();

/// One discreet reminder the day before a partner grant expires, so the
/// owner is asked (in-app, not in the notification) whether to renew.
/// Neutral copy — no partner details ever appear in notification text.

final class PartnerExpiryRemindersProvider
    extends
        $FunctionalProvider<
          List<ScheduledReminder>,
          List<ScheduledReminder>,
          List<ScheduledReminder>
        >
    with $Provider<List<ScheduledReminder>> {
  /// One discreet reminder the day before a partner grant expires, so the
  /// owner is asked (in-app, not in the notification) whether to renew.
  /// Neutral copy — no partner details ever appear in notification text.
  PartnerExpiryRemindersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'partnerExpiryRemindersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$partnerExpiryRemindersHash();

  @$internal
  @override
  $ProviderElement<List<ScheduledReminder>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<ScheduledReminder> create(Ref ref) {
    return partnerExpiryReminders(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ScheduledReminder> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ScheduledReminder>>(value),
    );
  }
}

String _$partnerExpiryRemindersHash() =>
    r'61ad400982c859a8dd9a3ec8edfe18927ccc43e9';
