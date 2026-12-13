import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakhi/core/database/app_database.dart';
import 'package:sakhi/core/database/database_provider.dart';
import 'package:sakhi/core/routing/app_router.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/core/theme/sakhi_design.dart';
import 'package:sakhi/core/theme/theme_aware.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/features/cycle_tracking/data/repositories/cycle_repository.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/home_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/log_period_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/widgets/forecast_panel.dart';
import 'package:sakhi/features/learn/presentation/learn_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_screen.dart';
import 'package:sakhi/features/settings/health_context.dart';

import 'onboarding_steps.dart';
import 'visual_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadVisualFonts);

  Future<ProviderContainer> start(
    WidgetTester tester, {
    double width = 390,
    double scale = 1,
    String role = 'tracker',
    bool setup = false,
    bool reducedMotion = true,
    bool dark = false,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'sakhi_onboarding_complete': !setup,
      'sakhi_user_role': role,
    });
    FlutterSecureStorage.setMockInitialValues({});
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    if (!setup) {
      final repo = CycleRepository(db.cycleDao);
      for (final day in [1, 29, 57, 85]) {
        final id = await repo.addCycle(startDate: DateTime(2026, 1, day));
        await repo.endCycle(id, DateTime(2026, 1, day + 3));
      }
    }
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        nowProvider.overrideWithValue(DateTime(2026, 1, 95, 10)),
      ],
    );
    addTearDown(container.dispose);
    final subscription = container.listen(appRouterProvider, (_, _) {});
    final router = subscription.read();
    SakhiColors.brightness = currentBrightness = dark
        ? Brightness.dark
        : Brightness.light;
    addTearDown(() {
      SakhiColors.brightness = currentBrightness = Brightness.light;
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: dark ? buildDarkAppTheme() : buildAppTheme(),
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reducedMotion,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'a tracker must confirm the date and the transition saves only one entry',
    (tester) async {
      final container = await start(tester, setup: true, reducedMotion: false);
      await reachPermissions(tester);
      await choose(tester, 'Not now');
      await choose(tester, 'Choose a date');
      await choose(tester, 'Cancel');
      expect(
        await container.read(cycleRepositoryProvider).getCycles(),
        isEmpty,
      );
      await choose(tester, 'Choose a date');
      await choose(tester, 'OK');
      final button = find.text('Begin tracking');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.tap(button);
      for (
        var i = 0;
        i < 12 && find.text('Your calendar is ready').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 40));
      }
      expect(find.text('Your calendar is ready'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      final cycles = await container.read(cycleRepositoryProvider).getCycles();
      expect(cycles.single.startDate, DateTime(2026, 4, 5));
    },
  );

  testWidgets('skipping a selected date leaves tracking history empty', (
    tester,
  ) async {
    final container = await start(tester, setup: true);
    await reachPermissions(tester);
    await choose(tester, 'Not now');
    await choose(tester, 'Choose a date');
    await choose(tester, 'OK');
    await choose(tester, 'Add a date later');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(await container.read(cycleRepositoryProvider).getCycles(), isEmpty);
  });

  testWidgets('empty-date setup and explorer journey never invent a cycle', (
    tester,
  ) async {
    final container = await start(tester, setup: true);
    await reachPermissions(tester, role: 'Just looking around');
    await choose(tester, 'Not now');
    await choose(tester, 'Start exploring');
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(await container.read(cycleRepositoryProvider).getCycles(), isEmpty);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
    expect(find.text('Learn'), findsOneWidget);
    await choose(tester, 'Open phase guides');
    expect(find.byType(LearnScreen), findsOneWidget);
    container.read(appRouterProvider).go('/partner');
    await tester.pumpAndSettle();
    expect(find.byType(PartnerScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets(
    'the estimate, phase guide, deep chart, and tab state are reachable',
    (tester) async {
      final container = await start(tester);
      expect(find.byType(ForecastPanel), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(5));
      expect(find.text('Behind your estimate'), findsNothing);
      expect(find.text('Log today').hitTestable(), findsOneWidget);
      await tester.tap(find.byTooltip('How this estimate works'));
      await tester.pumpAndSettle();
      expect(find.text('Behind your estimate'), findsOneWidget);
      await choose(tester, 'Done');
      await tester.drag(find.byType(ListView).first, const Offset(0, 900));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open phase guide'));
      await tester.pumpAndSettle();
      await choose(tester, 'Luteal');
      expect(find.text('After ovulation'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Explore hormone curves'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await choose(tester, 'Explore hormone curves');
      expect(find.text('Luteal phase'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      final router = container.read(appRouterProvider);
      router.go('/calendar');
      await tester.pumpAndSettle();
      router.go('/learn');
      await tester.pumpAndSettle();
      expect(find.text('After ovulation'), findsOneWidget);
      router.go('/home');
      await tester.pumpAndSettle();
      await container.read(healthContextProvider.notifier).setPregnant(true);
      await tester.pumpAndSettle();
      expect(find.byType(ForecastPanel), findsNothing);
      expect(find.text('Pregnancy mode is on'), findsOneWidget);
    },
  );

  testWidgets(
    'a supporter cannot open trackers or pair as an owner and can exit',
    (tester) async {
      final container = await start(tester, role: 'supporter');
      final router = container.read(appRouterProvider);
      for (final path in [
        '/learn',
        '/home',
        '/partner/setup',
        '/partner/pair?connectionId=4',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(find.byType(PartnerScreen), findsOneWidget);
      }
      await choose(tester, 'Quick exit');
      expect(router.routerDelegate.currentConfiguration.uri.path, '/settings');
    },
  );

  testWidgets('dated log opens from calendar and returns to that selection', (
    tester,
  ) async {
    final container = await start(tester);
    final router = container.read(appRouterProvider);
    router.go('/calendar');
    await tester.pumpAndSettle();
    await choose(tester, '3');
    await choose(tester, 'Log this day');
    expect(
      tester.widget<LogPeriodScreen>(find.byType(LogPeriodScreen)).date,
      DateTime(2026, 4, 3),
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/calendar');
    expect(find.text('Log this day'), findsOneWidget);
  });

  testWidgets(
    'partner consent steps resist double taps and support large text',
    (tester) async {
      final container = await start(tester, width: 320, dark: true, scale: 2);
      final router = container.read(appRouterProvider);
      router.go('/partner');
      await tester.pumpAndSettle();
      await choose(tester, 'Start sharing');
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -290),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Choose what they see'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Choose what they see')).dy,
        greaterThan(0),
      );
      await choose(tester, 'Continue');
      await choose(tester, 'Continue');
      await choose(tester, 'Continue');
      expect(find.text('Enter the name they should see.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Asha');
      await choose(tester, 'Continue');
      expect(find.text('Review before you share'), findsOneWidget);
      expect(find.text('Generate pairing code'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous step'));
      await tester.pumpAndSettle();
      expect(find.text('Asha'), findsOneWidget);
      await choose(tester, 'Quick exit');
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'large type on a narrow dark screen keeps the core views usable',
    (tester) async {
      final container = await start(tester, width: 320, dark: true, scale: 2);
      final router = container.read(appRouterProvider);
      for (final path in [
        '/home',
        '/learn',
        '/calendar',
        '/log',
        '/insights',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: path);
      }
    },
  );
}
