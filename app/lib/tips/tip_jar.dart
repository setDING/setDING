/// The voluntary tip jar (ADR-0075): consumable in-app purchases in installs
/// from the App Store and Google Play. A tip unlocks nothing.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The product IDs of the tips, the same in App Store Connect and the Play
/// Console. Their prices come from the store.
const tipProductIds = [
  'app.setding.tip.small',
  'app.setding.tip.medium',
  'app.setding.tip.large',
];

/// A tip as the store offers it.
class TipProduct {
  const TipProduct({
    required this.id,
    required this.price,
    required this.rawPrice,
  });

  /// One of [tipProductIds].
  final String id;

  /// The price as the store formats it for the person, e.g. `CHF 3.00`.
  final String price;

  /// The price as a number, to order the tips.
  final double rawPrice;
}

/// What became of a tip.
enum TipOutcome {
  /// Paid and finished: thank the person.
  thanked,

  /// Waiting for an approval (Ask to Buy, a slow payment method).
  pending,

  /// Failed; nothing was charged.
  failed,

  /// The person cancelled it.
  canceled,
}

/// The tip jar could not reach the store, or the store offers no tips.
class TipStoreUnavailable implements Exception {
  const TipStoreUnavailable([this.reason = '']);

  final String reason;

  @override
  String toString() => 'TipStoreUnavailable: $reason';
}

/// The store behind the tip jar; a fake in tests.
abstract class TipStore {
  /// The tips with their prices; throws [TipStoreUnavailable] when there
  /// are none.
  Future<List<TipProduct>> products();

  /// Starts paying the tip [id], one of [products]; the result arrives in
  /// [outcomes].
  Future<void> buy(String id);

  /// The results of the purchases, also of ones a previous run left open.
  Stream<TipOutcome> get outcomes;
}

/// The tip jar's store; null where no tips are offered: everywhere but
/// installs from the App Store and Google Play (ADR-0075). Set in `main`.
final tipStoreProvider = Provider<TipStore?>((ref) => null);

/// The tips of the store, the smallest first, loaded when the tip jar
/// opens.
final tipProductsProvider = FutureProvider.autoDispose<List<TipProduct>>((
  ref,
) async {
  final store = ref.watch(tipStoreProvider);
  if (store == null) throw const TipStoreUnavailable('no store');
  return [...await store.products()]
    ..sort((a, b) => a.rawPrice.compareTo(b.rawPrice));
});
