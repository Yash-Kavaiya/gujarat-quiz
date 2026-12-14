import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'backend.dart';

/// Store product ids. Create these in Play Console / App Store Connect with the same ids.
/// Keep in sync with PRODUCTS in functions/src/economy.ts.
class Products {
  static const coins = {500: 'coins_500', 1200: 'coins_1200', 3000: 'coins_3000', 8000: 'coins_8000', 20000: 'coins_20000'};
  static const hints5 = 'hints_5', hints15 = 'hints_15', freeze = 'streak_freeze';
  static const proMonthly = 'pro_monthly', proLifetime = 'pro_lifetime';
  static const subscriptions = {proMonthly};
  static Set<String> get all => {...coins.values, hints5, hints15, freeze, proMonthly, proLifetime};
}

/// Google Play / App Store billing. Purchases are verified and credited by the
/// `verifyPurchase` Cloud Function in server-economy mode; without the server they are
/// credited on the device via [onLocalGrant].
class PurchaseService extends ChangeNotifier {
  PurchaseService._();
  static final PurchaseService I = PurchaseService._();

  bool available = false;
  final products = <String, ProductDetails>{};
  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Called with a product id when a purchase succeeds and there is no server to credit it.
  void Function(String productId)? onLocalGrant;

  /// Human-readable status for the UI (snackbar).
  final message = ValueNotifier<String?>(null);

  Future<void> init() async {
    if (kIsWeb) return; // store billing isn't available on the web
    try {
      available = await InAppPurchase.instance.isAvailable();
      if (!available) return;
      _sub = InAppPurchase.instance.purchaseStream.listen(_onPurchases, onError: (e) => message.value = 'Store error: $e');
      final r = await InAppPurchase.instance.queryProductDetails(Products.all);
      for (final p in r.productDetails) {
        products[p.id] = p;
      }
      if (r.notFoundIDs.isNotEmpty) debugPrint('Store products not configured yet: ${r.notFoundIDs}');
      notifyListeners();
    } catch (e) {
      debugPrint('IAP init: $e');
      available = false;
    }
  }

  bool canBuy(String productId) => available && products.containsKey(productId);

  /// Localised store price, e.g. "₹99.00", if the product is configured.
  String? priceOf(String productId) => products[productId]?.price;

  /// Starts the store purchase flow. Returns false if the store can't sell this product.
  Future<bool> buy(String productId) async {
    final p = products[productId];
    if (!available || p == null) return false;
    final param = PurchaseParam(productDetails: p, applicationUserName: Backend.I.user?.uid);
    final consumable = !Products.subscriptions.contains(productId) && productId != Products.proLifetime;
    return consumable
        ? InAppPurchase.instance.buyConsumable(purchaseParam: param)
        : InAppPurchase.instance.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restore() => InAppPurchase.instance.restorePurchases(applicationUserName: Backend.I.user?.uid);

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      switch (p.status) {
        case PurchaseStatus.pending:
          message.value = 'Payment pending…';
        case PurchaseStatus.error:
          message.value = 'Payment failed: ${p.error?.message ?? 'unknown error'}';
        case PurchaseStatus.canceled:
          message.value = 'Payment cancelled';
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliver(p);
      }
      if (p.pendingCompletePurchase) {
        try {
          await InAppPurchase.instance.completePurchase(p);
        } catch (e) {
          debugPrint('completePurchase: $e');
        }
      }
    }
  }

  Future<void> _deliver(PurchaseDetails p) async {
    if (Backend.I.ready && Backend.I.serverEconomy) {
      try {
        final platform = defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
        final r = await Backend.I.call('verifyPurchase', {
          'platform': platform,
          'productId': p.productID,
          'token': p.verificationData.serverVerificationData,
        });
        message.value = r['duplicate'] == true ? 'Purchase restored ✓' : 'Purchase complete ✓';
      } on ServerError catch (e) {
        message.value = 'Couldn\'t verify purchase: ${e.message}. It will retry next launch.';
      }
    } else {
      onLocalGrant?.call(p.productID);
      message.value = 'Purchase complete ✓';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
