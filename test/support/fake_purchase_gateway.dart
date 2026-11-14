import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:japmala/features/support/data/purchase_gateway.dart';
import 'package:japmala/features/support/data/support_products.dart';

ProductDetails _product(String id, String price) => ProductDetails(
  id: id,
  title: id,
  description: id,
  price: price,
  rawPrice: 1,
  currencyCode: 'USD',
);

class FakePurchaseGateway implements PurchaseGateway {
  FakePurchaseGateway({this.stocked = true});

  final bool stocked;
  final _updates = StreamController<List<PurchaseDetails>>.broadcast();
  final bought = <String>[];

  /// What the store says is owned now; null when it cannot say.
  Set<String>? owned = {};
  int restores = 0;
  final completed = <String>[];
  int loads = 0;

  @override
  Stream<List<PurchaseDetails>> get updates => _updates.stream;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<Map<String, ProductDetails>> products(Set<String> ids) async {
    loads++;
    if (!stocked) return {};
    const prices = {
      SupportProducts.weekly: r'$1.99',
      SupportProducts.monthly: r'$7.99',
      SupportProducts.lifetime: r'$38.99',
      SupportProducts.tipCoffee: r'$1.99',
      SupportProducts.tipGift: r'$4.99',
      SupportProducts.tipGenerous: r'$8.99',
    };
    return {for (final e in prices.entries) e.key: _product(e.key, e.value)};
  }

  @override
  Future<bool> buy(ProductDetails product) async {
    bought.add(product.id);
    return true;
  }

  @override
  Future<void> restore() async => restores++;

  @override
  Future<Set<String>?> ownedTiers() async => owned;

  @override
  Future<void> complete(PurchaseDetails purchase) async =>
      completed.add(purchase.productID);

  void deliver(String id, PurchaseStatus status) {
    _updates.add([
      PurchaseDetails(
        productID: id,
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: '',
          source: 'test',
        ),
        transactionDate: null,
        status: status,
      )..pendingCompletePurchase = true,
    ]);
  }
}
