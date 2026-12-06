import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/arrangement_repository.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/widgets/key_picker.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// Who may not edit a set changes its key in live mode for now only: on the
/// device, never stored or synced, and marked as temporary (#1602).
void main() {
  test('a temporary key replaces the set\'s key on the item only', () {
    final song = SongEntry(
      id: 's',
      libraryId: 'l',
      chordproSource: '',
      title: 'S',
      songKey: 'C',
      chordproProblems: 0,
      chordproConversions: 0,
      revision: 0,
      updatedAt: DateTime(2026),
      deleted: false,
      purged: false,
    );
    final item = LiveItem.song(
      song,
      arrangement: const BandArrangement(
        bandId: 'b',
        songId: 's',
        transpose: 2,
        revision: 0,
        deleted: false,
      ),
      setTranspose: 2,
      setItemId: 'i',
    );
    expect(item.transposeWith(0), 4);
    final now = item.withTemporaryKey(-1);
    // Band +2, for now −1 instead of the set's +2.
    expect(now.transposeWith(0), 1);
    expect(now.setTranspose, 2);
    expect(now.withTemporaryKey(null).transposeWith(0), 4);
  });

  /// Live mode with a song written in C the band plays in D (+2), in the
  /// set in E (+2), as [user] with [role] in the band.
  Future<(TestApp, String)> start(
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
    // The band reaches the device with the first sync.
    await tester.pumpWidget(app.build(home: const SizedBox()));
    await tester.pumpAndSettle();
    final (items, itemId) = (await tester.runAsync(() async {
      final songId = await TestApp.songsIn(
        app,
        'o1',
      ).createSong(source: '{title: Morning}\n{key: C}\n[C]Line [G]two');
      await ArrangementRepository(app.db).save('b1', songId, transpose: 2);
      final sets = SetRepository(app.db, app.storage, bandId: 'b1');
      final set = await sets.createSet(name: 'Gig');
      await sets.addSongs(set, [songId]);
      final item = (await sets.getItems(set)).single.item.id;
      await sets.setItemTranspose(item, 2);
      await app.db.delete(app.db.syncOutbox).go();
      final song = (await app.songs.getSong(songId))!;
      final band = await ArrangementRepository(app.db).get('b1', songId);
      return (
        [
          LiveItem.song(
            song,
            arrangement: band,
            setTranspose: 2,
            setItemId: item,
          ),
        ],
        item,
      );
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    return (app, itemId);
  }

  Future<int> stored(WidgetTester tester, TestApp app, String item) async =>
      (await tester.runAsync(
        () async => (await (app.db.select(
          app.db.setItems,
        )..where((i) => i.id.equals(item))).getSingle()).transpose,
      ))!;

  Future<int> outbox(WidgetTester tester, TestApp app) async =>
      (await tester.runAsync(
        () async => (await app.db.select(app.db.syncOutbox).get()).length,
      ))!;

  // The name of the entry two above the band's key, where the set is.
  final setEntry = find.byKey(const ValueKey('key-picker-name-2'));
  Finder chip(String key) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text));
  String chipText(WidgetTester tester, String key) =>
      tester.widget<Text>(chip(key)).data!;

  testWidgets('a member changes the key for now, on the device only', (
    tester,
  ) async {
    final (app, item) = await start(tester, user: _bob);
    expect(chipText(tester, 'stage-key'), contains('E'));
    expect(find.byKey(const Key('stage-key-note')), findsNothing);

    // The choice says what it is and carries the badge of the person.
    const tooltip =
        'My key for now – on this device only, until you leave live mode';
    expect(find.byTooltip(tooltip), findsOneWidget);
    expect(
      find.byTooltip('Key in this set – for the whole band'),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('scope-badge-personal')), findsOneWidget);
    expect(find.byKey(const ValueKey('scope-badge-set')), findsNothing);

    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    // The key of the set is named; the band's key is not offered to keep.
    expect(tester.widget<Text>(setEntry).data, 'Set');
    expect(find.byKey(const Key('key-picker-use-for-band')), findsNothing);
    await tester.tap(find.text('F').last);
    await tester.pumpAndSettle();

    // On stage in F, marked as temporary with the key of the set.
    expect(chipText(tester, 'stage-key'), contains('F'));
    expect(chipText(tester, 'stage-key-note'), 'temporary (set: E)');
    expect(tester.widget<KeyPicker>(find.byType(KeyPicker)).transpose, 3);
    // Nothing is stored, nothing waits for the server.
    expect(await stored(tester, app, item), 2);
    expect(await outbox(tester, app), 0);

    // Back to the key of the set with one tap on its entry.
    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    await tester.tap(setEntry);
    await tester.pumpAndSettle();
    expect(chipText(tester, 'stage-key'), contains('E'));
    expect(find.byKey(const Key('stage-key-note')), findsNothing);
    expect(await outbox(tester, app), 0);
    await app.dispose(tester);
  });

  testWidgets('a set planner changes the key of the set for the band', (
    tester,
  ) async {
    final (app, item) = await start(tester, user: _bob, role: BandRole.planner);
    expect(
      find.byTooltip('Key in this set – for the whole band'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('scope-badge-set')), findsOneWidget);
    await tester.tap(find.byType(KeyPicker));
    await tester.pumpAndSettle();
    expect(setEntry, findsNothing);
    expect(find.byKey(const Key('key-picker-use-for-band')), findsOneWidget);
    await tester.tap(find.text('F').last);
    await tester.pumpAndSettle();
    expect(chipText(tester, 'stage-key'), contains('F'));
    expect(find.byKey(const Key('stage-key-note')), findsNothing);
    // Stored on the set item and on its way to the server.
    expect(await stored(tester, app, item), 3);
    expect(await outbox(tester, app), greaterThan(0));
    await app.dispose(tester);
  });
}
