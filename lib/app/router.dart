import 'package:flutter/foundation.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers.dart';
import '../features/backup/presentation/backup_screen.dart';
import '../features/jaap/presentation/jaap_screen.dart';
import '../features/mantras/presentation/mantras_screen.dart';
import '../features/meditation/presentation/blackout_screen.dart';
import '../features/meditation/presentation/meditation_screen.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/progress/presentation/progress_screen.dart';
import '../features/festivals/presentation/festivals_screen.dart';
import '../features/reminders/presentation/reminders_screen.dart';
import '../features/support/data/demo_purchase_gateway.dart';
import '../features/support/presentation/support_screen.dart';
import '../features/sadhana/presentation/sadhana_screen.dart';
import '../features/settings/presentation/about_screen.dart';
import '../features/settings/presentation/settings_controller.dart';
import '../features/settings/presentation/settings_screen.dart';
import 'app_shell.dart';
import '../features/progress/presentation/year_review_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  final router = GoRouter(
    navigatorKey: rootKey,
    // The demo store opens straight on Support, for its review screenshot.
    initialLocation: kDebugMode && supportDemo ? '/support' : '/jaap',
    // Read, not watch: the router is built once, and the check runs on every
    // navigation, so a completed onboarding takes effect without rebuilding it.
    redirect: (context, state) {
      if (kDebugMode && supportDemo) return null;
      final onboarded = ref.read(settingsProvider).onboardingComplete;
      final atOnboarding = state.matchedLocation == '/onboarding';
      if (!onboarded && !atOnboarding) return '/onboarding';
      if (onboarded && atOnboarding) return '/jaap';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),

      // Full-screen experiences sit above the tabs.
      GoRoute(
        path: '/meditation',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const MeditationScreen(),
      ),
      GoRoute(
        path: '/blackout',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const BlackoutScreen(),
      ),
      GoRoute(
        path: '/mantras',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const MantrasScreen(),
      ),
      GoRoute(
        path: '/sadhana',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const SadhanaScreen(),
      ),
      GoRoute(
        path: '/reminders',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const RemindersScreen(),
      ),
      GoRoute(
        path: '/festivals',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const FestivalsScreen(),
      ),
      GoRoute(
        path: '/support',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const SupportScreen(),
      ),
      GoRoute(
        path: '/backup',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const BackupScreen(),
      ),
      GoRoute(
        path: '/year-review',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const YearReviewScreen(),
      ),
      GoRoute(
        path: '/about',
        parentNavigatorKey: rootKey,
        builder: (context, state) => const AboutScreen(),
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/jaap',
                builder: (context, state) => const JaapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/progress',
                builder: (context, state) => const ProgressScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/dates',
                builder: (context, state) => const FestivalsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: [
                  GoRoute(
                    path: ':section',
                    builder: (context, state) => SettingsScreen(
                      section: SettingsSection.fromName(
                        state.pathParameters['section'],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );

  // Each screen once per visit, by its route pattern (`/settings/:section`),
  // so no story or setting id is ever sent.
  String? lastScreen;
  void reportScreen() {
    final screen = router.routerDelegate.currentConfiguration.fullPath;
    if (screen.isEmpty || screen == lastScreen) return;
    lastScreen = screen;
    unawaited(ref.read(analyticsProvider).screen(screen));
  }

  router.routerDelegate.addListener(reportScreen);
  ref.onDispose(() => router.routerDelegate.removeListener(reportScreen));
  return router;
});
