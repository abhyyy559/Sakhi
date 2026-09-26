import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/lock/app_lock.dart';
import 'package:sakhi/core/lock/widgets/lock_screen.dart';
import 'package:sakhi/main.dart';

void main() {
  final stored = <String, String>{};

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});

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

  testWidgets('Sakhi app boots and shows a Scaffold', (tester) async {
    // Phone-sized viewport: the default 800x600 test surface is shorter
    // than a real phone and trips scrollable layouts.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ProviderScope(child: SakhiApp()));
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

    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const SakhiApp()),
    );
    // Async settings load from storage -> cold-start lock engages.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 100));

    expect(container.read(lockedProvider), isTrue);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The forgot-PIN path needs a Navigator ancestor (showDialog) — also
    // only true now that the gate lives inside MaterialApp.
    await tester.tap(find.text('Forgot PIN?'));
    await tester.pump();
    expect(find.text('Remove app lock?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
