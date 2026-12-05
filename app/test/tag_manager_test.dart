import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';

import 'test_app.dart';

/// Renaming, merging and removing the tags of the library (#1552).
void main() {
  Future<(TestApp, List<String>)> openManager(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final ids = <String>[];
    for (final source in [
      '{title: Carol}\n{tag: Advent}\n{tag: Live}\nla',
      '{title: Hymn}\n{tag: advent}\nla',
      '{title: Rocker}\n{tag: Rock}\nla',
      '{title: Plain}\nla',
    ]) {
      ids.add(
        (await tester.runAsync(() => app.songs.createSong(source: source)))!,
      );
    }
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Songs').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-manage-tags')));
    await tester.pumpAndSettle();
    return (app, ids);
  }

  Future<String> source(WidgetTester tester, TestApp app, String id) async =>
      (await tester.runAsync(() => app.songs.getSong(id)))!.chordproSource;

  Future<void> rename(WidgetTester tester, String tag, String to) async {
    await tester.tap(find.byKey(ValueKey('manage-tag-rename-$tag')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, to);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('lists the tags with their number of songs', (tester) async {
    final (app, _) = await openManager(tester);
    expect(find.text('Manage tags'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('manage-tag-Advent')),
        matching: find.text('2 songs'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('manage-tag-Rock')),
        matching: find.text('1 song'),
      ),
      findsOneWidget,
    );
    await app.dispose(tester);
  });

  testWidgets('renames a tag in every song after a confirmation', (
    tester,
  ) async {
    final (app, ids) = await openManager(tester);
    await rename(tester, 'Advent', 'Christmas');
    expect(find.text('Rename tag?'), findsOneWidget);
    expect(
      find.text('"Advent" becomes "Christmas" in 2 songs.'),
      findsOneWidget,
    );
    // Nothing is changed before the confirmation.
    expect(
      await source(tester, app, ids[1]),
      '{title: Hymn}\n{tag: advent}\nla',
    );
    await tester.tap(find.byKey(const Key('confirm-action')));
    await settle(tester);
    expect(
      await source(tester, app, ids[0]),
      '{title: Carol}\n{tag: Christmas}\n{tag: Live}\nla',
    );
    expect(
      await source(tester, app, ids[1]),
      '{title: Hymn}\n{tag: Christmas}\nla',
    );
    expect(find.byKey(const ValueKey('manage-tag-Christmas')), findsOneWidget);
    expect(find.byKey(const ValueKey('manage-tag-Advent')), findsNothing);
    expect(find.text('2 songs changed'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('renaming to an existing tag merges the two', (tester) async {
    final (app, ids) = await openManager(tester);
    await rename(tester, 'Live', 'advent');
    expect(find.text('Merge tags?'), findsOneWidget);
    expect(
      find.text(
        '"Advent" already exists. "Live" is replaced by "Advent" in 1 song.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('confirm-action')));
    await settle(tester);
    expect(
      await source(tester, app, ids[0]),
      '{title: Carol}\n{tag: Advent}\nla',
    );
    expect(find.byKey(const ValueKey('manage-tag-Live')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('removes a tag; a song with an open conflict is skipped', (
    tester,
  ) async {
    final (app, ids) = await openManager(tester);
    await tester.runAsync(
      () => app.db
          .into(app.db.songConflicts)
          .insert(
            SongConflictsCompanion.insert(
              songId: ids[1],
              title: 'Hymn',
              chordproSource: '{title: Hymn}',
              revision: 2,
              detectedAt: DateTime(2026),
            ),
          ),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('manage-tag-remove-Advent')));
    await tester.pumpAndSettle();
    expect(find.text('Remove tag?'), findsOneWidget);
    expect(
      find.text('"Advent" is removed from 2 songs. The songs are kept.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('confirm-action')));
    await settle(tester);
    expect(
      await source(tester, app, ids[0]),
      '{title: Carol}\n{tag: Live}\nla',
    );
    expect(
      await source(tester, app, ids[1]),
      '{title: Hymn}\n{tag: advent}\nla',
    );
    expect(
      find.text('1 song changed · 1 song with an open conflict skipped'),
      findsOneWidget,
    );
    await app.dispose(tester);
  });
}
