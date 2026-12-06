import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/account_cleanup.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/outbox.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/auth_providers.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_controller.dart';
import 'package:setding/ui/account/account_switcher.dart';
import 'package:setding/ui/account/sign_in_screen.dart';
import 'package:setding/ui/overview/overview_screen.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// The account switch on the overview, the account list and removing an
/// account from a shared device (ADR-0078, #1591).
void main() {
  final switcher = find.byKey(const Key('account-switcher'));

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

  /// Runs [work] to the end: the sync needs real time, the widgets' stream
  /// queries the fake time of the test (as `syncNow` of the sync tests).
  Future<void> drive(WidgetTester tester, Future<void> Function() work) async {
    var done = false;
    unawaited(work().whenComplete(() => done = true));
    for (var i = 0; i < 500 && !done; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    expect(done, isTrue, reason: 'did not finish');
    await tester.pumpAndSettle();
  }

  /// Lets work a tap started run that needs real time (a sync).
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  /// A device Ann (band Rock) and Bob (band Jazz) share; Ann is signed in.
  /// With [bobPending], Bob has a song that is not sent yet.
  Future<TestApp> sharedDevice(
    WidgetTester tester, {
    bool bobPending = false,
    bool settings = false,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'}, user: _bob);
    app.backend
      ..addBand('b1', 'Rock', admin: _ann)
      ..addBand('b2', 'Jazz', admin: _bob)
      ..remembered.add(_ann);
    await tester.pumpWidget(
      app.build(home: settings ? const SettingsScreen() : null),
    );
    await tester.pumpAndSettle();
    final container = containerOf(tester);
    final sync = container.read(syncControllerProvider.notifier);
    // Each account has loaded its bands once.
    await drive(tester, sync.syncNow);
    if (bobPending) {
      await SongRepository(
        app.db,
        app.storage,
        libraryId: 'org-b2',
      ).createSong(id: 'bobs-song', source: '{title: By Bob}');
    }
    await drive(
      tester,
      () => container.read(authProvider.notifier).switchAccount('ann'),
    );
    await drive(tester, sync.syncNow);
    if (settings) await openSettingsCategory(tester, SettingsCategory.account);
    return app;
  }

  group('account switch on the overview', () {
    testWidgets('shows who is signed in and lists the remembered accounts '
        'with their bands', (tester) async {
      final app = await sharedDevice(tester, bobPending: true);
      expect(
        find.descendant(of: switcher, matching: find.text('Ann')),
        findsOneWidget,
      );

      await tester.tap(switcher);
      await tester.pumpAndSettle();
      final bob = find.byKey(const Key('account-switch-bob'));
      expect(
        find.descendant(of: bob, matching: find.text('Bob')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bob, matching: find.text('Jazz')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: bob, matching: find.text('Changes not sent yet')),
        findsOneWidget,
      );
      expect(find.text('Rock'), findsWidgets);
      expect(find.byKey(const Key('account-pending-ann')), findsNothing);
      expect(find.text('Add account'), findsOneWidget);
      expect(find.text('Manage accounts'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('choosing an account switches without a password and stays '
        'on the overview', (tester) async {
      final app = await sharedDevice(tester);
      await tester.tap(switcher);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-switch-bob')));
      await settle(tester);

      expect(app.backend.user?.id, 'bob');
      expect(find.byType(OverviewScreen), findsOneWidget);
      expect(find.text('Signed in as Bob'), findsOneWidget);
      expect(
        find.descendant(of: switcher, matching: find.text('Bob')),
        findsOneWidget,
      );
      expect(app.backend.rememberedAccounts.map((a) => a.id), ['ann']);
      await app.dispose(tester);
    });

    testWidgets('switches also without a network', (tester) async {
      final app = await sharedDevice(tester);
      app.backend.failWith = BackendErrorKind.network;
      await tester.tap(switcher);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-switch-bob')));
      await settle(tester);
      expect(containerOf(tester).read(authProvider)?.id, 'bob');
      app.backend.failWith = null;
      await app.dispose(tester);
    });

    testWidgets('adding an account says that everybody on the device can '
        'switch to it', (tester) async {
      final app = await sharedDevice(tester);
      await tester.tap(switcher);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-switcher-add')));
      await tester.pumpAndSettle();

      expect(find.byType(SignInScreen), findsOneWidget);
      expect(
        find.textContaining('Ann is already signed in on this device'),
        findsOneWidget,
      );
      expect(find.textContaining('without a password'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('the first sign-in shows no such notice', (tester) async {
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(app.build(home: const SignInScreen()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('account-add-notice')), findsNothing);
      await app.dispose(tester);
    });

    testWidgets('manage accounts opens the account settings', (tester) async {
      final app = await sharedDevice(tester);
      await tester.tap(switcher);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('account-switcher-manage')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('account-remembered-bob')), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('a phone shows the icon only', (tester) async {
      tester.view.physicalSize = const Size(400, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final app = await TestApp.create(prefs: {'language': 'en'}, user: _ann);
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(switcher, findsOneWidget);
      expect(
        find.descendant(of: switcher, matching: find.text('Ann')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await app.dispose(tester);
    });

    testWidgets('hidden while nobody is signed in', (tester) async {
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      expect(find.byType(AccountSwitcher), findsOneWidget);
      expect(switcher, findsNothing);
      await app.dispose(tester);
    });

    testWidgets('hidden in the web client, which remembers one account', (
      tester,
    ) async {
      useTabletSize(tester);
      final app = await TestApp.create(
        prefs: {'language': 'en'},
        user: _ann,
        web: true,
      );
      await tester.pumpWidget(app.build(home: const OverviewScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(AccountSwitcher), findsOneWidget);
      expect(switcher, findsNothing);
      await app.dispose(tester);
    });
  });

  group('accounts in the settings', () {
    final confirm = find.byKey(const Key('account-remove-confirm'));
    final sendFirst = find.byKey(const Key('account-remove-send-first'));
    final deletePersonal = find.byKey(
      const Key('account-remove-delete-personal'),
    );

    testWidgets('lists the remembered accounts; a tap switches', (
      tester,
    ) async {
      final app = await sharedDevice(tester, settings: true);
      final bob = find.byKey(const Key('account-remembered-bob'));
      await tester.ensureVisible(bob);
      await tester.pumpAndSettle();
      expect(find.text('Other accounts on this device'), findsOneWidget);
      expect(
        find.descendant(of: bob, matching: find.text('Jazz')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('account-add')), findsOneWidget);

      await tester.tap(bob);
      await settle(tester);
      expect(app.backend.user?.id, 'bob');
      expect(find.byKey(const Key('account-remembered-ann')), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('removing the signed-in account asks, offers no sending '
        'without changes, and signs in the next one', (tester) async {
      final app = await sharedDevice(tester, settings: true);
      await tester.tap(find.byKey(const Key('account-sign-out')));
      await tester.pumpAndSettle();
      expect(find.text('Remove Ann from this device?'), findsOneWidget);
      expect(sendFirst, findsNothing);
      expect(tester.widget<CheckboxListTile>(deletePersonal).value, isFalse);

      await tester.tap(confirm);
      await settle(tester);
      expect(app.backend.user?.id, 'bob');
      expect(app.backend.rememberedAccounts, isEmpty);
      expect(find.text('Ann was removed from this device.'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('an account with changes sends them first; if that fails it '
        'stays and the dialog says why', (tester) async {
      final app = await sharedDevice(tester, bobPending: true, settings: true);
      final remove = find.byKey(const Key('account-remove-bob'));
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(tester.widget<CheckboxListTile>(sendFirst).value, isTrue);

      app.backend.failWith = BackendErrorKind.network;
      await tester.tap(confirm);
      await settle(tester);
      expect(
        find.textContaining('the account was not removed'),
        findsOneWidget,
      );
      expect(app.backend.rememberedAccounts.map((a) => a.id), ['bob']);
      expect(app.backend.user?.id, 'ann', reason: 'back as Ann');
      expect(await hasPendingChanges(app.db, 'bob'), isTrue);

      app.backend.failWith = null;
      await tester.tap(confirm);
      await settle(tester);
      expect(app.backend.songs.keys, contains('bobs-song'));
      expect(app.backend.rememberedAccounts, isEmpty);
      expect(app.backend.user?.id, 'ann');
      expect(containerOf(tester).read(authProvider)?.id, 'ann');
      expect(find.text('Bob was removed from this device.'), findsOneWidget);
      await app.dispose(tester);
    });

    testWidgets('without sending first, the account goes and its changes '
        'stay on the device', (tester) async {
      final app = await sharedDevice(tester, bobPending: true, settings: true);
      final remove = find.byKey(const Key('account-remove-bob'));
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(sendFirst);
      await tester.pump();
      await tester.tap(confirm);
      await settle(tester);
      expect(app.backend.rememberedAccounts, isEmpty);
      expect(app.backend.songs.keys, isNot(contains('bobs-song')));
      expect(await hasPendingChanges(app.db, 'bob'), isTrue);
      await app.dispose(tester);
    });

    testWidgets('deletes the adjustments of the person on request, not '
        'those of the others', (tester) async {
      final app = await sharedDevice(tester, settings: true);
      {
        final song = await SongRepository(
          app.db,
          app.storage,
          libraryId: 'org-b1',
        ).createSong(source: '{title: Shared}');
        for (final owner in ['ann', 'bob']) {
          await app.db
              .into(app.db.personalOverlays)
              .insert(
                PersonalOverlaysCompanion.insert(
                  songId: song,
                  ownerId: Value(owner),
                  transpose: const Value(2),
                ),
              );
        }
      }
      final remove = find.byKey(const Key('account-remove-bob'));
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(deletePersonal);
      await tester.pump();
      await tester.tap(confirm);
      await settle(tester);

      final owners = [
        for (final o in await app.db.select(app.db.personalOverlays).get())
          o.ownerId,
      ];
      expect(owners, ['ann']);
      expect(app.backend.rememberedAccounts, isEmpty);
      await app.dispose(tester);
    });
  });

  test('removing personal data takes the pending personal changes of the '
      'person along, and nothing else', () async {
    final app = await TestApp.create(user: _ann);
    addTearDown(() async {
      await app.db.close();
      app.dir.deleteSync(recursive: true);
    });
    Future<void> pending(String collection, String user) =>
        app.db.customStatement(
          'INSERT INTO sync_outbox (collection, record_id, user_id, version) '
          'VALUES (?, ?, ?, 1)',
          [collection, 'r-$collection-$user', user],
        );
    for (final user in ['ann', 'bob']) {
      await pending(SyncCollection.overlays, user);
      await pending(SyncCollection.songs, user);
    }
    for (final scope in ['ann', 'bob', 'o1']) {
      await app.db
          .into(app.db.syncCursors)
          .insert(
            SyncCursorsCompanion.insert(
              scope: scope,
              collection: SyncCollection.overlays,
              revision: const Value(7),
            ),
          );
    }
    await removePersonalData(app.db, 'bob');
    expect(
      [for (final c in await app.db.select(app.db.syncCursors).get()) c.scope],
      unorderedEquals(['ann', 'o1']),
      reason: 'Bob loads his adjustments again when he comes back',
    );
    final left = [
      for (final o in await app.db.select(app.db.syncOutbox).get())
        '${o.collection}/${o.userId}',
    ]..sort();
    expect(
      left,
      [
        '${SyncCollection.overlays}/ann',
        '${SyncCollection.songs}/ann',
        '${SyncCollection.songs}/bob',
      ]..sort(),
    );
  });
}
