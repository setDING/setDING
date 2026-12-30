import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_chordpro_page.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/render/song_view.dart';

import 'test_app.dart';

/// The songs of the whole set are fitted ahead in idle time, so a jump or
/// a rotation does not measure songs in its frame (#2023).
void main() {
  Future<List<LiveItem>> createSongs(
    WidgetTester tester,
    TestApp app,
    int count, {
    required String tag,
  }) async => (await tester.runAsync(() async {
    final items = <LiveItem>[];
    for (var i = 0; i < count; i++) {
      final id = await app.songs.createSong(
        source:
            '{title: Song $i}\n{tempo: 120}\n'
            // The caches outlive a test: no source twice.
            '${[for (var l = 0; l < 6; l++) '[C]line $l of $tag $i'].join('\n')}',
      );
      items.add(LiveItem.song((await app.songs.getSong(id))!));
    }
    return items;
  }))!;

  /// Jumps to item [index]: hold on the bar below the page, release.
  Future<void> jumpTo(WidgetTester tester, int index) async {
    final at = tester
        .getRect(
          find.descendant(
            of: find.byKey(const Key('live-set-progress')),
            matching: find.byKey(ValueKey('progress-item-$index')),
          ),
        )
        .center;
    final gesture = await tester.startGesture(at);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('a far jump finds the song fitted', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = await createSongs(tester, app, 8, tag: 'jump');
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    // Fitted ahead, but not built: memory stays bounded.
    expect(find.text('Song 6', skipOffstage: false), findsNothing);
    expect(find.byType(SongBody, skipOffstage: false), findsNWidgets(2));

    final inFrame = debugFitsInFrame;
    final measured = debugMeasureBlocksCalls;
    await jumpTo(tester, 6);
    expect(find.text('7 / 8'), findsOneWidget);
    expect(find.text('Song 6'), findsOneWidget);
    expect(find.byType(SongBody), findsOneWidget);
    expect(debugFitsInFrame, inFrame);
    // Neither the song nor its new neighbours are measured again.
    expect(debugMeasureBlocksCalls, measured);
    await app.dispose(tester);
  });

  testWidgets('a set longer than the caches keeps the fits of its '
      'start', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      // With an instrument, the beat parses every song a second time.
      prefs: {'language': 'en', 'instrument': 'guitar'},
    );
    final items = await createSongs(tester, app, 40, tag: 'long');
    await tester.pumpWidget(
      app.build(home: LiveScreen(items: items, initialIndex: 39)),
    );
    await tester.pumpAndSettle();
    final measured = debugMeasureBlocksCalls;
    final inFrame = debugFitsInFrame;
    await jumpTo(tester, 0);
    expect(find.text('1 / 40'), findsOneWidget);
    expect(debugFitsInFrame, inFrame);
    expect(debugMeasureBlocksCalls, measured);
    await app.dispose(tester);
  });

  testWidgets('a rotation fits only the song on stage in its frame', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = await createSongs(tester, app, 5, tag: 'turn');
    await tester.pumpWidget(
      app.build(home: LiveScreen(items: items, initialIndex: 2)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SongBody, skipOffstage: false), findsNWidgets(3));

    final inFrame = debugFitsInFrame;
    tester.view.physicalSize = const Size(800, 1280);
    await tester.pump();
    expect(debugFitsInFrame, inFrame + 1);
    expect(find.text('Song 2'), findsOneWidget);
    expect(find.byType(SongBody), findsOneWidget);
    // The neighbours wait for their step outside of frames.
    expect(find.byType(SongBody, skipOffstage: false), findsOneWidget);

    await tester.pumpAndSettle();
    expect(debugFitsInFrame, inFrame + 1);
    expect(find.byType(SongBody, skipOffstage: false), findsNWidgets(3));
    // The rest of the set is fitted for the new size as well.
    final measured = debugMeasureBlocksCalls;
    await jumpTo(tester, 0);
    expect(debugFitsInFrame, inFrame + 1);
    expect(debugMeasureBlocksCalls, measured);
    await app.dispose(tester);
  });

  testWidgets('a song of several pages is fitted ahead as well', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final verses = [
      for (var v = 1; v <= 16; v++)
        '{start_of_verse: Verse $v}\n'
            '${[for (var l = 1; l <= 4; l++) '[G]many${v}x$l and [C]more words'].join('\n')}\n'
            '{end_of_verse}',
    ].join('\n\n');
    final items = await createSongs(tester, app, 6, tag: 'paged');
    items[4] = (await tester.runAsync(() async {
      final id = await app.songs.createSong(
        source: '{title: Long}\n{tempo: 120}\n$verses',
      );
      return LiveItem.song((await app.songs.getSong(id))!);
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    final inFrame = debugFitsInFrame;
    await jumpTo(tester, 4);
    expect(find.byKey(const Key('live-song-page')), findsOneWidget);
    expect(debugFitsInFrame, inFrame);
    await app.dispose(tester);
  });
}
