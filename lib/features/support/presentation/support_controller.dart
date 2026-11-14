import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/providers.dart';
import '../../../core/services/app_logger.dart';
import '../data/purchase_gateway.dart';
import '../data/support_products.dart';

final purchaseGatewayProvider = Provider<PurchaseGateway>(
  (ref) => StorePurchaseGateway(),
);

/// Whether the user has ever bought a support tier. It unlocks nothing; it
/// only changes the thanks on the Support screen and the row in Settings.
///
/// Kept on its own, in preferences, so Settings can show it without waking
/// the store.
final supporterProvider = NotifierProvider<SupporterNotifier, bool>(
  SupporterNotifier.new,
);

class SupporterNotifier extends Notifier<bool> {
  static const String key = 'support.supporter';

  @override
  bool build() => ref.watch(sharedPreferencesProvider).getBool(key) ?? false;

  Future<void> mark() => set(true);

  Future<void> set(bool supporter) async {
    if (state == supporter) return;
    state = supporter;
    await ref.read(sharedPreferencesProvider).setBool(key, supporter);
  }
}

/// What just happened, for a one-line message on screen.
enum SupportOutcome {
  none,
  thanks,
  pending,
  failed,
  restored,
  nothingToRestore,
}

@immutable
class SupportState {
  const SupportState({
    this.products = const {},
    this.loading = true,
    this.purchasingId,
    this.restoring = false,
    this.outcome = SupportOutcome.none,
    this.outcomeCount = 0,
  });

  final Map<String, ProductDetails> products;
  final bool loading;

  /// The product being bought; its button shows progress and every other
  /// purchase button waits, so a second tap cannot start another sale.
  final String? purchasingId;

  /// Restore is under way; its button waits.
  final bool restoring;

  final SupportOutcome outcome;

  /// Bumped with every outcome, so two of the same kind both show.
  final int outcomeCount;

  /// The tiers and tips the store actually offered; whatever it did not
  /// return is simply not shown.
  List<ProductDetails> get tiers => [
    for (final id in SupportProducts.tiers)
      if (products[id] != null) products[id]!,
  ];
  List<ProductDetails> get tips => [
    for (final id in SupportProducts.tips)
      if (products[id] != null) products[id]!,
  ];

  bool get hasTiers => tiers.isNotEmpty;
  bool get hasTips => tips.isNotEmpty;
  bool get available => hasTiers || hasTips;
  bool get purchasing => purchasingId != null;

  SupportState copyWith({
    Map<String, ProductDetails>? products,
    bool? loading,
    Object? purchasingId = _keep,
    bool? restoring,
    SupportOutcome? outcome,
    int? outcomeCount,
  }) => SupportState(
    products: products ?? this.products,
    loading: loading ?? this.loading,
    purchasingId: identical(purchasingId, _keep)
        ? this.purchasingId
        : purchasingId as String?,
    restoring: restoring ?? this.restoring,
    outcome: outcome ?? this.outcome,
    outcomeCount: outcomeCount ?? this.outcomeCount,
  );
}

const Object _keep = Object();

final supportProvider = NotifierProvider<SupportController, SupportState>(
  SupportController.new,
);

class SupportController extends Notifier<SupportState> {
  StreamSubscription<List<PurchaseDetails>>? _updates;

  PurchaseGateway get _gateway => ref.read(purchaseGatewayProvider);

  @override
  SupportState build() {
    // Listening from the start, not from when the screen opens: a purchase
    // approved later (Ask to Buy) or left unfinished arrives here.
    _updates = _gateway.updates.listen(
      _onUpdates,
      onError: (Object error, StackTrace stack) {
        AppLogger.e('Purchase stream failed', error, stack);
      },
    );
    ref.onDispose(() => _updates?.cancel());
    Future.microtask(() async {
      await loadProducts();
      await syncOwnership();
    });
    return const SupportState();
  }

  /// Asks the store for the products. Offline, not yet approved, or no paid
  /// apps agreement all come back empty, and the screen says so rather than
  /// quoting a price.
  Future<void> loadProducts() async {
    state = state.copyWith(loading: true);
    try {
      final available = await _gateway.isAvailable();
      final products = available
          ? await _gateway.products(SupportProducts.all.toSet())
          : const <String, ProductDetails>{};
      state = state.copyWith(products: products, loading: false);
    } on Object catch (error, stack) {
      AppLogger.e('Could not load support products', error, stack);
      state = state.copyWith(loading: false);
    }
  }

  /// Brings the supporter flag in line with what the store says is owned
  /// now, so a lapsed or refunded subscription drops out by itself. On
  /// Android this also acknowledges a purchase interrupted before it was
  /// completed, which Play would otherwise refund after three days.
  Future<Set<String>?> syncOwnership() async {
    final owned = await _gateway.ownedTiers();
    if (owned != null) {
      await ref.read(supporterProvider.notifier).set(owned.isNotEmpty);
    }
    return owned;
  }

  Future<void> buy(String id) async {
    final product = state.products[id];
    if (product == null || state.purchasing) return;
    state = state.copyWith(purchasingId: id);
    try {
      final started = await _gateway.buy(product);
      if (!started) state = state.copyWith(purchasingId: null);
    } on Object catch (error, stack) {
      AppLogger.e('Could not start purchase $id', error, stack);
      _say(SupportOutcome.failed);
    }
  }

  /// Restores, then says what came back, so the button never seems to do
  /// nothing.
  Future<void> restore() async {
    if (state.restoring) return;
    state = state.copyWith(restoring: true);
    try {
      await _gateway.restore();
      final owned = await syncOwnership();
      state = state.copyWith(restoring: false);
      _say(
        owned == null
            ? SupportOutcome.failed
            : owned.isEmpty
            ? SupportOutcome.nothingToRestore
            : SupportOutcome.restored,
      );
    } on Object catch (error, stack) {
      AppLogger.e('Could not restore purchases', error, stack);
      state = state.copyWith(restoring: false);
      _say(SupportOutcome.failed);
    }
  }

  Future<void> _onUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _say(SupportOutcome.pending);
        case PurchaseStatus.error:
          AppLogger.e('Purchase failed', purchase.error);
          _say(SupportOutcome.failed);
        case PurchaseStatus.canceled:
          state = state.copyWith(purchasingId: null);
        case PurchaseStatus.purchased:
          if (SupportProducts.isTier(purchase.productID)) {
            await ref.read(supporterProvider.notifier).mark();
          }
          _say(SupportOutcome.thanks);
        case PurchaseStatus.restored:
          // Restore says what it found once, when it is done.
          if (SupportProducts.isTier(purchase.productID)) {
            await ref.read(supporterProvider.notifier).mark();
          }
      }
      // A pending purchase cannot be completed until it is paid for.
      if (purchase.pendingCompletePurchase &&
          purchase.status != PurchaseStatus.pending) {
        try {
          await _gateway.complete(purchase);
        } on Object catch (error, stack) {
          AppLogger.e('Could not complete purchase', error, stack);
        }
      }
    }
  }

  void _say(SupportOutcome outcome) {
    state = state.copyWith(
      purchasingId: null,
      outcome: outcome,
      outcomeCount: state.outcomeCount + 1,
    );
  }
}
