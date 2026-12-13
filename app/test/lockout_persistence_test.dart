import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/widgets/lock_screen.dart';
import 'package:sakhi/core/utils/clock.dart';

/// Regression tests for SEC-04 (and SEC-06 wiring): brute-force throttling
/// state (failed-attempt counter + lockout deadline) is persisted in secure
/// storage, so killing the app no longer resets it.
///
/// The in-memory [stored] map stands in for the device keychain: it is
/// deliberately NOT cleared between "app kills" (widget disposal + re-pump
/// with a fresh ProviderContainer), exactly like the real keychain, which
/// survives a process death.
void main() {
  final stored = <String, String>{};
  final secureWindowCalls = <Map<String, Object?>>[];
  // Deterministic clock: advancing it expires lockouts without real waits.
  var fakeNow = DateTime(2026, 11, 21, 10, 0);

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});

    const storageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async {
          switch (call.method) {
            case 'read':
              return stored[call.arguments['key'] as String];
            case 'write':
              stored[call.arguments['key'] as String] =
                  call.arguments['value'] as String;
              return null;
            case 'delete':
              stored.remove(call.arguments['key'] as String);
              return null;
            case 'deleteAll':
              stored.clear();
              return null;
          }
          return null;
        });

    // SecureWindow is a best-effort native channel: record its calls so the
    // FLAG_SECURE wiring (SEC-06) is pinned without a native implementation.
    const secureWindowChannel = MethodChannel('sakhi.app/secure_window');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureWindowChannel, (call) async {
          secureWindowCalls.add({
            'method': call.method,
            'secure': (call.arguments as Map)['secure'],
          });
          return null;
        });
  });

  setUp(() {
    stored.clear();
    secureWindowCalls.clear();
    fakeNow = DateTime(2026, 11, 21, 10, 0);
    SharedPreferences.setMockInitialValues({});
  });

  /// NOTE: takes the [WidgetTester] because `testWidgets` runs the test body
  /// in a fake-async zone: `Future.delayed` never completes there without a
  /// pump, so the readiness poll below must advance time via [tester.pump].
  /// (Polling with `Future.delayed` deadlocks the test — it was the cause of
  /// the 10-minute timeout seen in the first version of this file.)
  Future<ProviderContainer> makeLockedContainer(WidgetTester tester) async {
    // Seed the PIN hash in the shared keychain map. On a "restart" the PIN
    // already exists — re-enabling it would (correctly) reset brute-force
    // state, which is exactly what this test must preserve.
    if (!stored.containsKey('sakhi_pin_hash')) {
      final seed = ProviderContainer();
      await seed.read(appLockProvider.notifier).enableWithPin('1234');
      seed.dispose();
    }

    final container = ProviderContainer(
      overrides: [
        lockClockProvider.overrideWith(
          (ref) =>
              () => fakeNow,
        ),
      ],
    );
    // Wait for the async settings load in build().
    for (var i = 0; i < 200; i++) {
      if (container.read(appLockProvider).value != null) break;
      await tester.pump(const Duration(milliseconds: 10));
    }
    container.read(lockedProvider.notifier).state = true;
    return container;
  }

  Future<void> pumpLockScreen(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LockScreen()),
      ),
    );
    // Lets initState's _loadPersistedLockout() future complete.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> enterPin(WidgetTester tester, String pin) async {
    for (final digit in pin.split('')) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    // verifyPin + setState land.
    await tester.pump(const Duration(milliseconds: 300));
  }

  /// Simulates an app kill: the widget tree (and its in-memory state) is
  /// destroyed while the keychain map survives. Drains pending fake-timers
  /// (e.g. the 900ms wrong-PIN feedback delay) so the test binding's
  /// no-pending-timers invariant holds at the end of each test.
  Future<void> killAndDispose(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    container.dispose();
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('lockout persists across an app kill', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    var container = await makeLockedContainer(tester);
    await pumpLockScreen(tester, container);
    expect(find.byType(LockScreen), findsOneWidget);

    for (var i = 0; i < 5; i++) {
      await enterPin(tester, '0000');
    }
    expect(find.textContaining('Too many wrong PINs'), findsOneWidget);

    // The counter and deadline were persisted before the UI updated.
    expect(stored['sakhi_lock_failed_attempts'], '5');
    final untilMs = int.parse(stored['sakhi_lock_lockout_until_ms']!);
    expect(
      untilMs,
      greaterThan(fakeNow.millisecondsSinceEpoch),
      reason: 'lockout deadline must be in the future',
    );

    // Kill the app: widget state dies, keychain survives.
    await killAndDispose(tester, container);

    // Shorten the persisted deadline to 2 fake-clock seconds so the test
    // doesn't wait out the real 30s lockout. The lock screen reads time from
    // lockClockProvider, so expiry is driven by advancing `fakeNow` below —
    // no race with cold-start JIT/plugin setup.
    stored['sakhi_lock_lockout_until_ms'] =
        '${fakeNow.millisecondsSinceEpoch + 2000}';

    // "Restart": fresh container, same keychain.
    container = await makeLockedContainer(tester);
    await pumpLockScreen(tester, container);

    // The lockout is still in force — the kill did not reset the counter.
    expect(find.textContaining('Too many wrong PINs'), findsOneWidget);
    expect(stored['sakhi_lock_failed_attempts'], '5');

    // The restored counter still drives the exponential backoff: let the
    // shortened lockout expire for real, fail once more, and the new lockout
    // must be the doubled 60s one — not a fresh 30s.
    // Advance the injected clock past the deadline, then let the ticker
    // fire. Deterministic: no real-time wait, no residual flake.
    fakeNow = fakeNow.add(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Too many wrong PINs'), findsNothing);
    await enterPin(tester, '0000');
    expect(find.textContaining('Too many wrong PINs'), findsOneWidget);
    expect(stored['sakhi_lock_failed_attempts'], '6');
    final untilMs2 = int.parse(stored['sakhi_lock_lockout_until_ms']!);
    final remainingSecs = (untilMs2 - fakeNow.millisecondsSinceEpoch) / 1000;
    expect(
      remainingSecs,
      greaterThan(45),
      reason: '6th failure must lock out ~60s (exponential), not ~30s',
    );

    await killAndDispose(tester, container);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a correct PIN clears the persisted brute-force state', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    var container = await makeLockedContainer(tester);
    await pumpLockScreen(tester, container);

    await enterPin(tester, '0000');
    await enterPin(tester, '0000');
    expect(stored['sakhi_lock_failed_attempts'], '2');
    expect(stored.containsKey('sakhi_lock_lockout_until_ms'), isFalse);

    await enterPin(tester, '1234');
    expect(container.read(lockedProvider), isFalse);
    expect(
      stored.containsKey('sakhi_lock_failed_attempts'),
      isFalse,
      reason: 'successful auth must wipe the persisted counter',
    );
    expect(stored.containsKey('sakhi_lock_lockout_until_ms'), isFalse);

    // Kill + restart: no lockout, counter starts fresh.
    await killAndDispose(tester, container);
    container = await makeLockedContainer(tester);
    await pumpLockScreen(tester, container);
    expect(find.textContaining('Too many wrong PINs'), findsNothing);
    await enterPin(tester, '0000');
    expect(stored['sakhi_lock_failed_attempts'], '1');

    await killAndDispose(tester, container);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an expired persisted lockout does not lock on restart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final seed = ProviderContainer();
    await seed.read(appLockProvider.notifier).enableWithPin('1234');
    seed.dispose();
    // Stale keychain state: 5 attempts, deadline 10s in the past.
    stored['sakhi_lock_failed_attempts'] = '5';
    stored['sakhi_lock_lockout_until_ms'] =
        '${fakeNow.millisecondsSinceEpoch - 10000}';

    final container = await makeLockedContainer(tester);
    await pumpLockScreen(tester, container);

    expect(find.textContaining('Too many wrong PINs'), findsNothing);
    // The pad is usable again; a correct PIN unlocks.
    await enterPin(tester, '1234');
    expect(container.read(lockedProvider), isFalse);

    await killAndDispose(tester, container);
    expect(tester.takeException(), isNull);
  });

  testWidgets('FLAG_SECURE is requested while the lock screen is visible', (
    tester,
  ) async {
    final container = await makeLockedContainer(tester);
    await pumpLockScreen(tester, container);

    expect(
      secureWindowCalls.any(
        (c) => c['method'] == 'setSecure' && c['secure'] == true,
      ),
      isTrue,
      reason: 'lock screen must request FLAG_SECURE on show (SEC-06)',
    );

    await killAndDispose(tester, container);
    expect(
      secureWindowCalls.any(
        (c) => c['method'] == 'setSecure' && c['secure'] == false,
      ),
      isTrue,
      reason: 'lock screen must release FLAG_SECURE on dispose',
    );
    expect(tester.takeException(), isNull);
  });
}
