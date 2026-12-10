import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/live/live_info_bar.dart';
import 'package:setding/ui/live/live_item_page.dart';
import 'package:setding/ui/live/live_reorder.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// The order of a set changed in live mode (#1732): in the set for those
/// who may edit it, for now on the device for everyone else, like the key
/// (#1602).
void main() {
  group('moves', () {
    test('indices follow a move forward and back', () {
      const forward = (from: 0, to: 2);
      expect(
        [for (var i = 0; i < 4; i++) movedIndex(i, forward)],
        [2, 0, 1, 3],
      );
      const back = (from: 3, to: 1);
      expect([for (var i = 0; i < 4; i++) movedIndex(i, back)], [0, 2, 3, 1]);
      final list = ['a', 'b', 'c', 'd'];
      moveInList(list, back);
      expect(list, ['a', 'd', 'b', 'c']);
      final map = {1: 'b', 3: 'd'};
      moveInMap(map, back);
      expect(map, {2: 'b', 1: 'd'});
    });

    test('the moves back to the set\'s order restore it', () {
      final items = [
        for (final p in [2, 0, 3, 1])
          LiveItem.marker(null, '$p', setPosition: p),
      ];
      expect(isTemporaryOrder(items), isTrue);
      for (final move in movesToSetOrder(items)) {
        moveInList(items, move);
      }
      expect([for (final i in items) i.label], ['0', '1', '2', '3']);
      expect(isTemporaryOrder(items), isFalse);
      // A single song has no set order.
      expect(isTemporaryOrder([const LiveItem.marker(null, 'x')]), isFalse);
    });
  });

  /// Live mode of a set Alpha, Bravo, Charlie as [user] with [role] in the
  /// band, on Alpha.
  Future<(TestApp, List<String>)> start(
    WidgetTester tester, {
    required AuthUser user,
    BandRole role = BandRole.member,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: user,
    );
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    if (user.id != _ann.id) app.backend.addMember('b1', user, role);
    await tester.pumpWidget(app.build(home: const SizedBox()));
    await tester.pumpAndSettle();
    final (items, ids) = (await tester.runAsync(() async {
      final songs = TestApp.songsIn(app, 'o1');
      final songIds = [
        for (final title in ['Alpha', 'Bravo', 'Charlie'])
          await songs.createSong(source: '{title: $title}\n[C]Line'),
      ];
      final sets = SetRepository(app.db, app.storage, bandId: 'b1');
      final set = await sets.createSet(name: 'Gig');
      await sets.addSongs(set, songIds);
      final views = await sets.getItems(set);
      await app.db.delete(app.db.syncOutbox).go();
      return (
        [
          for (final (i, v) in views.indexed)
            LiveItem.song(v.song!, setItemId: v.item.id, setPosition: i),
        ],
        [for (final v in views) v.item.id],
      );
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    return (app, ids);
  }

  Future<void> openOverview(WidgetTester tester) async {
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Set overview'));
    await tester.pumpAndSettle();
  }

  /// Drags the item at [from] of the overview [by] rows.
  Future<void> drag(WidgetTester tester, int from, int by) async {
    final handles = find.byIcon(Icons.drag_handle);
    final height = tester.getSize(find.byType(ListTile).first).height;
    final gesture = await tester.startGesture(
      tester.getCenter(handles.at(from)),
    );
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, height * by / 10));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  List<String> overviewTitles(WidgetTester tester) => [
    for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
      (tile.title! as Text).data!,
  ];

  /// The song [title] on the page on stage.
  Finder shown(String title) => find
      .byWidgetPredicate(
        (w) => w is LiveItemPage && w.item.song?.title == title,
      )
      .hitTestable();

  int stage(WidgetTester tester) =>
      tester.widget<LiveInfoBar>(find.byType(LiveInfoBar)).index;

  Future<List<String>> stored(WidgetTester tester, TestApp app) async =>
      (await tester.runAsync(() async {
        final rows = await (app.db.select(
          app.db.setItems,
        )..orderBy([(i) => OrderingTerm.asc(i.position)])).get();
        return [for (final r in rows) r.id];
      }))!;

  Future<int> outbox(WidgetTester tester, TestApp app) async =>
      (await tester.runAsync(
        () async => (await app.db.select(app.db.syncOutbox).get()).length,
      ))!;

  testWidgets('a member changes the order for now, on the device only', (
    tester,
  ) async {
    final (app, ids) = await start(tester, user: _bob);
    expect(shown('Alpha'), findsOneWidget);
    await openOverview(tester);
    expect(
      find.byKey(const ValueKey('live-order-scope-personal')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('live-order-temporary')), findsNothing);

    // Charlie to the top: Alpha stays on stage, now second.
    await drag(tester, 2, -2);
    expect(overviewTitles(tester), ['Charlie', 'Alpha', 'Bravo']);
    expect(find.byKey(const Key('live-order-temporary')), findsOneWidget);
    expect(stage(tester), 1);
    // Nothing is stored, nothing waits for the server.
    expect(await stored(tester, app), ids);
    expect(await outbox(tester, app), 0);

    // Live mode turns in the new order.
    Navigator.of(tester.element(find.byType(ListTile).first)).pop();
    await tester.pumpAndSettle();
    expect(shown('Alpha'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(stage(tester), 2);
    expect(shown('Bravo'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(stage(tester), 0);
    expect(shown('Charlie'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();

    // Back to the set's order: Bravo stays on stage.
    await openOverview(tester);
    await tester.tap(find.byKey(const Key('live-order-reset')));
    await tester.pumpAndSettle();
    expect(overviewTitles(tester), ['Alpha', 'Bravo', 'Charlie']);
    expect(find.byKey(const Key('live-order-temporary')), findsNothing);
    expect(stage(tester), 1);
    expect(await outbox(tester, app), 0);
    await app.dispose(tester);
  });

  testWidgets('a set planner changes the order of the set for the band', (
    tester,
  ) async {
    final (app, ids) = await start(tester, user: _bob, role: BandRole.planner);
    await openOverview(tester);
    expect(find.byKey(const ValueKey('live-order-scope-set')), findsOneWidget);
    await drag(tester, 0, 2);
    expect(overviewTitles(tester), ['Bravo', 'Charlie', 'Alpha']);
    expect(stage(tester), 2);
    // The set's order now: never marked as temporary.
    expect(find.byKey(const Key('live-order-temporary')), findsNothing);
    expect(await stored(tester, app), [ids[1], ids[2], ids[0]]);
    expect(await outbox(tester, app), greaterThan(0));
    await app.dispose(tester);
  });
}
