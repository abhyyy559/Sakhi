import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shared bottom navigation for Sakhi's five tabs.
///
/// Index mapping: 0 Home · 1 Calendar · 2 Log · 3 Insights · 4 Partner.
/// Screens pass their own index; tapping navigates via go_router.
class SakhiNavBar extends StatelessWidget {
  const SakhiNavBar({super.key, required this.currentIndex});

  final int currentIndex;

  static const _routes = [
    '/home',
    '/calendar',
    '/log',
    '/insights',
    '/partner',
  ];

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: (index) {
        if (index != currentIndex) context.go(_routes[index]);
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.calendar_month_outlined),
          selectedIcon: Icon(Icons.calendar_month_rounded),
          label: 'Calendar',
        ),
        NavigationDestination(
          icon: Icon(Icons.add_circle_outline),
          selectedIcon: Icon(Icons.add_circle_rounded),
          label: 'Log',
        ),
        NavigationDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart_rounded),
          label: 'Insights',
        ),
        NavigationDestination(
          icon: Icon(Icons.favorite_outline),
          selectedIcon: Icon(Icons.favorite_rounded),
          label: 'Partner',
        ),
      ],
    );
  }
}
