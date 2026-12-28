import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'test_app.dart';

/// The song tile shows artist, key, tempo and tags apart (#1915, #1968): the
/// key behind a note icon, the tempo behind a tempo icon, each tag as an outlined chip behind a tag icon,
/// without `#` and `·` between them.
void main() {
  Future<TestApp> openSongs(WidgetTester tester, List<String> sources) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    addTearDown(() => app.dispose(tester));
    for (final source in sources) {
      await tester.runAsync(() => app.songs.createSong(source: source));
    }
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('artist, tempo and tags are shown apart', (tester) async {
    await openSongs(tester, [
      '{title: Carol}\n{artist: Choir}\n{tempo: 52}\n'
          '{tag: Advent}\n{tag: Live}\n[C]Sing',
    ]);
    final details = find.byKey(const ValueKey('song-tile-details'));
    expect(
      find.descendant(of: details, matching: find.text('Choir')),
      findsOneWidget,
    );

    final tempo = find.byKey(const ValueKey('song-tile-tempo'));
    expect(find.descendant(of: tempo, matching: find.text('52')), findsOne);
    expect(
      find.descendant(of: tempo, matching: find.byIcon(Icons.speed)),
      findsOne,
    );
    expect(find.byTooltip('52 BPM'), findsOneWidget);

    final tags = find.byKey(const ValueKey('song-tile-tags'));
    expect(
      find.descendant(of: tags, matching: find.byIcon(Icons.sell_outlined)),
      findsOne,
    );
    for (final tag in ['Advent', 'Live']) {
      final chip = find.byKey(ValueKey('song-tile-tag-$tag'));
      expect(find.descendant(of: chip, matching: find.text(tag)), findsOne);
      final box = tester.widget<Container>(chip).decoration! as BoxDecoration;
      expect(box.border, isNotNull);
    }
    // No more hash marks or separators in the line.
    expect(find.textContaining('#'), findsNothing);
    expect(
      find.descendant(of: details, matching: find.textContaining('·')),
      findsNothing,
    );
  });

  testWidgets('tempo and tags are on a line below the artist', (tester) async {
    await openSongs(tester, [
      '{title: Carol}\n{artist: Choir}\n{tempo: 52}\n{tag: Advent}\n[C]Sing',
      '{title: Hymn}\n{tempo: 80}\n{tag: Live}\n[C]Sing',
    ]);
    final artist = tester.getRect(find.text('Choir'));
    final tempo = find.byKey(const ValueKey('song-tile-tempo'));
    expect(
      tester.getRect(tempo.first).top,
      greaterThanOrEqualTo(artist.bottom),
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('song-tile-tag-Advent'))).top,
      greaterThanOrEqualTo(artist.bottom),
    );
    // Without an artist, tempo and tags come right below the title.
    final title = tester.getRect(find.text('Hymn'));
    final hymnTempo = tester.getRect(tempo.last);
    expect(hymnTempo.top - title.bottom, lessThan(4));
  });

  testWidgets('the key stands before the tempo behind a note icon', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await openSongs(tester, [
      '{title: Carol}\n{artist: Choir}\n{key: G}\n{tempo: 52}\n[G]Sing',
      '{title: Keyless}\n{tempo: 80}\nSing',
      '{title: Only key}\n{key: D}\n[D]Sing',
    ]);
    // Only the songs with a key show one.
    final keys = find.byKey(const ValueKey('song-tile-key'));
    expect(keys, findsNWidgets(2));
    expect(
      find.descendant(of: keys, matching: find.byIcon(Icons.music_note)),
      findsNWidgets(2),
    );
    expect(find.descendant(of: keys, matching: find.text('D')), findsOne);
    expect(find.bySemanticsLabel(RegExp('Key: G')), findsOne);

    final key = tester.getRect(keys.first);
    final tempo = tester.getRect(
      find.byKey(const ValueKey('song-tile-tempo')).first,
    );
    expect(key.right, lessThan(tempo.left));
    expect(key.center.dy, moreOrLessEquals(tempo.center.dy, epsilon: 1));
    // Nothing in front of the title: all start at the same edge.
    expect(key.left, tester.getRect(find.text('Carol')).left);
    expect(
      tester.getRect(find.text('Keyless')).left,
      tester.getRect(find.text('Carol')).left,
    );
    handle.dispose();
  });

  testWidgets('a song without key, tempo and tags shows none', (tester) async {
    await openSongs(tester, ['{title: Plain}\n{artist: Solo}\n[C]Sing']);
    expect(find.text('Solo'), findsOneWidget);
    expect(find.byKey(const ValueKey('song-tile-key')), findsNothing);
    expect(find.byKey(const ValueKey('song-tile-tempo')), findsNothing);
    expect(find.byKey(const ValueKey('song-tile-tags')), findsNothing);
  });

  testWidgets('a song with only a title has no details line', (tester) async {
    await openSongs(tester, ['{title: Bare}\n[C]Sing']);
    expect(find.byKey(const ValueKey('song-tile-details')), findsNothing);
  });

  testWidgets('screen readers hear tempo and tags in words', (tester) async {
    final handle = tester.ensureSemantics();
    await openSongs(tester, [
      '{title: Carol}\n{tempo: 52}\n{tag: Advent}\n{tag: Live}\n[C]Sing',
    ]);
    expect(find.bySemanticsLabel(RegExp('52 BPM')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Tags: Advent, Live')), findsOne);
    handle.dispose();
  });

  testWidgets('many tags wrap instead of overflowing', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    addTearDown(() => app.dispose(tester));
    final tags = [for (var i = 1; i <= 8; i++) '{tag: Longer tag $i}'];
    await tester.runAsync(
      () => app.songs.createSong(
        source:
            '{title: Many}\n{artist: Someone}\n{tempo: 120}\n'
            '${tags.join('\n')}\n[C]Sing',
      ),
    );
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final first = tester.getTopLeft(
      find.byKey(const ValueKey('song-tile-tag-Longer tag 1')),
    );
    final last = tester.getTopLeft(
      find.byKey(const ValueKey('song-tile-tag-Longer tag 8')),
    );
    expect(last.dy, greaterThan(first.dy));
  });
}
