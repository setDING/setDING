import 'package:chordpro/chordpro.dart' as cp;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/database.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/widgets/key_picker.dart';

import 'test_app.dart';

const _source = '{title: Morning}\n{key: C}\n[C]Line [G]two';

/// The key chosen in a set becomes the band's key (ADR-0025, #1592), from
/// the key choice of the set and of live mode.
void main() {
  final entry = find.byKey(const Key('key-picker-use-for-band'));

  /// A song in C the band plays in D (+2), in the set "Gig" in E (+2).
  Future<({String song, String set, String item})> setUp(
    TestApp app, {
    int band = 2,
    int inSet = 2,
  }) async {
    final song = await app.songs.createSong(source: _source);
    if (band != 0) {
      await ArrangementRepository(app.db)
          .save(localBandId, song, transpose: band, tempo: 96);
    }
    final set = await app.sets.createSet(name: 'Gig');
    await app.sets.addSongs(set, [song]);
    final item = (await app.sets.getItems(set)).single.item.id;
    await app.sets.setItemTranspose(item, inSet);
    return (song: song, set: set, item: item);
  }

  Future<int> transposeOf(TestApp app, String item) async =>
      (await (app.db.select(
        app.db.setItems,
      )..where((i) => i.id.equals(item))).getSingle()).transpose;

  test('the band gets the set\'s key, the set item loses its own', () async {
    final app = await TestApp.create();
    final ids = await setUp(app);
    // Another set of the band, one semitone below the band's key.
    final other = await app.sets.createSet(name: 'Later');
    await app.sets.addSongs(other, [ids.song]);
    final otherItem = (await app.sets.getItems(other)).single.item.id;
    await app.sets.setItemTranspose(otherItem, -1);

    expect(await app.sets.otherSetsFollowingBandKey(ids.item), 1);
    final change = await app.sets.useItemKeyForBand(ids.item);
    expect(change, (band: localBandId, bandTranspose: 2, itemTranspose: 2));

    final band = await ArrangementRepository(app.db).get(localBandId, ids.song);
    expect(band!.transpose, 4);
    // Sequence and tempo of the arrangement stay.
    expect(band.tempo, 96);
    expect(await transposeOf(app, ids.item), 0);
    // The other set keeps its own transposition and follows the band.
    expect(await transposeOf(app, otherItem), -1);

    // Nothing left to take over.
    expect(await app.sets.useItemKeyForBand(ids.item), isNull);
    await app.db.close();
  });

  test('undo brings back the band\'s key and the set\'s own (#1932)', () async {
    final app = await TestApp.create();
    final ids = await setUp(app);
    final change = (await app.sets.useItemKeyForBand(ids.item))!;
    await app.sets.undoItemKeyForBand(ids.item, change);

    final repo = ArrangementRepository(app.db);
    final band = await repo.get(localBandId, ids.song);
    expect(band!.transpose, 2);
    expect(band.tempo, 96);
    expect(await transposeOf(app, ids.item), 2);

    // A band that played the song as written has no arrangement again.
    final plain = await setUp(app, band: 0);
    final first = (await app.sets.useItemKeyForBand(plain.item))!;
    expect(first.bandTranspose, 0);
    await app.sets.undoItemKeyForBand(plain.item, first);
    expect(await repo.get(localBandId, plain.song), isNull);
    expect(await transposeOf(app, plain.item), 2);
    await app.db.close();
  });

  test(
    'the band\'s key takes the shortest way and may be the song\'s',
    () async {
      final app = await TestApp.create();
      // +5 and +4 are +9, stored as −3.
      final up = await setUp(app, band: 5, inSet: 4);
      await app.sets.useItemKeyForBand(up.item);
      final repo = ArrangementRepository(app.db);
      expect((await repo.get(localBandId, up.song))!.transpose, -3);

      // +2 and −2 are the song's key again; the tempo keeps the arrangement.
      final back = await setUp(app, inSet: -2);
      await app.sets.useItemKeyForBand(back.item);
      final band = await repo.get(localBandId, back.song);
      expect(band!.transpose, 0);
      expect(band.tempo, 96);
      await app.db.close();
    },
  );

  test('only upcoming and undated other sets of the band count', () async {
    final app = await TestApp.create();
    final ids = await setUp(app);
    final today = DateTime(2026, 12, 6, 15);
    Future<void> another(String name, DateTime? date) async {
      final set = await app.sets.createSet(name: name, gigDate: date);
      await app.sets.addSongs(set, [ids.song, ids.song]);
    }

    await another('Played', DateTime(2026, 12, 5));
    expect(await app.sets.otherSetsFollowingBandKey(ids.item, today: today), 0);
    // A set with the song twice counts once.
    await another('Today', DateTime(2026, 12, 6));
    await another('Undated', null);
    expect(await app.sets.otherSetsFollowingBandKey(ids.item, today: today), 2);
    await app.db.close();
  });

  test('a key chosen alone in a set becomes the band\'s (#1937)', () async {
    final app = await TestApp.create();
    final repo = ArrangementRepository(app.db);
    final ids = await setUp(app);

    // F (+3 over the band's D): no other set, so the band plays F now.
    final change = await app.sets.chooseItemKey(ids.item, 3);
    expect(change, (band: localBandId, bandTranspose: 2, itemTranspose: 2));
    final band = await repo.get(localBandId, ids.song);
    expect(band!.transpose, 5);
    expect(band.tempo, 96);
    expect(await transposeOf(app, ids.item), 0);

    // Undo: the band's D and the set's E from before the choice.
    await app.sets.undoItemKeyForBand(ids.item, change!);
    expect((await repo.get(localBandId, ids.song))!.transpose, 2);
    expect(await transposeOf(app, ids.item), 2);

    // The band's key itself: nothing for the band.
    expect(await app.sets.chooseItemKey(ids.item, 0), isNull);
    expect(await transposeOf(app, ids.item), 0);
    expect((await repo.get(localBandId, ids.song))!.transpose, 2);
    await app.db.close();
  });

  test('a key chosen while other sets have the song stays the set\'s '
      '(#1937)', () async {
    final app = await TestApp.create();
    final repo = ArrangementRepository(app.db);
    final today = DateTime(2026, 12, 6);

    // An undated set of the band with the song follows the band's key.
    final shared = await setUp(app);
    final later = await app.sets.createSet(name: 'Later');
    await app.sets.addSongs(later, [shared.song]);
    expect(await app.sets.chooseItemKey(shared.item, 3, today: today), isNull);
    expect(await transposeOf(app, shared.item), 3);
    expect((await repo.get(localBandId, shared.song))!.transpose, 2);

    // The song twice in this set: the other item would change.
    final twice = await setUp(app);
    await app.sets.addSongs(twice.set, [twice.song]);
    expect(await app.sets.chooseItemKey(twice.item, 3, today: today), isNull);
    expect(await transposeOf(app, twice.item), 3);
    expect((await repo.get(localBandId, twice.song))!.transpose, 2);

    // A played set counts too (#1944): its key would change with the
    // band's.
    final played = await setUp(app);
    final past = await app.sets.createSet(
      name: 'Played',
      gigDate: DateTime(2026, 12, 5),
    );
    await app.sets.addSongs(past, [played.song]);
    expect(await app.sets.chooseItemKey(played.item, 3, today: today), isNull);
    expect(await transposeOf(app, played.item), 3);
    expect((await repo.get(localBandId, played.song))!.transpose, 2);
    await app.db.close();
  });

  testWidgets('a key chosen alone in a set becomes the band\'s, with undo '
      '(#1937)', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final ids = (await tester.runAsync(() => setUp(app)))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: ids.set)));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CheckedPopupMenuItem<int>),
        matching: find.text('F'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-action')), findsNothing);
    expect(find.text('Key of the band: F'), findsOneWidget);
    final picker = tester.widget<KeyPicker>(find.byType(KeyPicker));
    expect(picker.transpose, 0);
    expect(picker.baseKey.toString(), 'F');

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final undone = tester.widget<KeyPicker>(find.byType(KeyPicker));
    expect(undone.baseKey.toString(), 'D');
    expect(undone.transpose, 2);
    await app.dispose(tester);
  });

  testWidgets('the key choice of a set offers it and asks first', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final ids = (await tester.runAsync(() async {
      final ids = await setUp(app);
      final other = await app.sets.createSet(name: 'Later');
      await app.sets.addSongs(other, [ids.song]);
      return ids;
    }))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: ids.set)));
    await tester.pumpAndSettle();

    // E in the set, two above the band's D.
    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    expect(find.text("Use as the band's key"), findsOneWidget);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.text("E as the band's key?"), findsOneWidget);
    expect(
      find.text(
        'From now on the band plays the song in this key, in all its sets. '
        'This set sounds the same as now. '
        '1 other set with this song changes its key as well.',
      ),
      findsOneWidget,
    );

    // Cancelled: nothing changes.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect((await tester.runAsync(() => transposeOf(app, ids.item)))!, 2);

    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    expect(find.text('Key of the band: E'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    final band = (await tester.runAsync(
      () => ArrangementRepository(app.db).get(localBandId, ids.song),
    ))!;
    expect(band.transpose, 4);
    expect((await tester.runAsync(() => transposeOf(app, ids.item)))!, 0);

    // The set still shows E, now as the band's key: nothing to take over.
    final picker = tester.widget<KeyPicker>(find.byType(KeyPicker));
    expect(picker.baseKey!.transpose(picker.transpose).toString(), 'E');
    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    expect(entry, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('live mode in a set offers it and keeps showing the key', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = (await tester.runAsync(() async {
      final ids = await setUp(app);
      final song = (await app.songs.getSong(ids.song))!;
      final band = await ArrangementRepository(app.db)
          .get(localBandId, ids.song);
      return [
        LiveItem.song(
          song,
          arrangement: band,
          setTranspose: 2,
          setItemId: ids.item,
        ),
      ];
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    final picker = find.byType(KeyPicker);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    // The band's key and the song's own are named (#1594).
    expect(find.text('Band'), findsOneWidget);
    expect(find.text('Original'), findsOneWidget);
    // No other set has the song: taken over at once, without asking
    // (#1932).
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.text("E as the band's key?"), findsNothing);
    expect(find.text('Key of the band: E'), findsOneWidget);

    // Still E on stage: the band's key now, without a transposition of the
    // set.
    final shown = tester.widget<KeyPicker>(picker);
    expect(shown.transpose, 0);
    expect(shown.baseKey.toString(), 'E');
    final band = (await tester.runAsync(
      () =>
          ArrangementRepository(app.db).get(localBandId, items.single.song!.id),
    ))!;
    expect(band.transpose, 4);
    await tester.tap(picker);
    await tester.pumpAndSettle();
    expect(entry, findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    // Undo: the band's D again, E as the set's own on stage.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    final undone = tester.widget<KeyPicker>(picker);
    expect(undone.baseKey.toString(), 'D');
    expect(undone.transpose, 2);
    final restored = (await tester.runAsync(
      () =>
          ArrangementRepository(app.db).get(localBandId, items.single.song!.id),
    ))!;
    expect(restored.transpose, 2);
    await app.dispose(tester);
  });

  testWidgets('without other sets the set takes it over at once, with undo '
      '(#1932)', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final ids = (await tester.runAsync(() => setUp(app)))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: ids.set)));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-action')), findsNothing);
    expect(find.text('Key of the band: E'), findsOneWidget);
    expect(
      (await tester.runAsync(
        () => ArrangementRepository(app.db).get(localBandId, ids.song),
      ))!.transpose,
      4,
    );

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(
      (await tester.runAsync(
        () => ArrangementRepository(app.db).get(localBandId, ids.song),
      ))!.transpose,
      2,
    );
    expect((await tester.runAsync(() => transposeOf(app, ids.item)))!, 2);
    // The set offers it again.
    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    expect(entry, findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });

  testWidgets('the key choice of a set names the band\'s key and the '
      'original', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final ids = (await tester.runAsync(() async {
      final ids = await setUp(app);
      // A second song the band plays as written.
      final plain = await app.songs.createSong(
        source: '{title: Plain}\n{key: G}\n[G]Line',
      );
      await app.sets.addSongs(ids.set, [plain]);
      return ids;
    }))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: ids.set)));
    await tester.pumpAndSettle();
    Finder row(String key) => find.ancestor(
      of: find.descendant(
        of: find.byType(CheckedPopupMenuItem<int>),
        matching: find.text(key),
      ),
      matching: find.byType(CheckedPopupMenuItem<int>),
    );
    Finder says(String key, String text) =>
        find.descendant(of: row(key), matching: find.text(text));

    // Written in C, the band plays D, this set E.
    await tester.tap(find.byType(KeyPicker).first);
    await tester.pumpAndSettle();
    expect(says('D', 'Band'), findsOneWidget);
    expect(says('C', '−2'), findsOneWidget);
    expect(says('C', 'Original'), findsOneWidget);
    // The two names start at the same place.
    expect(
      tester.getTopLeft(find.text('Band')).dx,
      tester.getTopLeft(find.text('Original')).dx,
    );
    expect(says('E', '+2'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    // Played as written: the band's key is the original.
    await tester.tap(find.byType(KeyPicker).last);
    await tester.pumpAndSettle();
    expect(says('G', 'Band · Original'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });

  testWidgets('a single song played live has no such entry', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final item = (await tester.runAsync(() async {
      final id = await app.songs.createSong(source: _source);
      await app.songs.updateOverlay(id, (o) => o.copyWith(transpose: 2));
      return LiveItem.song((await app.songs.getSong(id))!);
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    expect(find.text('D'), findsWidgets);
    // The personal key is relative to the song: "Original", no band.
    expect(find.text('Original'), findsOneWidget);
    expect(find.text('Band'), findsNothing);
    expect(entry, findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });

  testWidgets('a key choice without the action shows no entry', (tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: Scaffold(
          body: KeyPicker(
            baseKey: null,
            transpose: 2,
            notation: cp.ChordNotation.values.first,
            tooltip: 'Key',
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    expect(find.text('+2'), findsWidgets);
    expect(entry, findsNothing);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });
}
