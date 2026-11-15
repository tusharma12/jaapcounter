import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:japmala/features/settings/presentation/settings_screen.dart';
import 'package:japmala/features/support/data/support_products.dart';
import 'package:japmala/features/support/presentation/social_links_row.dart';
import 'package:japmala/features/support/presentation/support_controller.dart';
import 'package:japmala/features/support/presentation/support_screen.dart';

import '../../support/fake_purchase_gateway.dart';
import '../../support/test_harness.dart';

/// Scrolls [finder] fully into view: a lazy list has not built it until it
/// is near, and a card half under the buy bar cannot be tapped.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  late FakePurchaseGateway store;

  Future<ProviderContainer> pumpSupport(
    WidgetTester tester, {
    bool stocked = true,
    Set<String>? owned = const {},
    Map<String, Object> preferences = const {},
  }) async {
    await usePhoneSurface(tester);
    store = FakePurchaseGateway(stocked: stocked)..owned = owned;
    final container = await createTestContainer(
      preferences: preferences,
      overrides: [purchaseGatewayProvider.overrideWithValue(store)],
    );
    await pumpScreen(tester, container, const SupportScreen());
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('shows the tiers and tips at the launch prices', (tester) async {
    await pumpSupport(tester);

    expect(find.text('Keep JaapMitra free'), findsOneWidget);
    expect(find.text(r'$1.99 / week'), findsOneWidget);
    expect(find.text(r'$7.99 / month'), findsOneWidget);
    expect(find.text(r'$38.99'), findsOneWidget);
    expect(find.text('BEST VALUE'), findsOneWidget);
    await _reveal(tester, find.byKey(const ValueKey('support-tip-generous')));
    for (final price in [r'$1.99', r'$4.99', r'$8.99']) {
      expect(find.text(price), findsWidgets, reason: 'a tip at $price');
    }
    expect(find.text(r'Support for $1.99 / week'), findsOneWidget);
  });

  testWidgets('choosing a tier changes what the button buys', (tester) async {
    await pumpSupport(tester);

    await _reveal(tester, find.byKey(const ValueKey('support-tier-lifetime')));
    await tester.tap(find.byKey(const ValueKey('support-tier-lifetime')));
    await tester.pumpAndSettle();
    expect(find.text(r'Support for $38.99, once'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('support-buy')));
    // The store has not answered, so the button shows progress.
    await tester.pump();
    expect(store.bought, [SupportProducts.lifetime]);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a tip buys at once, and a bought tier makes a supporter', (
    tester,
  ) async {
    final container = await pumpSupport(tester);
    await _reveal(tester, find.byKey(const ValueKey('support-tip-gift')));
    await tester.tap(find.byKey(const ValueKey('support-tip-gift')));
    await tester.pump();
    expect(store.bought, [SupportProducts.tipGift]);

    // A tip thanks the user but does not make a supporter.
    store.deliver(SupportProducts.tipGift, PurchaseStatus.purchased);
    await tester.pumpAndSettle();
    expect(find.text('Thank you for supporting JaapMitra ♥'), findsOneWidget);
    expect(container.read(supporterProvider), isFalse);
    expect(store.completed, [SupportProducts.tipGift]);

    store.deliver(SupportProducts.monthly, PurchaseStatus.purchased);
    await tester.pumpAndSettle();
    expect(container.read(supporterProvider), isTrue);
    expect(find.text('Manage support'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('support-buy')),
      findsNothing,
      reason: 'a supporter is not asked to buy again',
    );
  });

  testWidgets('with no products it says so and can retry', (tester) async {
    await pumpSupport(tester, stocked: false);

    expect(
      find.text(
        'Purchases are not available right now. Check your connection and '
        'try again.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('support-buy')), findsNothing);
    final before = store.loads;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(store.loads, before + 1);
  });

  testWidgets('the socials sit in one line, each name under its icon', (
    tester,
  ) async {
    await usePhoneSurface(tester);
    final container = await createTestContainer();
    await pumpScreen(tester, container, const Scaffold(body: SocialLinksRow()));
    await tester.pumpAndSettle();

    final keys = ['instagram', 'facebook', 'website', 'developer'];
    final tops = [
      for (final key in keys)
        tester.getTopLeft(find.byKey(ValueKey('social-$key'))).dy,
    ];
    expect(tops.toSet(), hasLength(1), reason: 'all four on one line');
    for (final name in ['Instagram', 'Facebook', 'Website', 'Developer']) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    // The name is under its icon.
    final icon = tester.getBottomLeft(
      find.descendant(
        of: find.byKey(const ValueKey('social-instagram')),
        matching: find.byType(Container),
      ),
    );
    expect(tester.getTopLeft(find.text('Instagram')).dy, greaterThan(icon.dy));
  });

  testWidgets(
    'Settings leads with Support the developer',
    (tester) async {
      await usePhoneSurface(tester);
      final container = await createTestContainer();
      await pumpScreen(tester, container, const SettingsScreen());
      await tester.pumpAndSettle();

      final support = find.byKey(const ValueKey('settings-support'));
      expect(find.text('Support the developer'), findsOneWidget);
      expect(find.text('Keep JaapMitra free for everyone'), findsOneWidget);
      expect(
        tester.getTopLeft(support).dy,
        lessThan(tester.getTopLeft(find.text('JAAP')).dy),
        reason: 'above every group',
      );
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );

  testWidgets(
    'Android hides Support the developer for now',
    (tester) async {
      await usePhoneSurface(tester);
      final container = await createTestContainer();
      await pumpScreen(tester, container, const SettingsScreen());
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('settings-support')), findsNothing);
      expect(find.text('Support the developer'), findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets('a lapsed subscription stops counting as support', (
    tester,
  ) async {
    final container = await pumpSupport(
      tester,
      preferences: {SupporterNotifier.key: true},
      owned: {},
    );

    expect(container.read(supporterProvider), isFalse);
    expect(find.byKey(const ValueKey('support-buy')), findsOneWidget);
  });

  testWidgets('a live subscription keeps the thanks', (tester) async {
    final container = await pumpSupport(
      tester,
      owned: {SupportProducts.monthly},
    );

    expect(container.read(supporterProvider), isTrue);
    expect(find.text('Manage support'), findsOneWidget);
  });

  testWidgets('when the store cannot say, nothing changes', (tester) async {
    final container = await pumpSupport(
      tester,
      preferences: {SupporterNotifier.key: true},
      owned: null,
    );

    expect(container.read(supporterProvider), isTrue);
  });

  testWidgets('Restore always says what it found', (tester) async {
    await pumpSupport(tester);
    await _reveal(tester, find.byKey(const ValueKey('support-restore')));

    await tester.tap(find.byKey(const ValueKey('support-restore')));
    await tester.pumpAndSettle();
    expect(store.restores, 1);
    expect(find.text('No purchases to restore'), findsOneWidget);

    store.owned = {SupportProducts.lifetime};
    await tester.tap(find.byKey(const ValueKey('support-restore')));
    await tester.pumpAndSettle();
    expect(find.text('Your support has been restored ♥'), findsOneWidget);
  });

  testWidgets('a restored purchase is not thanked twice', (tester) async {
    final container = await pumpSupport(tester);

    store.deliver(SupportProducts.lifetime, PurchaseStatus.restored);
    await tester.pumpAndSettle();

    expect(container.read(supporterProvider), isTrue);
    expect(find.text('Thank you for supporting JaapMitra ♥'), findsNothing);
    expect(store.completed, [SupportProducts.lifetime]);
  });

  testWidgets('a pending purchase is not completed', (tester) async {
    await pumpSupport(tester);

    store.deliver(SupportProducts.weekly, PurchaseStatus.pending);
    await tester.pumpAndSettle();

    expect(find.text('Your purchase is waiting for approval'), findsOneWidget);
    expect(store.completed, isEmpty);
  });

  testWidgets(
    'the renewal terms name only this store',
    (tester) async {
      await pumpSupport(tester);
      await _reveal(tester, find.byKey(const ValueKey('support-restore')));

      final ios = defaultTargetPlatform == TargetPlatform.iOS;
      expect(
        find.textContaining(ios ? 'Apple ID' : 'Google Play account'),
        findsOneWidget,
      );
      expect(
        find.textContaining(ios ? 'Google Play' : 'Apple ID'),
        findsNothing,
      );
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.iOS,
      TargetPlatform.android,
    }),
  );

  testWidgets('Settings has the socials under Follow us', (tester) async {
    await usePhoneSurface(tester);
    final container = await createTestContainer();
    await pumpScreen(tester, container, const SettingsScreen());
    await tester.pumpAndSettle();

    final section = find.byKey(const ValueKey('settings-follow-us'));
    await tester.scrollUntilVisible(
      section,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('FOLLOW US'), findsOneWidget);
    for (final name in ['Instagram', 'Facebook', 'Website', 'Developer']) {
      expect(
        find.descendant(of: section, matching: find.text(name)),
        findsOneWidget,
        reason: name,
      );
    }
  });
}
