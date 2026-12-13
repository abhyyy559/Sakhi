import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/core/utils/clock.dart';
import 'package:sakhi/features/learn/presentation/learn_screen.dart';
import 'package:sakhi/features/partner_mode/domain/pairing_crypto.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/calendar_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/echo_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/insights_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/log_period_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/home_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/onboarding_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/phase_hormone_screen.dart';
import 'package:sakhi/features/health_connect/presentation/screens/health_connect_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_pairing_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_scan_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_setup_screen.dart';
import 'package:sakhi/features/settings/presentation/settings_screen.dart';
import 'package:sakhi/features/wellness/presentation/screens/wellness_screen.dart';

part 'app_router.g.dart';

/// Whether the user has completed onboarding, persisted across launches.
///
/// Stored in [SharedPreferences] — this is a plain local flag, not a secret.
/// Persisting it matters: without it, every cold start would re-run
/// onboarding and re-saving the first cycle would insert duplicate rows.
@riverpod
class OnboardingState extends _$OnboardingState {
  static const _prefsKey = 'sakhi_onboarding_complete';

  @override
  Future<bool> build() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefsKey) ?? false;
  }

  Future<void> complete() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setBool(_prefsKey, true)) {
      throw StateError('Setup could not be saved.');
    }
    state = const AsyncData(true);
  }
}

/// App-wide router. Generated provider: `appRouterProvider`.
@riverpod
GoRouter appRouter(Ref ref) {
  // Re-run redirects when the (async) onboarding flag resolves or changes.
  final onboardingRefresh = ValueNotifier<bool?>(null);
  ref.listen<AsyncValue<bool>>(
    onboardingStateProvider,
    (_, next) => onboardingRefresh.value = next.value,
    fireImmediately: true,
  );
  ref.onDispose(onboardingRefresh.dispose);

  // Same for the (async) role: supporters are fenced to the partner area
  // + settings. While the role is still loading we hold position
  // (redirect returns null) rather than flash the wrong home.
  final roleRefresh = ValueNotifier<UserRole?>(null);
  ref.listen<AsyncValue<UserRole>>(
    userRoleStateProvider,
    (_, next) => roleRefresh.value = next.value,
    fireImmediately: true,
  );
  ref.onDispose(roleRefresh.dispose);

  Uri? pendingLocation;
  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: Listenable.merge([onboardingRefresh, roleRefresh]),
    redirect: (context, state) {
      final done = onboardingRefresh.value;
      final path = state.uri.path;
      final onOnboarding = path == '/onboarding';
      final role = roleRefresh.value;
      if (done == null || (done && role == null)) {
        if (path != '/boot' && !onOnboarding) pendingLocation = state.uri;
        return path == '/boot' ? null : '/boot';
      }
      if (!done) {
        if (!onOnboarding && path != '/boot') pendingLocation = state.uri;
        return onOnboarding ? null : '/onboarding';
      }
      if (onOnboarding || path == '/boot') {
        final target = pendingLocation;
        pendingLocation = null;
        // Use only an internal location observed by this router. Redirect
        // runs again for that destination, including the supporter fence.
        if (target != null && !target.hasScheme && !target.hasAuthority) {
          return target.toString();
        }
        return role == UserRole.supporter ? '/partner' : '/home';
      }
      if (role == UserRole.explorer &&
          (path == '/partner' || path.startsWith('/partner/'))) {
        return '/home';
      }
      if (role == UserRole.supporter && !_isSupporterRoute(path)) {
        return '/partner';
      }
      // Credentials only travel as in-memory extras from an explicit action.
      if (path == '/partner/pair' &&
          (state.extra is! int || (state.extra as int) <= 0)) {
        return '/partner/setup';
      }
      if (path == '/partner/view/join') {
        final args = state.extra;
        if (args is! PartnerJoinDetails ||
            args.host.trim().isEmpty ||
            args.port < 1 ||
            args.port > 65535 ||
            args.code.length != 6 ||
            !args.code.split('').every(PairingCrypto.codeAlphabet.contains)) {
          return '/partner/view/manual';
        }
      }
      return null;
    },
    routes: [
      GoRoute(path: '/boot', builder: (context, state) => const _BootScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => shell,
        branches: [
          for (final tab in <GoRoute>[
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
            ),
            GoRoute(
              path: '/log',
              builder: (context, state) {
                final dateParam = state.uri.queryParameters['date'];
                final parsed = dateParam == null
                    ? null
                    : DateTime.tryParse(dateParam);
                final date = dateOnly(parsed ?? ref.read(nowProvider));
                // ValueKey resets the form state when navigating between dates.
                return LogPeriodScreen(key: ValueKey(date), date: date);
              },
            ),
            GoRoute(
              path: '/calendar',
              builder: (context, state) => const CalendarScreen(),
            ),
            GoRoute(
              path: '/insights',
              builder: (context, state) => const InsightsScreen(),
            ),
            GoRoute(
              path: '/learn',
              builder: (context, state) {
                final phase = state.uri.queryParameters['phase'];
                return LearnScreen(
                  initialPhase: CyclePhase.values
                      .where((p) => p.name == phase)
                      .firstOrNull,
                );
              },
            ),
          ])
            StatefulShellBranch(routes: [tab]),
        ],
      ),
      GoRoute(path: '/echo', builder: (context, state) => const EchoScreen()),
      GoRoute(
        path: '/wellness',
        builder: (context, state) => const WellnessScreen(),
      ),
      GoRoute(
        path: '/hormones',
        builder: (context, state) {
          final phaseParam = state.uri.queryParameters['phase'];
          final initial = phaseParam == null
              ? null
              : CyclePhase.values
                    .where(
                      (p) => p.name.toLowerCase() == phaseParam.toLowerCase(),
                    )
                    .firstOrNull;
          return PhaseHormoneScreen(initialPhase: initial);
        },
      ),
      GoRoute(
        path: '/partner',
        builder: (context, state) => const PartnerScreen(),
        routes: [
          GoRoute(
            path: 'setup',
            builder: (context, state) => const PartnerSetupScreen(),
          ),
          GoRoute(
            path: 'pair',
            builder: (context, state) {
              return PartnerPairingScreen(connectionId: state.extra! as int);
            },
          ),
          GoRoute(
            path: 'view',
            builder: (context, state) => const PartnerScanScreen(),
            routes: [
              GoRoute(
                path: 'scan',
                builder: (context, state) => const PartnerQrScanView(),
              ),
              GoRoute(
                path: 'manual',
                builder: (context, state) => const PartnerManualEntryView(),
              ),
              GoRoute(
                path: 'join',
                builder: (context, state) {
                  final details = state.extra;
                  if (details is! PartnerJoinDetails) {
                    return const PartnerScanScreen();
                  }
                  return PartnerJoinScreen(
                    host: details.host,
                    port: details.port,
                    code: details.code,
                    expectedOwnerKey: details.expectedOwnerKey,
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'health-connect',
            builder: (context, state) => const HealthConnectScreen(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
}

/// Routes a supporter may use: the partner area and settings.
///
/// Everything else (home, log, calendar, insights, hormones) redirects
/// to the partner dashboard for supporters — supporter mode is read-only
/// and shows no tracking UI.
bool _isSupporterRoute(String path) {
  return path == '/partner' ||
      path == '/partner/view' ||
      path.startsWith('/partner/view/') ||
      path == '/settings';
}

/// Neutral cold-start screen shown only while the persisted role is being
/// read. Deliberately role-blind: no tracking UI, no partner UI, just the
/// app background and a spinner. It typically lives for a few frames.
class _BootScreen extends StatelessWidget {
  const _BootScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
