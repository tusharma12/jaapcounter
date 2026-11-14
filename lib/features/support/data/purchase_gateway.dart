import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_storekit/store_kit_2_wrappers.dart';

import '../../../core/services/app_logger.dart';
import 'support_products.dart';

/// The store, as far as Support needs it. A thin seam over the platform's
/// billing so the controller can be tested without one.
abstract class PurchaseGateway {
  /// Every purchase update: bought, restored, pending, failed or cancelled.
  Stream<List<PurchaseDetails>> get updates;

  /// Whether the store can be used at all on this device.
  Future<bool> isAvailable();

  /// The products the store knows about, by id. Missing ones are left out.
  Future<Map<String, ProductDetails>> products(Set<String> ids);

  /// Starts a purchase. A tip is consumable; a tier is not. The result only
  /// says whether the store sheet opened; the outcome arrives on [updates].
  Future<bool> buy(ProductDetails product);

  /// Asks the store to send back what was bought before, on [updates].
  Future<void> restore();

  Future<void> complete(PurchaseDetails purchase);

  /// The support tiers the user owns right now, read without any prompt and
  /// without anything arriving on [updates]: a lapsed subscription is not in
  /// it. Purchases left unacknowledged are acknowledged on the way. Null when
  /// the store could not say.
  Future<Set<String>?> ownedTiers();
}

/// The real store: StoreKit 2 on iOS, Play Billing on Android.
class StorePurchaseGateway implements PurchaseGateway {
  InAppPurchase get _store => InAppPurchase.instance;

  @override
  Stream<List<PurchaseDetails>> get updates =>
      _store.purchaseStream.map((purchases) {
        for (final purchase in purchases) {
          // Play reports a purchase still awaiting payment as restored when
          // purchases are restored; it is pending, and is not owned yet.
          if (purchase is GooglePlayPurchaseDetails &&
              purchase.billingClientPurchase.purchaseState ==
                  PurchaseStateWrapper.pending) {
            purchase.status = PurchaseStatus.pending;
          }
        }
        return purchases;
      });

  @override
  Future<bool> isAvailable() => _store.isAvailable();

  @override
  Future<Map<String, ProductDetails>> products(Set<String> ids) async {
    final response = await _store.queryProductDetails(ids);
    if (response.error != null) {
      AppLogger.e('Could not load support products', response.error);
    }
    return byIdPreferringBasePlans(response.productDetails);
  }

  /// Play lists a subscription once per offer (a trial, a discount). The base
  /// plan is what the screen describes and sells, so an offer never replaces
  /// it, whatever order they come in.
  @visibleForTesting
  static Map<String, ProductDetails> byIdPreferringBasePlans(
    List<ProductDetails> products,
  ) {
    final byId = <String, ProductDetails>{};
    for (final product in products) {
      final existing = byId[product.id];
      if (existing != null &&
          (_isBasePlan(existing) || !_isBasePlan(product))) {
        continue;
      }
      byId[product.id] = product;
    }
    return byId;
  }

  static bool _isBasePlan(ProductDetails product) {
    if (product is! GooglePlayProductDetails) return true;
    final index = product.subscriptionIndex;
    final offers = product.productDetails.subscriptionOfferDetails;
    if (index == null || offers == null) return true;
    return offers[index].offerId == null;
  }

  @override
  Future<bool> buy(ProductDetails product) {
    final param = PurchaseParam(productDetails: product);
    return SupportProducts.isTip(product.id)
        ? _store.buyConsumable(purchaseParam: param)
        : _store.buyNonConsumable(purchaseParam: param);
  }

  @override
  Future<void> restore() => _store.restorePurchases();

  @override
  Future<void> complete(PurchaseDetails purchase) =>
      _store.completePurchase(purchase);

  @override
  Future<Set<String>?> ownedTiers() async {
    try {
      switch (defaultTargetPlatform) {
        case TargetPlatform.iOS:
          // The latest transaction for each product the user is entitled to
          // now; expired and refunded ones are not in it.
          final entitlements = await SK2Transaction.currentEntitlements();
          return {
            for (final t in entitlements)
              if (SupportProducts.isTier(t.productId)) t.productId,
          };
        case TargetPlatform.android:
          final addition = _store
              .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();
          final response = await addition.queryPastPurchases();
          if (response.error != null) {
            AppLogger.e('Could not read past purchases', response.error);
            return null;
          }
          final owned = <String>{};
          for (final purchase in response.pastPurchases) {
            if (purchase.billingClientPurchase.purchaseState !=
                PurchaseStateWrapper.purchased) {
              continue;
            }
            // Play refunds a purchase not acknowledged within three days, so
            // one interrupted before it was completed is completed now.
            if (purchase.pendingCompletePurchase) {
              await _store.completePurchase(purchase);
            }
            if (SupportProducts.isTier(purchase.productID)) {
              owned.add(purchase.productID);
            }
          }
          return owned;
        default:
          return null;
      }
    } on Object catch (error, stack) {
      AppLogger.e('Could not read owned purchases', error, stack);
      return null;
    }
  }
}
