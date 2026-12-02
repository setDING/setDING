import 'dart:async';

import 'package:setding/tips/tip_jar.dart';

/// A [TipStore] without a store, for tests and screenshots (ADR-0075).
class FakeTipStore implements TipStore {
  FakeTipStore({this.available = true, this.reply});

  /// False: [products] fails like an unreachable store.
  final bool available;

  /// What the store answers to [buy]; null: nothing yet, see [answer].
  final TipOutcome? reply;

  /// The tips paid with [buy].
  final bought = <String>[];

  final _outcomes = StreamController<TipOutcome>.broadcast();

  @override
  Stream<TipOutcome> get outcomes => _outcomes.stream;

  @override
  Future<List<TipProduct>> products() async {
    if (!available) throw const TipStoreUnavailable('offline');
    // Out of order: the tip jar shows them by price.
    return const [
      TipProduct(id: 'app.setding.tip.large', price: 'CHF 12.00', rawPrice: 12),
      TipProduct(id: 'app.setding.tip.small', price: 'CHF 3.00', rawPrice: 3),
      TipProduct(id: 'app.setding.tip.medium', price: 'CHF 6.00', rawPrice: 6),
    ];
  }

  @override
  Future<void> buy(String id) async {
    bought.add(id);
    if (reply != null) answer(reply!);
  }

  /// The store reports [outcome].
  void answer(TipOutcome outcome) => _outcomes.add(outcome);
}
