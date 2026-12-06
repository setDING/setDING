import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/data/database.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/widgets/scope_info.dart';

import 'test_app.dart';

/// In a set the band's key wins over the personal key; the personal capo
/// still applies (#1406).
void main() {
  Future<(TestApp, LiveItem, LiveItem)> setUp(WidgetTester tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = (await tester.runAsync(() async {
      final id = await app.songs.createSong(
        source: '{title: Morning}\n{key: C}\n[C]Line [G]two',
      );
      // On the song screen the guitarist chose D with capo 5 (A shapes).
      await app.songs.updateOverlay(
        id,
        (o) => o.copyWith(transpose: 2, capoFret: const Value(5)),
      );
      final song = (await app.songs.getSong(id))!;
      final band = BandArrangement(
        bandId: 'b1',
        songId: id,
        transpose: 2,
        revision: 0,
        deleted: false,
      );
      return (
        LiveItem.song(song, arrangement: band, setItemId: 'item-1'),
        LiveItem.song(song),
      );
    }))!;
    return (app, items.$1, items.$2);
  }

  Finder chip(String key, String text) => find.descendant(
    of: find.byKey(Key(key)),
    matching: find.textContaining(text),
  );

  test('the personal key counts only outside a set', () async {
    final song = SongEntry(
      id: 's',
      libraryId: 'l',
      chordproSource: '',
      title: 'S',
      chordproProblems: 0,
      chordproConversions: 0,
      revision: 0,
      updatedAt: DateTime(2026),
      deleted: false,
      purged: false,
    );
    final band = BandArrangement(
      bandId: 'b',
      songId: 's',
      transpose: 2,
      revision: 0,
      deleted: false,
    );
    final inSet = LiveItem.song(
      song,
      arrangement: band,
      setTranspose: -1,
      setItemId: 'i',
    );
    expect(inSet.transposeWith(2), 1);
    expect(LiveItem.song(song).transposeWith(2), 2);
  });

  testWidgets('band key D and personal D with capo 5: D with A shapes', (
    tester,
  ) async {
    useTabletSize(tester);
    final (app, item, _) = await setUp(tester);
    await tester.pumpWidget(app.build(home: LiveScreen(items: [item])));
    await tester.pumpAndSettle();
    // Not E with B shapes (band +2 and personal +2).
    expect(chip('stage-key', 'D'), findsOneWidget);
    expect(chip('stage-capo', 'Capo: 5 (A)'), findsOneWidget);
    expect(find.textContaining('B'), findsNothing);
    // The capo picker of the control bar names the same shapes.
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    // In a set the key changes the set for the whole band, unlike every
    // other control of the bar: it carries the badge of the set (#1581).
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.byTooltip('Key in this set – for the whole band'),
          matching: find.byType(ScopeBadge),
        ),
        matching: find.byKey(const ValueKey('scope-badge-set')),
      ),
      findsOneWidget,
    );
    expect(find.byType(ScopeBadge), findsOneWidget);
    await tester.tap(find.byKey(const Key('live-capo')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('capo-fret-5')),
        matching: find.textContaining('(A)'),
      ),
      findsOneWidget,
    );
    await app.dispose(tester);
  });

  testWidgets('a single song keeps the personal key', (tester) async {
    useTabletSize(tester);
    final (app, _, single) = await setUp(tester);
    await tester.pumpWidget(app.build(home: LiveScreen(items: [single])));
    await tester.pumpAndSettle();
    expect(chip('stage-key', 'D'), findsOneWidget);
    expect(chip('stage-capo', 'Capo: 5 (A)'), findsOneWidget);
    // The key is personal like the rest of the bar: no badge (#1581).
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    expect(find.byTooltip('My key – just for me'), findsOneWidget);
    expect(find.byType(ScopeBadge), findsNothing);
    await app.dispose(tester);
  });
}
