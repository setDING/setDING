import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/attachment_storage_memory.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/sets/set_screen.dart';

import 'test_app.dart';

/// Duplicating a set (#1839).
void main() {
  group('SetRepository.duplicateSet', () {
    late AppDatabase db;
    late SongRepository songs;
    late SetRepository sets;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      final storage = MemoryAttachmentStorage();
      songs = SongRepository(db, storage);
      sets = SetRepository(db, storage);
    });
    tearDown(() => db.close());

    Future<List<SetItemEntry>> itemsOf(String setId) =>
        (db.select(db.setItems)
              ..where((i) => i.setId.equals(setId))
              ..orderBy([(i) => OrderingTerm.asc(i.position)]))
            .get();

    test(
      'copies date, venue, lineup and every item, not what was played',
      () async {
        final a = await songs.createSong(source: '{title: A}\n[C]a');
        final b = await songs.createSong(source: '{title: B}\n[C]b');
        final date = DateTime(2026, 12, 20);
        final id = await sets.createSet(
          name: 'Sunday',
          gigDate: date,
          venue: 'Church',
        );
        await sets.setLineup(id, ['ann']);
        await sets.addSongs(id, [a]);
        await sets.addMarker(
          id,
          MarkerIcons.breakIcon,
          'Prayer',
          details: 'Psalm 23',
        );
        await sets.addSongs(id, [b]);
        final original = await itemsOf(id);
        await sets.setItemTranspose(original.first.id, 2);
        await (db.update(db.setItems)..where((i) => i.setId.equals(id))).write(
          const SetItemsCompanion(played: Value(PlayedValues(key: 'D'))),
        );

        final copyId = await sets.duplicateSet(id, name: '  Sunday (copy) ');

        expect(copyId, isNot(id));
        final copy = (await sets.getSet(copyId))!;
        expect(copy.name, 'Sunday (copy)');
        expect(copy.gigDate, date);
        expect(copy.venue, 'Church');
        expect(copy.lineup, ['ann']);
        expect(copy.lineupCustom, isTrue);
        expect(copy.origin, isNull);
        final items = await itemsOf(copyId);
        expect(items.map((i) => i.type), [
          SetItemType.song,
          SetItemType.marker,
          SetItemType.song,
        ]);
        expect(items.map((i) => i.songId), [a, null, b]);
        expect(items.first.transpose, 2);
        expect(items[1].note, 'Prayer');
        expect(items[1].details, 'Psalm 23');
        expect(items[1].icon, MarkerIcons.breakIcon);
        // The frozen values belong to the gig that was played (ADR-0046).
        expect(items.every((i) => i.played == null), isTrue);
        expect(
          items.map((i) => i.id).toSet().intersection({
            for (final i in original) i.id,
          }),
          isEmpty,
        );
        // The original is unchanged.
        expect((await itemsOf(id)).length, 3);
      },
    );
  });

  testWidgets('Duplicate in the set menu copies the set and opens it', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final song = await app.songs.createSong(source: '{title: Amazing}\n[C]x');
    final id = await app.sets.createSet(
      name: 'Service',
      gigDate: DateTime(2026, 12, 20),
    );
    await app.sets.addSongs(id, [song]);
    await tester.pumpWidget(app.build(home: SetScreen(setId: id)));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('set-duplicate-menu')));
    await tester.pumpAndSettle();
    // The dialog of the copy, to change its name and date.
    expect(find.text('Edit set'), findsOneWidget);
    final name = find.widgetWithText(TextField, 'Service (copy)');
    expect(name, findsOneWidget);
    await tester.enterText(name, 'Service 11:00');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final all = (await tester.runAsync(
      () => app.db.select(app.db.setlists).get(),
    ))!;
    expect(
      all.map((s) => s.name),
      unorderedEquals(['Service', 'Service 11:00']),
    );
    final copy = all.firstWhere((s) => s.name == 'Service 11:00');
    expect(copy.gigDate, DateTime(2026, 12, 20));
    final items = (await tester.runAsync(
      () => (app.db.select(
        app.db.setItems,
      )..where((i) => i.setId.equals(copy.id))).get(),
    ))!;
    expect(items.map((i) => i.songId), [song]);
    // The copy is shown.
    expect(find.text('Service 11:00'), findsWidgets);
    await app.dispose(tester);
  });

  testWidgets('a band member who may not manage sets has no Duplicate', (
    tester,
  ) async {
    useTabletSize(tester);
    const ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
    const bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: bob,
    );
    app.backend.addBand('b1', 'Rock', admin: ann, organizationId: 'o1');
    app.backend.addMember('b1', bob, BandRole.member);
    final id = (await tester.runAsync(() async {
      await BandService(app.db, app.backend).refresh();
      return SetRepository(
        app.db,
        app.storage,
        bandId: 'b1',
      ).createSet(name: 'Gig');
    }))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: id)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('set-export-menu')), findsOneWidget);
    expect(find.byKey(const Key('set-duplicate-menu')), findsNothing);
    await app.dispose(tester);
  });
}
