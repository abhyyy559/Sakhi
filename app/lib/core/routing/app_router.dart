import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/domain/cycle_phase.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/calendar_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/insights_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/log_period_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/home_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/onboarding_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/phase_hormone_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_pairing_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_scan_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_screen.dart';
import 'package:sakhi/features/partner_mode/presentation/screens/partner_setup_screen.dart';
import 'package:sakhi/features/settings/presentation/settings_screen.dart';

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
    await prefs.setBool(_prefsKey, true);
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

  return GoRouter(
    initialLocation: '/home',
    refreshListenable: onboardingRefresh,
    redirect: (context, state) {
      final done = onboardingRefresh.value ?? false;
      final onOnboarding = state.uri.path == '/onboarding';
      if (!done && !onOnboarding) return '/onboarding';
      if (done && onOnboarding) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/log',
        builder: (context, state) {
          final dateParam = state.uri.queryParameters['date'];
          final parsed = dateParam == null
              ? null
              : DateTime.tryParse(dateParam);
          final date = dateOnly(parsed ?? today());
          // ValueKey resets the form state when navigating between dates.
          return LogPeriodScreen(
            key: ValueKey(dateParam ?? 'today'),
            date: date,
          );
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
        path: '/hormones',
        builder: (context, state) {
          final phaseParam = state.uri.queryParameters['phase'];
          final initial = phaseParam == null
              ? null
              : CyclePhase.values
                    .where((p) => p.name == phaseParam)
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
              final id = int.tryParse(
                state.uri.queryParameters['connectionId'] ?? '',
              );
              if (id == null) return const PartnerScreen();
              return PartnerPairingScreen(connectionId: id);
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
                  final q = state.uri.queryParameters;
                  final port = int.tryParse(q['port'] ?? '');
                  final host = q['host'];
                  final code = q['code'];
                  if (host == null || port == null || code == null) {
                    return const PartnerScanScreen();
                  }
                  return PartnerJoinScreen(host: host, port: port, code: code);
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}
