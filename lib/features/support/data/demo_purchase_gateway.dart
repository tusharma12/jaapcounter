import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import 'purchase_gateway.dart';
import 'support_products.dart';

/// Debug builds only, with `--dart-define=SUPPORT_DEMO=true`: a store that
/// lists the products at their launch prices and never charges, so the
/// Support screen can be seen and photographed (App Review needs a
/// screenshot of it) without real products loading.
const bool supportDemo = bool.fromEnvironment('SUPPORT_DEMO');

class DemoPurchaseGateway implements PurchaseGateway {
  final _updates = StreamController<List<PurchaseDetails>>.broadcast();

  static const _prices = {
    SupportProducts.weekly: r'$1.99',
    SupportProducts.monthly: r'$7.99',
    SupportProducts.lifetime: r'$38.99',
    SupportProducts.tipCoffee: r'$1.99',
    SupportProducts.tipGift: r'$4.99',
    SupportProducts.tipGenerous: r'$8.99',
  };

  @override
  Stream<List<PurchaseDetails>> get updates => _updates.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<Map<String, ProductDetails>> products(Set<String> ids) async => {
    for (final MapEntry(key: id, value: price) in _prices.entries)
      if (ids.contains(id))
        id: ProductDetails(
          id: id,
          title: id,
          description: id,
          price: price,
          rawPrice: double.parse(price.substring(1)),
          currencyCode: 'USD',
        ),
  };

  @override
  Future<bool> buy(ProductDetails product) async => false;

  @override
  Future<void> restore() async {}

  @override
  Future<void> complete(PurchaseDetails purchase) async {}

  @override
  Future<Set<String>?> ownedTiers() async => const {};
}
