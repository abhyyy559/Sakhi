import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/widgets/app_lock_gate.dart';
import 'package:sakhi/core/lock/widgets/lock_screen.dart';
import 'package:sakhi/core/lock/widgets/pin_pad.dart';
import 'package:sakhi/main.dart';

void main() {
  final stored = <String, String>{};

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});

    // path_provider needs a documents dir: the bootstrap gate opens the
    // real database file on launch (verifies it opens before rendering).
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return Directory.systemTemp.createTempSync('sakhi_test').path;
          }
          return null;
        });

    // flutter_secure_storage has no native implementation in unit tests.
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
            case 'readAll':
              return Map<String, String>.from(stored);
            case 'deleteAll':
              stored.clear();
              return null;
          }
          return null;
        });
  });

  setUp(() {
    stored.clear();
    SharedPreferences.setMockInitialValues({});
  });

  // In-memory database for all widget tests here: the real file-based open
  // spawns a background isolate that never completes under testWidgets'
  // fake async, and the bootstrap gate now verifies the database opens
  // before rendering.
  final dbOverride = appDatabaseProvider.overrideWith((ref) {
    final db = AppDatabase(NativeDatabase.memory());
    ref.onDispose(db.close);
    return db;
  });

  testWidgets('Sakhi app boots and shows a Scaffold', (tester) async {
    // Phone-sized viewport: the default 800x600 test surface is shorter
    // than a real phone and trips scrollable layouts.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(overrides: [dbOverride], child: const SakhiApp()),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lock overlay renders inside MaterialApp when the lock engages', (
    tester,
  ) async {
    // Regression test: the gate used to sit OUTSIDE MaterialApp, so the
    // moment the lock engaged, LockScreen's Scaffold threw
    // "No Directionality widget found" — an unusable error screen in
    // production. The screenshot golden masked this because it wraps
    // LockScreen in its own MaterialApp.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    // Seed a stored PIN + enabled lock, like a real device on second launch.
    final seed = ProviderContainer();
    await seed.read(appLockProvider.notifier).enableWithPin('1234');
    seed.dispose();

    final container = ProviderContainer(overrides: [dbOverride]);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SakhiApp()),
    );
    // Async settings load from storage -> cold-start lock engages.
    // Bootstrap opens the real database file and runs the expiry sweep
    // first, so allow frames until the tri-state lock resolves (null =
    // still unknown, never guessed).
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (container.read(lockedProvider) != null) break;
    }
    // One more frame: the gate rebuilds on the provider change, and the
    // LockScreen only enters the tree on that rebuild.
    await tester.pump();

    expect(container.read(lockedProvider), isTrue);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The forgot-PIN path needs a Navigator ancestor (showDialog) — also
    // only true now that the gate lives inside MaterialApp. In tests the
    // device credential is unavailable, so the "forgot PIN" flow must stop
    // BEFORE any dialog: no device auth, no lock removal.
    await tester.tap(find.text('Forgot PIN?'));
    await tester.pump();
    expect(find.text('Remove app lock?'), findsNothing);
    expect(container.read(lockedProvider), isTrue);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opaque veil covers the app while the lock state is unknown', (
    tester,
  ) async {
    // Regression test for the cold-start content flash: the lock state is
    // tri-state, and while it is null (settings still loading) an opaque
    // veil must cover everything — the app must never guess locked=false
    // and flash private content, nor guess locked=true either.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        dbOverride,
        appLockProvider.overrideWith(_NeverResolvingLock.new),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SakhiApp()),
    );
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Never guessed: still null after 2s of frames.
    expect(container.read(lockedProvider), isNull);
    // Neither the lock screen nor the app content is exposed — the veil's
    // spinner is the only progress indicator inside the gate.
    expect(find.byType(LockScreen), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AppLockGate),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'secure-storage failure fails CLOSED when a lock was configured',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: [
          dbOverride,
          appLockProvider.overrideWith(_FailingLock.new),
          lockConfiguredProvider.overrideWith((ref) => true),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const SakhiApp(),
        ),
      );
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (container.read(lockedProvider) != null) break;
      }
      await tester.pump();

      expect(container.read(lockedProvider), isTrue);
      expect(find.byType(LockScreen), findsOneWidget);
      expect(
        find.textContaining('Secure storage is unavailable'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('storage error with no configured lock does not lock users out', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final container = ProviderContainer(
      overrides: [
        dbOverride,
        appLockProvider.overrideWith(_FailingLock.new),
        lockConfiguredProvider.overrideWith((ref) => false),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SakhiApp()),
    );
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (container.read(lockedProvider) != null) break;
    }
    await tester.pump();

    expect(container.read(lockedProvider), isFalse);
    expect(find.byType(LockScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('five wrong PINs trigger the brute-force lockout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final seed = ProviderContainer();
    await seed.read(appLockProvider.notifier).enableWithPin('1234');
    seed.dispose();

    final container = ProviderContainer(overrides: [dbOverride]);
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SakhiApp()),
    );
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (container.read(lockedProvider) != null) break;
    }
    await tester.pump();
    expect(find.byType(LockScreen), findsOneWidget);

    // The keypad stays disabled until both persisted lockout values load.
    final pad = find.byType(PinPad);
    for (var i = 0; i < 10 && !tester.widget<PinPad>(pad).enabled; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.widget<PinPad>(pad).enabled, isTrue);

    Future<void> enterPin(String pin) async {
      for (final digit in pin.split('')) {
        await tester.tap(find.text(digit));
        await tester.pump();
      }
      // verifyPin + setState land.
      await tester.pump(const Duration(milliseconds: 200));
    }

    // Five wrong PINs: the pad locks out instead of accepting more guesses.
    for (var i = 0; i < 5; i++) {
      await enterPin('0000');
    }

    expect(find.textContaining('Too many wrong PINs'), findsOneWidget);
    // Still locked — the lockout neither unlocks nor crashes.
    expect(container.read(lockedProvider), isTrue);
    expect(find.byType(LockScreen), findsOneWidget);
    // Flush the wrong-PIN reset timer so teardown sees no pending timers.
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('PIN pad never completes a stale four-digit capture', (
    tester,
  ) async {
    final completed = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PinPad(onCompleted: completed.add)),
      ),
    );

    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump(const Duration(milliseconds: 200));

    expect(completed, isEmpty);

    await tester.tap(find.text('5'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(completed, equals(['1235']));
  });
}

/// Never resolves: simulates secure storage that hasn't answered yet, so
/// the tri-state lock stays null and the veil must cover the app.
class _NeverResolvingLock extends AppLockController {
  @override
  AsyncValue<AppLockSettings> build() => const AsyncLoading();
}

/// Secure storage that throws: the gate must fail closed, not reveal data.
class _FailingLock extends AppLockController {
  @override
  AsyncValue<AppLockSettings> build() => AsyncError<AppLockSettings>(
    StateError('secure storage unavailable'),
    StackTrace.current,
  );
}
