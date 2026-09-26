import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

    Future<void> dragOnce(WidgetTester tester) async {
      await tester.drag(find.byType(PageView), const Offset(-540, 0));
      await tester.pumpAndSettle();
    }

    testWidgets('role page renders options and gates Continue', (tester) async {
      await pumpOnboarding(tester);
      await dragOnce(tester); // welcome -> role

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
      await dragOnce(tester); // welcome -> role
      await tester.tap(find.text('Supporting someone I trust'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Woman'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      // privacy -> permissions -> supporter done (swipe past each).
      await dragOnce(tester);
      await dragOnce(tester);
      await dragOnce(tester);

      expect(find.text('Ready when\nthey are.'), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);
      // No cycle-creation UI on the supporter path.
      expect(find.text('When did your\nlast period start?'), findsNothing);
      expect(find.text('Begin tracking'), findsNothing);
    });

    testWidgets('tracker path still ends on the date page', (tester) async {
      await pumpOnboarding(tester);
      await dragOnce(tester); // welcome -> role
      await tester.tap(find.text('Tracking my own cycle'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Prefer not to say'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      await dragOnce(tester); // privacy
      await dragOnce(tester); // permissions
      await dragOnce(tester); // date

      expect(find.text('When did your\nlast period start?'), findsOneWidget);
      expect(find.text('Begin tracking'), findsOneWidget);
    });
  });

  group('settings role switch', () {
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

    testWidgets('shows current role; switch requires confirmation', (
      tester,
    ) async {
      await setPrefs(role: 'tracker');
      await pumpSettings(tester);

      expect(find.text('Your role'), findsOneWidget);
      expect(find.text('Tracking my own cycle'), findsOneWidget);

      await tester.tap(find.text('App role'));
      await tester.pumpAndSettle();
      expect(find.text('Choose your role'), findsOneWidget);

      await tester.tap(
        find.widgetWithText(
          RadioListTile<UserRole>,
          'Supporting someone I trust',
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await tester.pumpAndSettle();

      // Spec copy, verbatim.
      expect(find.text('Switch to supporter mode?'), findsOneWidget);
      expect(
        find.text(
          'Switching to supporter mode hides your tracking data. '
          'Your logs stay on this phone.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Switch'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sakhi_user_role'), 'supporter');
      expect(find.text('Supporting someone I trust'), findsOneWidget);
    });

    testWidgets('cancel keeps the current role', (tester) async {
      await setPrefs(role: 'tracker');
      await pumpSettings(tester);

      await tester.tap(find.text('App role'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Cancel keeps the current role.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sakhi_user_role'), 'tracker');
    });
  });

  group('supporter route guard', () {
    Future<void> pumpRouter(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      final container = ProviderContainer();
      addTearDown(container.dispose);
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
      expect(find.text('Share with someone you trust'), findsOneWidget);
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
