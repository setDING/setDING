/// The tip jar on StoreKit and Google Play Billing (ADR-0075), through the
/// `in_app_purchase` plugin.
library;

import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

import '../util/log.dart';
import 'tip_jar.dart';

const _log = Log('tips');

/// [TipStore] on the platform's store. Listens to the purchases from the
/// start, so a purchase a previous run left open is finished too: every
/// transaction is finished, none is restored (tips are consumable).
class InAppTipStore implements TipStore {
  InAppTipStore([InAppPurchase? store])
    : _store = store ?? InAppPurchase.instance {
    _subscription = _store.purchaseStream.listen(
      (purchases) => unawaited(_handle(purchases)),
      onError: (Object e) => _log.warning('Purchase stream failed', e),
    );
  }

  final InAppPurchase _store;
  late final StreamSubscription<List<PurchaseDetails>> _subscription;
  final _outcomes = StreamController<TipOutcome>.broadcast();
  final _details = <String, ProductDetails>{};

  @override
  Stream<TipOutcome> get outcomes => _outcomes.stream;

  @override
  Future<List<TipProduct>> products() async {
    if (!await _store.isAvailable()) {
      throw const TipStoreUnavailable('store not available');
    }
    final response = await _store.queryProductDetails(tipProductIds.toSet());
    if (response.productDetails.isEmpty) {
      throw TipStoreUnavailable(
        response.error?.message ??
            'no tips: ${response.notFoundIDs.join(', ')}',
      );
    }
    for (final details in response.productDetails) {
      _details[details.id] = details;
    }
    return [
      for (final details in response.productDetails)
        TipProduct(
          id: details.id,
          price: details.price,
          rawPrice: details.rawPrice,
        ),
    ];
  }

  @override
  Future<void> buy(String id) async {
    final details = _details[id];
    if (details == null) throw StateError('$id: products() first');
    try {
      // autoConsume: on Google Play the tip can be given again at once.
      final started = await _store.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: details),
      );
      if (!started) _outcomes.add(TipOutcome.failed);
    } catch (e) {
      _log.warning('Tip $id not started', e);
      _outcomes.add(TipOutcome.failed);
    }
  }

  Future<void> _handle(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      final outcome = switch (purchase.status) {
        PurchaseStatus.pending => TipOutcome.pending,
        PurchaseStatus.purchased ||
        PurchaseStatus.restored => TipOutcome.thanked,
        PurchaseStatus.error => TipOutcome.failed,
        PurchaseStatus.canceled => TipOutcome.canceled,
      };
      if (outcome == TipOutcome.failed) {
        _log.warning('Tip ${purchase.productID} failed: ${purchase.error}');
      }
      if (purchase.pendingCompletePurchase) {
        try {
          await _store.completePurchase(purchase);
        } catch (e) {
          // The store hands it over again at the next start.
          _log.warning('Tip ${purchase.productID} not finished', e);
        }
      }
      _outcomes.add(outcome);
    }
  }

  /// Stops listening; for tests.
  Future<void> dispose() async {
    await _subscription.cancel();
    await _outcomes.close();
  }
}
