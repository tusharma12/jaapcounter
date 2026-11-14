import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:japmala/app/theme/app_theme.dart';
import 'package:japmala/core/providers.dart';
import 'package:japmala/core/services/notification_service.dart';
import 'package:japmala/app/theme/app_themes.dart';
import 'package:japmala/features/jaap/presentation/counter_prefs.dart';
import 'package:japmala/features/onboarding/presentation/onboarding_screen.dart';
import 'package:japmala/features/settings/presentation/settings_controller.dart';
import 'package:japmala/l10n/app_localizations.dart';

import '../../support/test_harness.dart';

/// Stands in for the platform plugin, which does not answer in tests.
class _FakeNotifications extends NotificationService {
  List<ScheduledReminder> synced = const [];

  @override
  Future<void> sync(List<ScheduledReminder> reminders) async {
    synced = reminders;
  }

  @override
  Future<bool> requestPermission() async => true;
}

Future<ProviderContainer> _container([_FakeNotifications? notifications]) =>
    createTestContainer(
      overrides: [
        notificationServiceProvider.overrideWithValue(
          notifications ?? _FakeNotifications(),
        ),
      ],
    );

void main() {
  testWidgets('onboarding ends on the chosen mantra and goal', (tester) async {
    await usePhoneSurface(tester);
    final notifications = _FakeNotifications();
    final container = await _container(notifications);
    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (_, _) => const OnboardingScreen(),
        ),
        GoRoute(path: '/jaap', builder: (_, _) => const Text('counter')),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        // Follows the language setting, as the real app does, so the
        // English / हिन्दी switch shows on screen.
        child: Consumer(
          builder: (context, ref, _) => MaterialApp.router(
            locale: ref.watch(settingsProvider).locale,
            theme: AppTheme.light(),
            routerConfig: router,
            localizationsDelegates: const [
              AppL10n.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppL10n.supportedLocales,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // One welcome page, with the two things the app does for you.
    expect(find.text('Your Digital Jap Mala'), findsOneWidget);
    expect(find.text('Make Your Sadhana a Habit'), findsOneWidget);
    expect(find.text('Chant Without Distractions'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    // The tour of features sits between the welcome and the personal steps.
    expect(find.text('Everything in your hands'), findsOneWidget);
    expect(find.text('Auto Jaap'), findsOneWidget);
    expect(find.text('Bring your own music'), findsOneWidget);
    expect(find.text('Calming sounds'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Which mantra do you chant?'), findsOneWidget);
    expect(container.read(settingsProvider).localeCode, isNull);
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).localeCode, 'hi');
    expect(find.text('राधा राधा'), findsOneWidget, reason: 'mantras follow');
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).localeCode, 'en');
    expect(find.text('राधा राधा'), findsNothing);

    await tester.tap(find.text('Radha Radha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    // How the counter looks and sounds is chosen before the goal.
    expect(find.text('Make it yours'), findsOneWidget);
    await tester.ensureVisible(find.text('Ocean'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).themeId, AppThemeId.ocean);
    for (final key in ['onb-show-mantra', 'onb-falling-mantra', 'onb-music']) {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('onb-falling-mantra')));
    await tester.pumpAndSettle();
    expect(container.read(settingsProvider).fallingMantra, isTrue);
    await tester.tap(find.byKey(const ValueKey('onb-show-mantra')));
    await tester.pumpAndSettle();
    expect(container.read(hideMantraProvider), isTrue);
    expect(find.text('Music'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Your daily goal'), findsOneWidget);
    // A daily reminder is offered on the goal page, at 7:00 PM by default.
    expect(find.text('7:00 PM'), findsOneWidget);
    // Ekadashi and festival notes are offered too, on by default.
    expect(find.text('Ekadashi and festival reminders'), findsOneWidget);
    await tester.tap(find.text('11 malas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Jap'));
    await tester.pumpAndSettle();

    final settings = container.read(settingsProvider);
    expect(find.text('counter'), findsOneWidget);
    expect(settings.onboardingComplete, isTrue);
    expect(settings.activeMantraId, 'builtin.radha');
    expect(settings.fallbackDailyGoal, 1188);
    final jaap = notifications.synced.where((r) => r.date == null).toList();
    expect(jaap, hasLength(1));
    expect((jaap.single.hour, jaap.single.minute), (19, 0));
    expect(settings.festivalReminders, isTrue);
    expect(
      notifications.synced.where((r) => r.date != null),
      isNotEmpty,
      reason: 'the coming Ekadashis and festivals are scheduled',
    );
  });

  group('the mantra page', () {
    Future<ProviderContainer> pumpMantraPage(WidgetTester tester) async {
      await usePhoneSurface(tester);
      final container = await _container();
      final router = GoRouter(
        initialLocation: '/onboarding',
        routes: [
          GoRoute(
            path: '/onboarding',
            builder: (_, _) => const OnboardingScreen(),
          ),
          GoRoute(path: '/jaap', builder: (_, _) => const Text('counter')),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) => MaterialApp.router(
              locale: ref.watch(settingsProvider).locale,
              theme: AppTheme.light(),
              routerConfig: router,
              localizationsDelegates: const [
                AppL10n.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppL10n.supportedLocales,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
      }
      return container;
    }

    testWidgets('shows the mantras in the script of each language', (
      tester,
    ) async {
      await pumpMantraPage(tester);

      for (final (chip, ram) in [
        ('ગુજરાતી', 'રામ રામ'),
        ('ਪੰਜਾਬੀ', 'ਰਾਮ ਰਾਮ'),
        ('தமிழ்', 'ராம ராம'),
        ('తెలుగు', 'రామ రామ'),
        ('मराठी', 'राम राम'),
        ('English', 'Ram Ram'),
      ]) {
        await tester.tap(find.text(chip));
        await tester.pumpAndSettle();
        expect(find.text(ram), findsOneWidget, reason: chip);
      }
    });

    testWidgets('scrolls from the header, not only the list', (tester) async {
      await pumpMantraPage(tester);
      final title = find.text('Which mantra do you chant?');
      expect(title, findsOneWidget);
      final before = tester.getTopLeft(title).dy;

      // Dragging on the title itself: if only the list scrolled, this would
      // do nothing.
      await tester.drag(title, const Offset(0, -120));
      await tester.pumpAndSettle();

      expect(title, findsOneWidget);
      expect(tester.getTopLeft(title).dy, lessThan(before - 50));
    });

    testWidgets('can reach the last mantra and add your own', (tester) async {
      await pumpMantraPage(tester);

      await tester.scrollUntilVisible(
        find.text('Hare Rama Hare Rama Rama Rama Hare Hare'),
        300,
        scrollable: find.byType(Scrollable).last,
      );

      expect(
        find.text('Hare Rama Hare Rama Rama Rama Hare Hare'),
        findsOneWidget,
      );
    });
  });

  group('moving around', () {
    Future<ProviderContainer> pumpOnboarding(WidgetTester tester) async {
      await usePhoneSurface(tester);
      final container = await _container();
      final router = GoRouter(
        initialLocation: '/onboarding',
        routes: [
          GoRoute(
            path: '/onboarding',
            builder: (_, _) => const OnboardingScreen(),
          ),
          GoRoute(path: '/jaap', builder: (_, _) => const Text('counter')),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
            localizationsDelegates: const [
              AppL10n.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppL10n.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    testWidgets('Skip on the introduction lands on the personal steps', (
      tester,
    ) async {
      final container = await pumpOnboarding(tester);

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Which mantra do you chant?'), findsOneWidget);
      expect(
        container.read(settingsProvider).onboardingComplete,
        isFalse,
        reason: 'a skipped tour is not a skipped setup',
      );
    });

    testWidgets('Skip on a personal step finishes', (tester) async {
      final container = await pumpOnboarding(tester);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(container.read(settingsProvider).onboardingComplete, isTrue);
      expect(find.text('counter'), findsOneWidget);
    });

    testWidgets('Back returns, and is absent on the first page', (
      tester,
    ) async {
      await pumpOnboarding(tester);
      expect(find.byKey(const ValueKey('onboarding-back')), findsNothing);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Everything in your hands'), findsOneWidget);
      expect(find.byKey(const ValueKey('onboarding-back')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('onboarding-back')));
      await tester.pumpAndSettle();
      expect(find.text('Your Digital Jap Mala'), findsOneWidget);
    });
  });

  testWidgets('Ekadashi reminders can be left off in onboarding', (
    tester,
  ) async {
    await usePhoneSurface(tester);
    final notifications = _FakeNotifications();
    final container = await _container(notifications);
    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (_, _) => const OnboardingScreen(),
        ),
        GoRoute(path: '/jaap', builder: (_, _) => const Text('counter')),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
          localizationsDelegates: const [
            AppL10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppL10n.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }

    final row = find.byKey(const ValueKey('onboarding-observance-reminders'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: row, matching: find.byType(Switch)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start Jap'));
    await tester.pumpAndSettle();

    expect(container.read(settingsProvider).festivalReminders, isFalse);
    expect(notifications.synced.where((r) => r.date != null), isEmpty);
  });
}
