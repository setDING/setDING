import 'dart:async';

import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_controller.dart';
import 'package:setding/ui/home_screen.dart';
import 'package:setding/ui/live/live_info_bar.dart';
import 'package:setding/ui/live/live_item_page.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/routes.dart';

import 'sync_ui_test.dart' show syncNow;
import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// A sync started by hand in live mode, e.g. in a rehearsal (ADR-0089).
void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  RemoteSong song(String id, {String line = 'One', bool deleted = false}) =>
      RemoteSong(
        id: id,
        organizationId: 'o1',
        title: id,
        chordpro: '{title: $id}\n{key: C}\n[C]$line',
        deleted: deleted,
      );
  RemoteSet gig(
    List<String> songs, {
    bool deleted = false,
    Map<String, int> transpose = const {},
  }) => RemoteSet(
    id: 'g1',
    bandId: 'b1',
    name: 'Gig',
    deleted: deleted,
    items: [
      for (final s in songs)
        RemoteSetItem(
          id: 'item-$s',
          type: SetItemType.song,
          songId: s,
          transpose: transpose[s] ?? 0,
        ),
    ],
  );

  /// Lets a tap's database and server work run to [done].
  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 400 && !done(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      // Time for a message before it to leave.
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(done(), isTrue, reason: 'did not finish');
    await tester.pump(const Duration(seconds: 1));
  }

  /// Live mode of the set Alpha, Bravo, Charlie at [index] on the device of
  /// [user], synced before.
  Future<TestApp> start(
    WidgetTester tester, {
    AuthUser user = _bob,
    int index = 1,
    String? songAlone,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: user,
    );
    app.backend
      ..addBand('b1', 'Rock', admin: _ann, organizationId: 'o1')
      ..addMember('b1', _bob, BandRole.member);
    for (final id in ['Alpha', 'Bravo', 'Charlie', 'Delta']) {
      app.backend.putSong(song(id), by: 'carl');
    }
    app.backend.putSet(gig(['Alpha', 'Bravo', 'Charlie']), by: 'carl');
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await syncNow(tester);
    final home = tester.element(find.byType(HomeScreen));
    ScaffoldMessenger.of(home).removeCurrentSnackBar();
    unawaited(
      GoRouter.of(home).push<void>(
        songAlone == null
            ? AppPaths.setLive('g1', index: index)
            : AppPaths.songLive(songAlone),
      ),
    );
    await until(tester, () => find.byType(LiveItemPage).evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    ScaffoldMessenger.of(tester.element(find.byType(LiveScreen)))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
    return app;
  }

  Finder shown(String title, {String? line}) => find
      .byWidgetPredicate(
        (w) =>
            w is LiveItemPage &&
            w.item.song?.title == title &&
            (line == null || w.item.song!.chordproSource.contains(line)),
      )
      .hitTestable();
  int stage(WidgetTester tester) =>
      tester.widget<LiveInfoBar>(find.byType(LiveInfoBar)).index;
  int count(WidgetTester tester) =>
      tester.widget<LiveInfoBar>(find.byType(LiveInfoBar)).count;
  Future<void> openControls(WidgetTester tester) async {
    if (find.byKey(const Key('live-more')).evaluate().isEmpty) {
      await tester.tapAt(tester.getCenter(find.byType(PageView)));
      await tester.pumpAndSettle();
    }
  }

  final done = find.byKey(const Key('live-sync-done'));

  Future<void> sync(WidgetTester tester) async {
    await openControls(tester);
    await tester.tap(find.byKey(const Key('live-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('live-sync-now')));
    await until(tester, () => done.evaluate().isNotEmpty);
    await tester.pumpAndSettle();
  }

  Future<void> turn(WidgetTester tester, {bool back = false}) async {
    await tester.sendKeyEvent(
      back ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight,
    );
    await tester.pumpAndSettle();
    // An item that is gone is dropped after the turn.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the open song is replaced at once, automatic syncs wait', (
    tester,
  ) async {
    final app = await start(tester);
    expect(shown('Bravo', line: 'One'), findsOneWidget);
    app.backend.putSong(song('Bravo', line: 'Two'), by: 'carl');

    final container = ProviderScope.containerOf(
      tester.element(find.byType(LiveScreen)),
    );
    final controller = container.read(syncControllerProvider.notifier);
    expect(await tester.runAsync(controller.syncNow), isNull);
    await tester.pumpAndSettle();
    expect(shown('Bravo', line: 'One'), findsOneWidget);

    await sync(tester);
    expect(shown('Bravo', line: 'Two'), findsOneWidget);
    expect(stage(tester), 1);
    expect(find.text('1 song changed'), findsOneWidget);

    // Paused again.
    app.backend.putSong(song('Bravo', line: 'Three'), by: 'carl');
    expect(await tester.runAsync(controller.syncNow), isNull);
    await tester.pumpAndSettle();
    expect(shown('Bravo', line: 'Two'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a new order and a new song: the one on stage stays', (
    tester,
  ) async {
    final app = await start(tester);
    app.backend.putSet(
      gig(['Charlie', 'Delta', 'Alpha', 'Bravo'], transpose: {'Charlie': 2}),
      by: 'carl',
    );
    await sync(tester);
    expect(shown('Bravo'), findsOneWidget);
    expect((stage(tester), count(tester)), (3, 4));
    await turn(tester, back: true);
    expect(shown('Alpha'), findsOneWidget);
    await turn(tester, back: true);
    expect(shown('Delta'), findsOneWidget);
    await turn(tester, back: true);
    expect(shown('Charlie'), findsOneWidget);
    expect(tester.widget<LiveItemPage>(shown('Charlie')).item.setTranspose, 2);
    expect(tester.takeException(), isNull);
    await app.dispose(tester);
  });

  testWidgets('the song on stage left the set: it goes with the next turn', (
    tester,
  ) async {
    final app = await start(tester);
    app.backend.putSet(gig(['Alpha', 'Charlie']), by: 'carl');
    await sync(tester);
    expect(shown('Bravo'), findsOneWidget);
    expect((stage(tester), count(tester)), (1, 3));

    await turn(tester);
    expect(shown('Charlie'), findsOneWidget);
    expect((stage(tester), count(tester)), (1, 2));
    await turn(tester, back: true);
    expect(shown('Alpha'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await app.dispose(tester);
  });

  testWidgets('a deleted set can be played to the end', (tester) async {
    final app = await start(tester);
    app.backend.putSet(
      gig(['Alpha', 'Bravo', 'Charlie'], deleted: true),
      by: 'carl',
    );
    await sync(tester);
    expect(shown('Bravo'), findsOneWidget);
    await turn(tester);
    expect(shown('Charlie'), findsOneWidget);
    expect(count(tester), 3);
    await app.dispose(tester);
  });

  testWidgets('offline nothing changes and the message says so', (
    tester,
  ) async {
    final app = await start(tester);
    app.backend
      ..putSong(song('Bravo', line: 'Two'), by: 'carl')
      ..failWith = BackendErrorKind.network;
    await sync(tester);
    expect(find.text(l10n.syncOffline), findsOneWidget);
    expect(shown('Bravo', line: 'One'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('without news everything is up to date', (tester) async {
    final app = await start(tester);
    await sync(tester);
    expect(find.text(l10n.liveSyncUpToDate), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a single song is renewed too', (tester) async {
    final app = await start(tester, songAlone: 'Bravo');
    app.backend.putSong(song('Bravo', line: 'Two'), by: 'carl');
    await sync(tester);
    expect(shown('Bravo', line: 'Two'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('from the quick button (#2101)', (tester) async {
    final app = await start(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LiveScreen)),
    );
    await tester.runAsync(
      () => container
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(liveQuickActions: [LiveQuickAction.sync])),
    );
    await tester.pumpAndSettle();
    app.backend.putSong(song('Bravo', line: 'Two'), by: 'carl');
    await tester.tap(find.byKey(const Key('live-quick-button')));
    await until(tester, () => done.evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    expect(shown('Bravo', line: 'Two'), findsOneWidget);
    expect(find.text('1 song changed'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('while drawing the change waits', (tester) async {
    final app = await start(tester);
    final annotations = tester.widget<LiveItemPage>(shown('Bravo')).annotations;
    app.backend.putSong(song('Bravo', line: 'Two'), by: 'carl');
    await openControls(tester);
    await tester.tap(find.byKey(const Key('live-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('live-sync-now')));
    annotations.active = true;
    await until(tester, () => done.evaluate().isNotEmpty);
    expect(shown('Bravo', line: 'One'), findsOneWidget);

    annotations.active = false;
    await until(
      tester,
      () => shown('Bravo', line: 'Two').evaluate().isNotEmpty,
    );
    await app.dispose(tester);
  });

  testWidgets('under the open set overview the change waits', (tester) async {
    final app = await start(tester);
    app.backend.putSet(gig(['Charlie', 'Bravo', 'Alpha']), by: 'carl');
    await openControls(tester);
    await tester.tap(find.byKey(const Key('live-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('live-sync-now')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Set overview'), warnIfMissed: false);
    await until(tester, () => done.evaluate().isNotEmpty);
    await tester.pumpAndSettle();
    if (find.byType(ListTile).evaluate().isEmpty) {
      fail('the set overview is not open');
    }
    // The list still says what a tap on it turns to.
    await tester.tap(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.text('Charlie'),
      ),
    );
    await until(tester, () => shown('Charlie').evaluate().isNotEmpty);
    await until(tester, () => stage(tester) == 0);
    expect(shown('Charlie'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('an own move offers to sync, which sends it', (tester) async {
    final app = await start(tester, user: _ann);
    await openControls(tester);
    await tester.tap(find.byTooltip('Set overview'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
      tester.getCenter(find.byIcon(Icons.drag_handle).first),
    );
    final height = tester.getSize(find.byType(ListTile).first).height;
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, height * 2 / 10));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text(l10n.liveSyncOffer), findsNothing);
    Navigator.of(tester.element(find.byType(ListTile).first)).pop();
    await until(
      tester,
      () => find.text(l10n.liveSyncOffer).evaluate().isNotEmpty,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('live-sync-offer-now')));
    await until(tester, () => done.evaluate().isNotEmpty);
    expect(
      [for (final i in app.backend.sets['g1']!.items) i.songId],
      ['Bravo', 'Charlie', 'Alpha'],
    );
    final stored = (await tester.runAsync(
      () => (app.db.select(
        app.db.setItems,
      )..orderBy([(i) => OrderingTerm.asc(i.position)])).get(),
    ))!;
    expect([for (final i in stored) i.songId], ['Bravo', 'Charlie', 'Alpha']);
    expect(shown('Bravo'), findsOneWidget);
    expect(stage(tester), 0);
    await app.dispose(tester);
  });
}
