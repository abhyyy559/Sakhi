import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/lock/widgets/lock_screen.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/calendar_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/home_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/log_period_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/onboarding_screen.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/irregularity_cards.dart';
import 'package:sakhi/features/settings/presentation/settings_screen.dart';

/// Renders each Sakhi screen at phone size and saves PNG screenshots.
/// Run with: flutter test test/screenshots_test.dart
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();

    // SharedPreferences has no platform implementation in unit tests.
    SharedPreferences.setMockInitialValues({});

    // flutter_secure_storage has no native implementation in unit tests;
    // mock its platform channel so ensureDatabaseKey() works.
    const storageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async {
          if (call.method == 'readAll') return <String, String>{};
          // read -> null (no key yet), write/delete/deleteAll -> no-op
          return null;
        });

    // path_provider likewise needs a documents dir in tests.
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return Directory.systemTemp.createTempSync('sakhi_test').path;
          }
          return null;
        });

    // Goldens resolve relative to this test file's directory; keep the
    // explicit directory creation on the same path.
    final dir = Directory('test/screenshots');
    if (!dir.existsSync()) dir.createSync(recursive: true);
  });

  Future<void> snap(WidgetTester tester, String name, Widget screen) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: screen,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/$name.png'),
    );
  }

  testWidgets('screenshot: onboarding', (tester) async {
    await snap(tester, 'onboarding', const OnboardingScreen());
  });

  testWidgets('screenshot: onboarding permissions page', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    // Drag exactly one page width at a time: welcome -> privacy -> permissions.
    // (A fling's velocity can skip pages; a drag moves precisely one.)
    await tester.drag(find.byType(PageView), const Offset(-540, 0));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(PageView), const Offset(-540, 0));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/onboarding_permissions.png'),
    );
  });

  testWidgets('screenshot: home (empty state)', (tester) async {
    await snap(tester, 'home_empty', const HomeScreen());
  });

  testWidgets('screenshot: log period', (tester) async {
    await snap(
      tester,
      'log_period',
      LogPeriodScreen(date: DateTime(2026, 9, 25)),
    );
  });

  testWidgets('screenshot: calendar', (tester) async {
    await snap(tester, 'calendar', const CalendarScreen());
  });

  testWidgets('screenshot: lock screen', (tester) async {
    await snap(tester, 'lock_screen', const LockScreen());
  });

  testWidgets('screenshot: settings', (tester) async {
    await snap(tester, 'settings', const SettingsScreen());
  });

  testWidgets('screenshot: insights irregularity cards', (tester) async {
    // Deterministic intervals anchored to today (oldest-first):
    // [24, 28, 30, 23, 41, 23] -> range 18 (>9) and two sub-24-day cycles
    // fire the highly-variable and frequent flags; the gap stays 0 days
    // so the long-gap rule never fires and no dates appear in the copy.
    final now = DateTime.now();
    final anchor = DateTime(now.year, now.month, now.day);
    final newestFirst = <DateTime>[anchor];
    for (final len in [23, 41, 23, 30, 28, 24]) {
      newestFirst.add(newestFirst.last.subtract(Duration(days: len)));
    }
    final evaluation = evaluateIrregularity(
      periodStartsAsc: newestFirst.reversed.toList(),
      ageRange: AgeRange.adult,
      now: anchor,
    );
    expect(evaluation.flags.length, 2);

    await snap(
      tester,
      'insights_irregularity',
      SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: IrregularityCards(evaluation: evaluation, onDismiss: (_) {}),
        ),
      ),
    );
  });
}
