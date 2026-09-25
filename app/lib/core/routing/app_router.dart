import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakhi/core/routing/placeholder_screen.dart';
import 'package:sakhi/core/utils/date_utils.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/calendar_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/insights_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/log_period_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/home_screen.dart';
import 'package:sakhi/features/cycle_tracking/presentation/screens/onboarding_screen.dart';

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
        path: '/partner',
        builder: (context, state) => const PlaceholderScreen(
          title: 'Partner',
          subtitle: 'Consent-scoped partner dashboard lands here.',
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const PlaceholderScreen(
          title: 'Settings',
          subtitle: 'Privacy controls + data management lands here.',
        ),
      ),
    ],
  );
}
