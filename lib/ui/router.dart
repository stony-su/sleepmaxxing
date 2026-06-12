import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'onboarding/onboarding_screen.dart';
import 'sleep/sleep_tab_screen.dart';
import 'sleep/sleeping_screen.dart';
import 'temple/slim_nav_bar.dart';
import 'temple/temple_screen.dart';
import 'theme.dart';

GoRouter buildRouter({required bool onboarded}) => GoRouter(
      initialLocation: onboarded ? '/' : '/onboarding',
      routes: [
        GoRoute(
            path: '/onboarding',
            builder: (_, _) => const OnboardingScreen()),
        GoRoute(path: '/', builder: (_, _) => const TempleScreen()),
        GoRoute(path: '/sleep', builder: (_, _) => const SleepTabScreen()),
        GoRoute(
            path: '/sleeping', builder: (_, _) => const SleepingScreen()),
        GoRoute(
            path: '/stats', builder: (_, _) => const _StubScreen('Stats')),
        GoRoute(
            path: '/library',
            builder: (_, _) => const _StubScreen('Library')),
        GoRoute(
            path: '/settings',
            builder: (_, _) => const _StubScreen('Settings')),
      ],
    );

/// Placeholder until the real screen's task lands.
class _StubScreen extends StatelessWidget {
  final String title;
  const _StubScreen(this.title);

  @override
  Widget build(BuildContext context) {
    final route = GoRouterState.of(context).uri.path;
    return Scaffold(
      body: Column(
        children: [
          Expanded(
              child: Center(
                  child: Text(title,
                      style: const TextStyle(color: Palette.textPrimary)))),
          if (route != '/onboarding') SlimNavBar(currentRoute: route),
        ],
      ),
    );
  }
}
