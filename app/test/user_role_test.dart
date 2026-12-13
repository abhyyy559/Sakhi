import 'onboarding_steps.dart';

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/routing/app_router.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/home_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/onboarding_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_screen.dart';
import 'package:sakhi/features/settings/presentation/settings_screen.dart';

/// Role-based onboarding: storage, the Q1/Q2 onboarding pages, the
/// settings role switch (with its safety copy), and the router's
/// supporter route guard.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();

    // flutter_secure_storage has no native implementation in unit tests.
    const storageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async {
          if (call.method == 'readAll') return <String, String>{};
          return null;
        });

    // path_provider likewise needs a documents dir in tests (Drift).
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return Directory.systemTemp.createTempSync('sakhi_role_test').path;
          }
          return null;
        });
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> setPrefs({bool onboardingDone = false, String? role}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sakhi_onboarding_complete', onboardingDone);
    if (role == null) {
      await prefs.remove('sakhi_user_role');
    } else {
      await prefs.setString('sakhi_user_role', role);
    }
  }

  group('UserRole storage', () {
    test('fromStorage defaults to tracker for missing/unknown values', () {
      expect(UserRole.fromStorage(null), UserRole.tracker);
      expect(UserRole.fromStorage('nonsense'), UserRole.tracker);
      expect(UserRole.fromStorage('supporter'), UserRole.supporter);
      expect(UserRole.fromStorage('explorer'), UserRole.explorer);
    });

    test('GenderIdentity.fromStorage returns null for missing/unknown', () {
      expect(GenderIdentity.fromStorage(null), isNull);
      expect(GenderIdentity.fromStorage('nonsense'), isNull);
      expect(GenderIdentity.fromStorage('woman'), GenderIdentity.woman);
      expect(
        GenderIdentity.fromStorage('undisclosed'),
        GenderIdentity.undisclosed,
      );
    });

    test(
      'setRole persists; a fresh provider reads the persisted value',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        expect(
          await container.read(userRoleStateProvider.future),
          UserRole.tracker,
        );

        await container
            .read(userRoleStateProvider.notifier)
            .setRole(UserRole.supporter);

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('sakhi_user_role'), 'supporter');

        final container2 = ProviderContainer();
        addTearDown(container2.dispose);
        expect(
          await container2.read(userRoleStateProvider.future),
          UserRole.supporter,
        );
      },
    );

    test('identity save/load round-trips; null clears', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(userRoleStateProvider.notifier);

      expect(await notifier.loadIdentity(), isNull);
      await notifier.saveIdentity(GenderIdentity.woman);
      expect(await notifier.loadIdentity(), GenderIdentity.woman);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sakhi_gender_identity'), 'woman');

      await notifier.saveIdentity(null);
      expect(await notifier.loadIdentity(), isNull);
    });
  });

  group('onboarding Q1/Q2', () {
    Future<void> pumpOnboarding(WidgetTester tester) async {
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
    }

    testWidgets('flings, repeat taps and back cannot skip choices', (
      tester,
    ) async {
      await pumpOnboarding(tester);
      await tester.fling(find.byType(Scaffold), const Offset(-520, 0), 1800);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Get started'));
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Tracking my own cycle'), findsOneWidget);
      await tester.fling(find.byType(Scaffold), const Offset(-520, 0), 1800);
      await tester.pumpAndSettle();
      expect(find.text('How do you\nidentify?'), findsNothing);
      await choose(tester, 'Tracking my own cycle');
      await choose(tester, 'Continue');
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
            .onPressed,
        isNull,
      );
      await tester.drag(find.byType(Scaffold), const Offset(520, 0));
      await tester.pumpAndSettle();
      expect(find.text('Woman'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Tracking my own cycle'), findsOneWidget);
    });

    testWidgets('explorer needs no date or cycle', (tester) async {
      await pumpOnboarding(tester);
      await reachPermissions(tester, role: 'Just looking around');
      await choose(tester, 'Not now');
      expect(find.text('Start exploring'), findsOneWidget);
      expect(find.text('Begin tracking'), findsNothing);
    });

    testWidgets('role page renders options and gates Continue', (tester) async {
      await pumpOnboarding(tester);
      await choose(tester, 'Get started');

      expect(find.text('What brings you\nto Sakhi?'), findsOneWidget);
      expect(find.text('Tracking my own cycle'), findsOneWidget);
      expect(find.text('Supporting someone I trust'), findsOneWidget);
      expect(find.text('Just looking around'), findsOneWidget);

      final continueBtn = find.widgetWithText(FilledButton, 'Continue');
      expect(tester.widget<FilledButton>(continueBtn).onPressed, isNull);

      await tester.tap(find.text('Just looking around'));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(continueBtn).onPressed, isNotNull);

      await tester.tap(continueBtn);
      await tester.pumpAndSettle();

      // Q2: identity. Stored on-device, never routes.
      expect(find.text('How do you\nidentify?'), findsOneWidget);
      expect(find.text('Woman'), findsOneWidget);
      expect(find.text('Man'), findsOneWidget);
      expect(find.text('Prefer not to say'), findsOneWidget);
    });

    testWidgets('supporter path ends on a welcome page, not the date page', (
      tester,
    ) async {
      await pumpOnboarding(tester);
      await choose(tester, 'Get started');
      await tester.tap(find.text('Supporting someone I trust'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Woman'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      await choose(tester, 'Continue');
      await choose(tester, 'Not now');
      expect(find.text('Ready when\nthey are.'), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);
      // No cycle-creation UI on the supporter path.
      expect(find.text('When did your\nlast period start?'), findsNothing);
      expect(find.text('Begin tracking'), findsNothing);
    });

    testWidgets('tracker path still ends on the date page', (tester) async {
      await pumpOnboarding(tester);
      await choose(tester, 'Get started');
      await tester.tap(find.text('Tracking my own cycle'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prefer not to say'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      await choose(tester, 'Continue');
      await choose(tester, 'Not now');
      expect(find.text('When did your\nlast period start?'), findsOneWidget);
      expect(find.text('Begin tracking'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Begin tracking'),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Add a date later'), findsOneWidget);
    });
  });

  group('role switching', () {
    Future<void> pumpSettings(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildAppTheme(),
            debugShowCheckedModeBanner: false,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('supporter settings also has the role switch', (tester) async {
      await setPrefs(role: 'supporter');
      await pumpSettings(tester);
      // The settings list grew (Reminders + Backup), so the role card is
      // now below the fold on a phone-sized viewport.
      await tester.scrollUntilVisible(find.text('Your role'), 300);
      expect(find.text('Your role'), findsOneWidget);
      expect(find.text('Supporting someone I trust'), findsOneWidget);
    });
    testWidgets('settings has a role switch that opens the picker', (
      tester,
    ) async {
      await setPrefs(role: 'tracker');

      await pumpSettings(tester);
      final roleTile = find.text('Tracking my own cycle');
      await tester.scrollUntilVisible(roleTile, 250);
      expect(find.text('Your role'), findsOneWidget);
      await tester.tap(roleTile);
      await tester.pumpAndSettle();
      expect(find.text('Switch role'), findsOneWidget);
    });
  });
  group('supporter route guard', () {
    Future<void> pumpRouter(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.listen(appRouterProvider, (_, _) {});
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: container.read(appRouterProvider),
            theme: buildAppTheme(),
            debugShowCheckedModeBanner: false,
          ),
        ),
      );
      // Fixed pumps, not pumpAndSettle: full-app screens own repeating
      // animations, so pumpAndSettle never settles (repo convention —
      // see the snap() helper in screenshots_test.dart). Twenty pumps
      // is ample for the async prefs reads and the router redirect.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    testWidgets('supporter is fenced to the partner area', (tester) async {
      await setPrefs(onboardingDone: true, role: 'supporter');
      await pumpRouter(tester);

      // /home redirects to /partner for supporters.
      expect(find.byType(PartnerScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      expect(find.text('Connect to someone'), findsOneWidget);
      expect(find.text('Share with someone you trust'), findsNothing);
      final router = GoRouter.of(tester.element(find.byType(PartnerScreen)));
      await tester.tap(find.text('Connect to someone'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Scan their code'), findsOneWidget);
      for (final path in ['/partner/setup', '/partner/pair?connectionId=1']) {
        router.go(path);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(router.routerDelegate.currentConfiguration.uri.path, '/partner');
      }
    });

    testWidgets('tracker keeps the full app', (tester) async {
      await setPrefs(onboardingDone: true, role: 'tracker');
      await pumpRouter(tester);

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(PartnerScreen), findsNothing);
    });

    testWidgets('unfinished onboarding still routes to onboarding', (
      tester,
    ) async {
      await setPrefs(onboardingDone: false, role: 'supporter');
      await pumpRouter(tester);

      expect(find.byType(OnboardingScreen), findsOneWidget);
    });
  });
}
