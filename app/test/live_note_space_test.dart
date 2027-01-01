import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart' show NoteSpace;
import 'package:setding/data/demo_song.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/render/song_header.dart';
import 'package:setding/ui/render/song_view.dart';

import 'test_app.dart';

/// The space for notes below the sequence in live mode (ADR-0082, #1715).
void main() {
  const short =
      '{title: Short}\n{start_of_verse}\n[C]Hello [G]there\n'
      '{end_of_verse}';

  /// Opens [source] in live mode with the note space [space] chosen for the
  /// song (null: no own choice) and returns the rects of the header, the
  /// song body and the page and the font size of the song, then closes it.
  Future<({Rect header, Rect body, Rect page, double font})> open(
    WidgetTester tester,
    String source, {
    NoteSpace? space,
    Map<String, Object> prefs = const {},
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    final items = (await tester.runAsync(() async {
      final id = await app.songs.createSong(source: source);
      if (space != null) {
        await app.songs.saveOverlay(
          (await app.songs.getOverlay(id)).copyWith(noteSpace: Value(space)),
        );
      }
      return [LiveItem.song((await app.songs.getSong(id))!)];
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    final result = (
      header: tester.getRect(find.byType(SongHeader)),
      body: tester.getRect(find.byType(SongBody).first),
      page: tester.getRect(find.byType(PageView)),
      font: tester
          .widget<SongBody>(find.byType(SongBody).first)
          .options
          .fontSize,
    );
    await app.dispose(tester);
    return result;
  }

  testWidgets('without a note space the song starts below the header', (
    tester,
  ) async {
    final r = await open(tester, short);
    expect(r.body.top - r.header.bottom, lessThan(16));
  });

  testWidgets('a note space keeps room below the header, and leftover space '
      'of the page goes into it', (tester) async {
    final r = await open(tester, short, space: NoteSpace.small);
    // Short song: the body stands at the bottom of the page area.
    expect(r.body.top - r.header.bottom, greaterThan(r.page.height / 3));
    expect(r.page.bottom - r.body.bottom, lessThan(r.page.height / 4));
  });

  testWidgets('the personal default applies to songs without a choice, and '
      'the choice of a song wins', (tester) async {
    final byDefault = await open(tester, short, prefs: {'noteSpace': 'large'});
    expect(
      byDefault.body.top - byDefault.header.bottom,
      greaterThan(byDefault.page.height / 3),
    );
    final none = await open(
      tester,
      short,
      space: NoteSpace.none,
      prefs: {'noteSpace': 'large'},
    );
    expect(none.body.top - none.header.bottom, lessThan(16));
  });

  testWidgets('a full song gets a smaller font to keep the note space free', (
    tester,
  ) async {
    // Two more verses, so the height limits the font, not the widest line.
    const song =
        '$demoSongSource\n'
        '{sov}\n[G]One\n[D]Two\n[G]Three\n[D]Four\n{eov}\n'
        '{sov}\n[G]One\n[D]Two\n[G]Three\n[D]Four\n{eov}\n';
    final plain = await open(tester, song);
    final r = await open(tester, song, space: NoteSpace.large);
    expect(r.font, lessThan(plain.font));
    // The gap is at least the four lines of the fitted font.
    expect(
      r.body.top - r.header.bottom,
      greaterThanOrEqualTo(4 * 1.25 * r.font - 1),
    );
  });

  testWidgets('a scrolling song gets the note space once at the top', (
    tester,
  ) async {
    final prefs = <String, Object>{'autoFit': false};
    final plain = await open(tester, demoSongSource, prefs: prefs);
    final r = await open(
      tester,
      demoSongSource,
      space: NoteSpace.small,
      prefs: prefs,
    );
    expect((r.body.top - plain.body.top) - 2 * 1.25 * r.font, closeTo(0, 1));
  });
}
