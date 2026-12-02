// The tip jar (ADR-0075, #1394): a section in Storage & info, only in
// installs from a store, a dialog with the store's prices, a thank-you.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/platform/install_source.dart';
import 'package:setding/tips/in_app_tip_store.dart';
import 'package:setding/tips/tip_jar.dart';
import 'package:setding/ui/settings/tip_jar.dart';
import 'package:setding/ui/settings_screen.dart';

import 'fake_tip_store.dart';
import 'test_app.dart';

void main() {
  Future<TestApp> open(WidgetTester tester, TipStore? store) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: const SettingsScreen(),
        extra: [tipStoreProvider.overrideWithValue(store)],
      ),
    );
    await tester.pumpAndSettle();
    await openSettingsCategory(tester, SettingsCategory.about);
    return app;
  }

  Future<void> openTipJar(WidgetTester tester) async {
    final entry = find.byKey(const Key('tip-jar'));
    await tester.ensureVisible(entry);
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
  }

  testWidgets('no tip jar without a store', (tester) async {
    final app = await open(tester, null);
    expect(find.byKey(const Key('tip-jar')), findsNothing);
    expect(find.text('Support setDING'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the tips with the prices of the store, smallest first; a '
      'paid tip is thanked', (tester) async {
    final store = FakeTipStore(reply: TipOutcome.thanked);
    final app = await open(tester, store);
    expect(find.text('Support setDING'), findsOneWidget);
    await openTipJar(tester);

    final tiles = find.byWidgetPredicate(
      (w) => w is ListTile && '${w.key}'.contains('app.setding.tip.'),
    );
    expect(tiles.evaluate().map((e) => '${e.widget.key}').toList(), [
      "[<'tip-app.setding.tip.small'>]",
      "[<'tip-app.setding.tip.medium'>]",
      "[<'tip-app.setding.tip.large'>]",
    ]);
    expect(find.text('CHF 6.00'), findsOneWidget);
    expect(find.text('Medium tip'), findsOneWidget);

    await tester.tap(find.text('Medium tip'));
    await tester.pumpAndSettle();
    expect(store.bought, ['app.setding.tip.medium']);
    expect(find.byType(TipJarDialog), findsNothing);
    expect(find.text('Thank you for your tip!'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a cancelled tip keeps the dialog open', (tester) async {
    final store = FakeTipStore();
    final app = await open(tester, store);
    await openTipJar(tester);
    await tester.tap(find.text('Small tip'));
    await tester.pump();
    // While the store has it, no second tip.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Large tip'));
    await tester.pump();
    expect(store.bought, ['app.setding.tip.small']);

    store.answer(TipOutcome.canceled);
    await tester.pumpAndSettle();
    expect(find.byType(TipJarDialog), findsOneWidget);
    expect(find.text('CHF 3.00'), findsOneWidget);
    await tester.tap(find.text('Large tip'));
    await tester.pump();
    expect(store.bought, ['app.setding.tip.small', 'app.setding.tip.large']);
    await app.dispose(tester);
  });

  for (final (outcome, message) in [
    (TipOutcome.pending, 'Your tip is waiting for approval.'),
    (TipOutcome.failed, 'The tip did not go through. Nothing was charged.'),
  ]) {
    testWidgets('a ${outcome.name} tip closes with a message', (tester) async {
      final app = await open(tester, FakeTipStore(reply: outcome));
      await openTipJar(tester);
      await tester.tap(find.text('Small tip'));
      await tester.pumpAndSettle();
      expect(find.byType(TipJarDialog), findsNothing);
      expect(find.text(message), findsOneWidget);
      await app.dispose(tester);
    });
  }

  testWidgets('an unreachable store', (tester) async {
    final app = await open(tester, FakeTipStore(available: false));
    await openTipJar(tester);
    expect(find.byKey(const Key('tip-jar-unavailable')), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(TipJarDialog), findsNothing);
    await app.dispose(tester);
  });

  group('InAppTipStore', () {
    late _FakeInAppPurchase iap;
    late InAppTipStore store;
    setUp(() {
      iap = _FakeInAppPurchase();
      store = InAppTipStore(iap);
    });
    tearDown(() async {
      await store.dispose();
      await iap.purchases.close();
    });

    test('the tips of the store; none or no store is unavailable', () async {
      expect((await store.products()).map((t) => t.price), [
        'CHF 12.00',
        'CHF 3.00',
        'CHF 6.00',
      ]);
      iap.products = [];
      expect(store.products(), throwsA(isA<TipStoreUnavailable>()));
      iap.available = false;
      expect(store.products(), throwsA(isA<TipStoreUnavailable>()));
    });

    test('buys the tip as a consumable', () async {
      await store.products();
      await store.buy('app.setding.tip.large');
      expect(iap.bought, ['app.setding.tip.large']);
      iap.starts = false;
      final outcome = store.outcomes.first;
      await store.buy('app.setding.tip.small');
      expect(await outcome, TipOutcome.failed);
    });

    test('finishes every transaction and reports its outcome', () async {
      final outcomes = <TipOutcome>[];
      store.outcomes.listen(outcomes.add);
      PurchaseDetails purchase(PurchaseStatus status, {bool open = true}) =>
          PurchaseDetails(
            productID: 'app.setding.tip.small',
            verificationData: PurchaseVerificationData(
              localVerificationData: '',
              serverVerificationData: '',
              source: 'test',
            ),
            transactionDate: null,
            status: status,
          )..pendingCompletePurchase = open;
      final list = [
        purchase(PurchaseStatus.pending, open: false),
        purchase(PurchaseStatus.purchased),
        purchase(PurchaseStatus.restored),
        purchase(PurchaseStatus.error),
        purchase(PurchaseStatus.canceled),
      ];
      iap.purchases.add(list);
      await pumpEventQueue();
      expect(outcomes, [
        TipOutcome.pending,
        TipOutcome.thanked,
        TipOutcome.thanked,
        TipOutcome.failed,
        TipOutcome.canceled,
      ]);
      expect(iap.completed, list.sublist(1));
    });
  });

  group('detectAppleInstall', () {
    const channel = MethodChannel('app.setding/install_source');

    Future<bool> detect(Object? installer, {bool releaseMode = true}) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            expect(call.method, 'installer');
            if (installer is Exception) throw installer;
            return installer;
          });
      try {
        return await detectAppleInstall(
          channel: channel,
          releaseMode: releaseMode,
        );
      } finally {
        debugDefaultTargetPlatformOverride = null;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      }
    }

    test('the App Store, TestFlight and App Review; not a debug build or '
        'an error', () async {
      expect(await detect('appStore'), isTrue);
      // TestFlight and App Review: the reviewer must find the tip jar.
      expect(await detect('sandbox'), isTrue);
      expect(await detect('sandbox', releaseMode: false), isFalse);
      expect(await detect(null), isFalse);
      expect(await detect(PlatformException(code: 'x')), isFalse);
    });

    test('not on other platforms', () async {
      expect(
        await detectAppleInstall(channel: channel, releaseMode: true),
        isFalse,
      );
    });
  });
}

class _FakeInAppPurchase implements InAppPurchase {
  // Closed in tearDown.
  // ignore: close_sinks
  final purchases = StreamController<List<PurchaseDetails>>();
  var available = true;
  var starts = true;
  final bought = <String>[];
  final completed = <PurchaseDetails>[];
  var products = [
    for (final (id, price) in [
      ('app.setding.tip.large', 12.0),
      ('app.setding.tip.small', 3.0),
      ('app.setding.tip.medium', 6.0),
    ])
      ProductDetails(
        id: id,
        title: id,
        description: '',
        price: 'CHF ${price.toStringAsFixed(2)}',
        rawPrice: price,
        currencyCode: 'CHF',
      ),
  ];

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => purchases.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          for (final p in products)
            if (ids.contains(p.id)) p,
        ],
        notFoundIDs: [],
      );

  @override
  Future<bool> buyConsumable({
    required PurchaseParam purchaseParam,
    bool autoConsume = true,
  }) async {
    expect(autoConsume, isTrue);
    bought.add(purchaseParam.productDetails.id);
    return starts;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
