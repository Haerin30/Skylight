import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:skylight/ui/features/calculator/view_models/calculator_view_model.dart';
import 'package:skylight/ui/features/calculator/views/calculator_view.dart';
import 'package:skylight/ui/features/events/views/events_view.dart';
import 'package:skylight/ui/features/events/views/shard_calendar_web_view.dart';
import 'package:skylight/ui/features/planner/view_models/planner_view_model.dart';
import 'package:skylight/ui/features/planner/views/planner_view.dart';
import 'package:skylight/ui/features/settings/views/settings_view.dart';
import 'package:skylight/ui/features/today/view_models/sky_schedule_view_model.dart';
import 'package:skylight/ui/features/today/views/today_view.dart';

/// Builds SkyLight's declarative [GoRouter] with a persistent 4-tab shell.
GoRouter createAppRouter({
  required SkyScheduleViewModel scheduleViewModel,
  required CalculatorViewModel calculatorViewModel,
  required PlannerViewModel plannerViewModel,
}) {
  return GoRouter(
    initialLocation: '/today',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _SkyScaffoldShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) =>
                    TodayView(viewModel: scheduleViewModel),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/events',
                builder: (context, state) =>
                    EventsView(viewModel: scheduleViewModel),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calculator',
                builder: (context, state) =>
                    CalculatorView(viewModel: calculatorViewModel),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/planner',
                builder: (context, state) => PlannerView(
                  viewModel: plannerViewModel,
                  scheduleViewModel: scheduleViewModel,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => SettingsView(viewModel: scheduleViewModel),
      ),
      GoRoute(
        path: '/shards',
        builder: (context, state) => const ShardCalendarPage(),
      ),
    ],
  );
}

class _SkyScaffoldShell extends StatelessWidget {
  const _SkyScaffoldShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: _onTap,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Today',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'Events',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_fire_department_outlined),
            selectedIcon: Icon(Icons.local_fire_department),
            label: 'Candles',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Planner',
          ),
        ],
      ),
    );
  }
}
