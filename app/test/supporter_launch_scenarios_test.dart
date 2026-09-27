import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/routing/app_router.dart';
import 'package:sakhi/core/theme/app_theme.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/home_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_screen.dart';

/// Abhiram's three device checks for the supporter path, verified in
/// widget tests before the Task A APK ships:
///
/// 1. Supporter on /partner: navigating to a tracker route redirects back,
///    and the system back button never reveals the tracker home.
/// 2. Cold start as supporter: the tracker home never renders — not even
///    for a frame — while the persisted role is being read. The router
///    parks on the neutral /boot screen until the role resolves.
/// 3. Settings role switch supporter -> tracker: the confirm dialog fires
///    with the spec copy, and the app re-renders for the tracker role
///    (no bottom bar on Settings; 5-tab bar on Home) without a restart.
///
/// Assertions use widget finders (repo convention): reading
/// `GoRouter.state` synchronously in the test harness throws, so route
/// state is proven by what renders.
void main() {
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();

    const storageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storageChannel, (call) async {
          if (call.method == 'readAll') return <String, String>{};
          return null;
        });

    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (call) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return Directory.systemTemp
                .createTempSync('sakhi_scenarios_test')
                .path;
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

  /// Pumps the real app router and settles through the async prefs reads.
  /// Returns the container so tests can drive the router.
  Future<ProviderContainer> pumpRouter(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    // Hold a subscription: appRouterProvider is auto-dispose, and without
    // a listener the container would drop the router instance that drives
    // the widget tree — `go()` would then talk to a detached router.
    // (In the real app, main.dart's ref.watch keeps it alive.)
    final sub = container.listen(appRouterProvider, (_, _) {});
    addTearDown(sub.close);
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
    // animations, so pumpAndSettle never settles.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    return container;
  }

  group('scenario 1: supporter navigation holds on /partner', () {
    testWidgets('tracker routes redirect back; system back never '
        'reveals tracker home', (tester) async {
      await setPrefs(onboardingDone: true, role: 'supporter');
      final container = await pumpRouter(tester);
      final router = container.read(appRouterProvider);

      expect(find.byType(PartnerScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // Any navigation attempt to a tracker route redirects to /partner.
      router.go('/home');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PartnerScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      router.go('/calendar');
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PartnerScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // System back on the root partner route: nothing to pop, so the
      // tracker home must not appear (on device the app would exit).
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PartnerScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
    });
  });

  group('scenario 2: cold start never flashes tracker home', () {
    testWidgets('no frame renders HomeScreen before the role resolves', (
      tester,
    ) async {
      await setPrefs(onboardingDone: true, role: 'supporter');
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

      // Walk every frame of the cold start one at a time: the tracker
      // home must never appear, even before the async role read lands.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          find.byType(HomeScreen),
          findsNothing,
          reason: 'tracker home rendered on cold-start frame $i',
        );
      }
      expect(find.byType(PartnerScreen), findsOneWidget);
    });

    testWidgets('tracker cold start still lands on /home with no boot '
        'screen left behind', (tester) async {
      await setPrefs(onboardingDone: true, role: 'tracker');
      await pumpRouter(tester);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(PartnerScreen), findsNothing);
    });
  });

  group('scenario 3: settings switch back to tracker re-renders nav', () {
    testWidgets('confirm dialog fires with spec copy; tracker chrome '
        'appears without restart', (tester) async {
      await setPrefs(onboardingDone: true, role: 'supporter');
      final container = await pumpRouter(tester);
      final router = container.read(appRouterProvider);

      router.go('/settings');
      // The settings body waits on the app-lock provider; give the async
      // reads time to land.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 300));
        if (find.text('App role').evaluate().isNotEmpty) break;
      }
      // Let the page transition finish: mid-transition both the old and
      // new route (each with its own nav bar) are in the tree.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      // Supporter settings: the 2-tab bar (Partner - Settings).
      expect(find.byType(NavigationDestination), findsNWidgets(2));

      await tester.tap(find.text('App role'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tracking my own cycle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Confirm dialog with the exact reverse-switch copy.
      expect(find.text('Leave supporter mode?'), findsOneWidget);
      expect(
        find.text(
          'Switching back to tracker restores your tracking screens. '
          'Everything stays on this phone.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Switch'));
      // No pumpAndSettle: /home owns repeating animations, so it never
      // settles (see pumpRouter above). Fixed pumps instead.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 300));
      }

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('sakhi_user_role'), 'tracker');

      // The role switch takes the new tracker straight to /home — nobody
      // is left stranded on the supporter Settings screen, and no manual
      // back-tap is needed.
      // HomeScreen has async init (Drift reads); wait for it to land.
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 300));
        if (find.byType(HomeScreen).evaluate().isNotEmpty) break;
      }

      // Tracker home with the full 5-tab bar, no restart.
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(NavigationDestination), findsNWidgets(5));
    });
  });
}
