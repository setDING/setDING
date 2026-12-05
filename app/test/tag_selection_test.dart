import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

/// Adding and removing tags for several selected songs (#1553).
void main() {
  Future<(TestApp, List<String>)> select(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final ids = <String>[];
    for (final source in [
      '{title: Carol}\n{tag: Advent}\n{tag: Live}\nla',
      '{title: Hymn}\n{tag: live}\nla',
      '{title: Plain}\nla',
      '{title: Rocker}\n{tag: Rock}\nla',
    ]) {
      ids.add(
        (await tester.runAsync(() => app.songs.createSong(source: source)))!,
      );
    }
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Songs').first);
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Carol'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hymn'));
    await tester.tap(find.text('Plain'));
    await tester.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    await tester.tap(find.byKey(const Key('songs-tag-selected')));
    await tester.pumpAndSettle();
    return (app, ids);
  }

  Future<String> source(WidgetTester tester, TestApp app, String id) async =>
      (await tester.runAsync(() => app.songs.getSong(id)))!.chordproSource;

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Save'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('adds a tag to the selected songs that lack it', (tester) async {
    final (app, ids) = await select(tester);
    expect(find.text('Tags of the selection'), findsOneWidget);
    // The library's tags are suggested.
    await tester.enterText(find.byKey(const ValueKey('tags-input')), 'ro');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tag-option-Rock')));
    await tester.pumpAndSettle();
    // Typed and not added yet: counts too, in the library's spelling.
    await tester.enterText(find.byKey(const ValueKey('tags-input')), 'LIVE');
    await save(tester);

    expect(
      await source(tester, app, ids[0]),
      '{title: Carol}\n{tag: Advent}\n{tag: Live}\n{tag: Rock}\nla',
    );
    expect(
      await source(tester, app, ids[1]),
      '{title: Hymn}\n{tag: live}\n{tag: Rock}\nla',
    );
    expect(
      await source(tester, app, ids[2]),
      '{title: Plain}\n{tag: Rock}\n{tag: Live}\nla',
    );
    // Not selected.
    expect(
      await source(tester, app, ids[3]),
      '{title: Rocker}\n{tag: Rock}\nla',
    );
    expect(find.text('3 songs changed'), findsOneWidget);
    // The selection is closed.
    expect(find.text('3 selected'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('removes a tag the selected songs have', (tester) async {
    final (app, ids) = await select(tester);
    // The tags of the selection, one spelling per tag; not those of others.
    expect(
      find.byKey(const ValueKey('tag-selection-remove-Advent')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('tag-selection-remove-Rock')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('tag-selection-remove-Live')));
    await tester.pumpAndSettle();
    await save(tester);
    expect(
      await source(tester, app, ids[0]),
      '{title: Carol}\n{tag: Advent}\nla',
    );
    expect(await source(tester, app, ids[1]), '{title: Hymn}\nla');
    // A song without the tag is not rewritten.
    expect(find.text('2 songs changed'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('cancelling keeps the selection and the songs', (tester) async {
    final (app, ids) = await select(tester);
    await tester.tap(find.byKey(const ValueKey('tag-selection-remove-Live')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    expect(await source(tester, app, ids[1]), '{title: Hymn}\n{tag: live}\nla');
    await app.dispose(tester);
  });
}
