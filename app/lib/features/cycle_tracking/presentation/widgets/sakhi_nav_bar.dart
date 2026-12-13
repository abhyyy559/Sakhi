import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:sakhi/features/cycle_tracking/domain/user_role.dart';
import 'package:sakhi/features/cycle_tracking/presentation/providers/user_role_provider.dart';

/// Shared bottom navigation, role-aware.
///
/// Tabs per role:
/// - tracker: Today · Calendar · Log · Insights · Learn · Partner (indices 0–5)
/// - explorer: Today · Calendar · Log · Insights · Learn (indices 0–4, no Partner tab)
/// - supporter: Partner · Settings (indices 0–1)
///
/// Screens pass their own index; tapping navigates via go_router. Tracker
/// and explorer share the first five indices, so existing tab screens need
/// no changes when the explorer role hides the Partner tab.
class SakhiNavBar extends ConsumerWidget {
  const SakhiNavBar({super.key, required this.currentIndex});

  final int currentIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(userRoleStateProvider).value ?? UserRole.tracker;
    final tabs = _tabsFor(role);
    final selected = currentIndex.clamp(0, tabs.length - 1);
    return NavigationBar(
      selectedIndex: selected,
      height: 72,
      labelBehavior:
          (MediaQuery.sizeOf(context).width / tabs.length < 60 ||
              MediaQuery.textScalerOf(context).scale(12) > 15)
          ? NavigationDestinationLabelBehavior.onlyShowSelected
          : NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (index) {
        if (index != selected) context.go(tabs[index].route);
      },
      destinations: [
        for (final tab in tabs)
          NavigationDestination(
            icon: Icon(tab.icon),
            selectedIcon: Icon(tab.selectedIcon),
            tooltip: tab.label,
            label: tab.label,
          ),
      ],
    );
  }
}

class _NavTab {
  const _NavTab(this.route, this.label, this.icon, this.selectedIcon);

  final String route;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _homeTab = _NavTab(
  '/home',
  'Today',
  Icons.home_outlined,
  Icons.home_rounded,
);
const _calendarTab = _NavTab(
  '/calendar',
  'Calendar',
  Icons.calendar_month_outlined,
  Icons.calendar_month_rounded,
);
const _logTab = _NavTab(
  '/log',
  'Log',
  Icons.add_circle_outline,
  Icons.add_circle_rounded,
);
const _insightsTab = _NavTab(
  '/insights',
  'Insights',
  Icons.bar_chart_outlined,
  Icons.bar_chart_rounded,
);
const _learnTab = _NavTab(
  '/learn',
  'Learn',
  Icons.auto_stories_outlined,
  Icons.auto_stories_rounded,
);
const _partnerTab = _NavTab(
  '/partner',
  'Partner',
  Icons.favorite_outline,
  Icons.favorite_rounded,
);
const _settingsTab = _NavTab(
  '/settings',
  'Settings',
  Icons.settings_outlined,
  Icons.settings_rounded,
);

List<_NavTab> _tabsFor(UserRole role) {
  switch (role) {
    case UserRole.supporter:
      // Read-only: the partner dashboard is home, settings is the only
      // other destination.
      return const [_partnerTab, _settingsTab];
    case UserRole.explorer:
      // Full tracker, no partner prompts: the Partner tab is hidden.
      return const [_homeTab, _calendarTab, _logTab, _insightsTab, _learnTab];
    case UserRole.tracker:
      return const [
        _homeTab,
        _calendarTab,
        _logTab,
        _insightsTab,
        _learnTab,
        _partnerTab,
      ];
  }
}
