import 'visual_harness.dart';

import 'package:sakhi/features/cycle_tracking/data/repositories/daily_log_repository.dart';
import 'package:sakhi/features/learn/presentation/learn_screen.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/insights_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/echo_screen.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/utils/clock.dart';

import 'package:sakhi/core/lock/widgets/lock_screen.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/calendar_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/home_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/log_period_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/onboarding_screen.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/irregularity_flags.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/irregularity_cards.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/phase_hormone_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/supplies_section.dart';
import 'package:sakhi/features/partner_mode/domain/partner_summary.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_setup_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/widgets/mirror_preview.dart';
import 'package:sakhi/features/settings/presentation/settings_screen.dart';

import 'onboarding_steps.dart';

/// Renders each Sakhi screen at phone size and saves PNG screenshots.
/// Run with: flutter test test/screenshots_test.dart
void main() {
  /// Single frozen instant for every golden. Used both as the injected clock
  /// override and as the anchor for any test-built data, so nothing in the
  /// screenshot suite reads the wall clock.
  final fixedNow = DateTime(2026, 9, 25, 10, 30);
  final nowOverride = nowProvider.overrideWithValue(fixedNow);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadVisualFonts();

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

  // In-memory database for every golden: the real file-based open spawns a
  // background isolate that never completes under testWidgets' fake async,
  // and without this each snap() opens a second AppDatabase on the same
  // executor, tripping drift's multiple-database warning.
  final dbOverride = appDatabaseProvider.overrideWith((ref) {
    final db = AppDatabase(NativeDatabase.memory());
    ref.onDispose(db.close);
    return db;
  });

  Future<void> snap(WidgetTester tester, String name, Widget screen) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbOverride, nowOverride],
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: screen,
        ),
      ),
    );
    if (name == 'onboarding' || name == 'home_empty') {
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/brand/sakhi.webp'),
          tester.element(find.byType(Scaffold).first),
        ),
      );
    }
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/$name.png'),
    );
  }

  final previews = <String, Widget>{
    'home': const HomeScreen(),
    'learn': const LearnScreen(),
    'calendar_seeded': const CalendarScreen(),
    'insights': const InsightsScreen(),
    'partner': const PartnerScreen(),
    'echo': const EchoScreen(),
    'hormones': const PhaseHormoneScreen(initialPhase: CyclePhase.follicular),
  };
  for (final entry in previews.entries) {
    testWidgets('preview: ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(780, 1688);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = CycleRepository(db.cycleDao);
      for (final ago in [97, 68, 40, 10]) {
        final start = DateTime(
          fixedNow.year,
          fixedNow.month,
          fixedNow.day - ago,
        );
        final id = await repo.addCycle(startDate: start);
        await repo.endCycle(id, start.add(const Duration(days: 3)));
        for (final day in [0, 2, 5, 9]) {
          final date = start.add(Duration(days: day));
          await DailyLogRepository(db.dailyLogDao).saveCheckIn(
            date,
            mood: day < 3 ? 2 : 4,
            energy: day < 3 ? 2 : 5,
            sleepHours: day < 3 ? 6 : 8,
            symptoms: {if (day < 3) 'cramps': 2},
          );
        }
      }
      await tester.pumpWidget(
        ProviderScope(
          overrides: [nowOverride, appDatabaseProvider.overrideWithValue(db)],
          child: MaterialApp(
            theme: buildAppTheme(),
            debugShowCheckedModeBanner: false,
            home: entry.value,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screenshots/${entry.key}.png'),
      );
    });
  }

  testWidgets('screenshot: onboarding', (tester) async {
    await snap(tester, 'onboarding', const OnboardingScreen());
  });

  testWidgets('screenshot: onboarding role page', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbOverride, nowOverride],
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    await choose(tester, 'Get started');

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/onboarding_role.png'),
    );
  });

  testWidgets('screenshot: onboarding identity page', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [nowOverride],
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    await reachIdentity(tester);

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/onboarding_identity.png'),
    );
  });

  testWidgets('screenshot: onboarding permissions page', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [dbOverride, nowOverride],
        child: MaterialApp(
          theme: buildAppTheme(),
          debugShowCheckedModeBanner: false,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    await reachPermissions(tester);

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

  testWidgets('screenshot: supporter partner screen', (tester) async {
    // Supporter mode: the partner dashboard is home, with the two-tab
    // nav bar (Partner · Settings). The role is restored afterwards so
    // later goldens render the default tracker layout.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sakhi_user_role', 'supporter');
    addTearDown(() async {
      final p = await SharedPreferences.getInstance();
      await p.remove('sakhi_user_role');
    });
    await snap(tester, 'supporter_partner', const PartnerScreen());
  });

  testWidgets('screenshot: insights irregularity cards', (tester) async {
    // Deterministic intervals anchored to today (oldest-first):
    // [24, 28, 30, 23, 41, 23] -> range 18 (>9) and two sub-24-day cycles
    // fire the highly-variable and frequent flags; the gap stays 0 days
    // so the long-gap rule never fires and no dates appear in the copy.
    // (the anchor is the frozen clock above, so no wall-clock read here).
    final now = fixedNow;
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

  testWidgets('screenshot: hormone phase card', (tester) async {
    // Luteal phase with an active irregularity flag: richest card state —
    // mini-curves, graded notices, and the per-session caveat banner.
    await snap(
      tester,
      'hormone_phase',
      SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: PhaseHormoneCard(
            phase: CyclePhase.luteal,
            hasActiveIrregularityFlag: true,
            onSeeFlags: () {},
          ),
        ),
      ),
    );
  });

  testWidgets('screenshot: supplies section', (tester) async {
    // "Need supplies?" card: five plain external links + required honesty copy.
    await snap(
      tester,
      'supplies_section',
      const SingleChildScrollView(
        child: Padding(padding: EdgeInsets.all(20), child: SuppliesSection()),
      ),
    );
  });

  testWidgets('screenshot: partner consent', (tester) async {
    // Step 0 of the setup flow: the explicit standalone consent screen.
    // Nothing is shared or generated from this screen.
    await snap(tester, 'partner_consent', const PartnerSetupScreen());
  });

  testWidgets('screenshot: partner mirror preview', (tester) async {
    // Deterministic summary: fixed dates so the golden is stable.
    final input = PartnerSummaryInput.derive(
      latestPeriodStart: DateTime(2026, 9, 1),
      avgCycleLength: 28,
      currentPeriodDates: [
        DateTime(2026, 9, 1),
        DateTime(2026, 9, 2),
        DateTime(2026, 9, 3),
        DateTime(2026, 9, 4),
        DateTime(2026, 9, 5),
      ],
      now: DateTime(2026, 9, 20),
    );
    final summary = buildPartnerSummary(
      input: input,
      enabledFields: {
        PartnerFields.nextPeriodEta,
        PartnerFields.periodDates,
        PartnerFields.fertileWindow,
      },
    );
    await snap(
      tester,
      'partner_mirror',
      Scaffold(
        backgroundColor: const Color(0xFFFDF7F4),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: MirrorPreview(summary: summary, viewerName: 'Aarav'),
          ),
        ),
      ),
    );
  });
}
