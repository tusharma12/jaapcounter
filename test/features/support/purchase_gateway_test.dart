import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:japmala/features/support/data/purchase_gateway.dart';
import 'package:japmala/features/support/data/support_products.dart';

/// A Play subscription with a base plan and, when [withTrial], a trial offer.
List<GooglePlayProductDetails> _subscription({
  required bool withTrial,
  bool trialFirst = false,
}) {
  SubscriptionOfferDetailsWrapper offer(String? id, String price) =>
      SubscriptionOfferDetailsWrapper(
        basePlanId: 'weekly',
        offerId: id,
        offerTags: const [],
        offerIdToken: 'token-${id ?? 'base'}',
        pricingPhases: [
          PricingPhaseWrapper(
            billingCycleCount: 0,
            billingPeriod: 'P1W',
            formattedPrice: price,
            priceAmountMicros: 1990000,
            priceCurrencyCode: 'USD',
            recurrenceMode: RecurrenceMode.infiniteRecurring,
          ),
        ],
      );
  final base = offer(null, r'$1.99');
  final trial = offer('free-week', 'Free');
  return GooglePlayProductDetails.fromProductDetails(
    ProductDetailsWrapper(
      description: '',
      name: 'Supporter',
      productId: SupportProducts.weekly,
      productType: ProductType.subs,
      title: 'Supporter',
      subscriptionOfferDetails: [
        if (withTrial && trialFirst) trial,
        base,
        if (withTrial && !trialFirst) trial,
      ],
    ),
  );
}

void main() {
  test('a Play offer never replaces the base plan', () {
    for (final trialFirst in [false, true]) {
      final products = _subscription(withTrial: true, trialFirst: trialFirst);
      expect(products, hasLength(2), reason: 'one per offer');

      final picked = StorePurchaseGateway.byIdPreferringBasePlans(products);

      expect(picked, hasLength(1));
      expect(
        picked[SupportProducts.weekly]!.price,
        r'$1.99',
        reason: 'base plan, with the trial ${trialFirst ? 'first' : 'last'}',
      );
    }
  });

  test('a subscription with one plan is kept as it is', () {
    final picked = StorePurchaseGateway.byIdPreferringBasePlans(
      _subscription(withTrial: false),
    );
    expect(picked[SupportProducts.weekly]!.price, r'$1.99');
  });
}
