import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'test_app.dart';

/// The song view shows the tags of the song; a tap on one opens the song
/// list filtered by it (#1556).
void main() {
  Future<TestApp> openCarol(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    addTearDown(() => app.dispose(tester));
    for (final source in [
      '{title: Carol}\n{tag: Advent}\n{tag: Live}\n[C]Sing',
      '{title: Hymn}\n{tag: Advent}\n[C]Sing',
      '{title: Rocker}\n{tag: Live}\n[C]Sing',
      '{title: Plain}\n[C]Sing',
    ]) {
      await tester.runAsync(() => app.songs.createSong(source: source));
    }
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Songs').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carol'));
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('the song view shows the tags of the song', (tester) async {
    await openCarol(tester);
    expect(find.byKey(const ValueKey('song-tag-Advent')), findsOneWidget);
    expect(find.byKey(const ValueKey('song-tag-Live')), findsOneWidget);
  });

  testWidgets('a song without tags shows none', (tester) async {
    await openCarol(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plain'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('song-tags')), findsNothing);
  });

  testWidgets('a tap on a tag opens the song list filtered by it', (
    tester,
  ) async {
    await openCarol(tester);
    await tester.tap(find.byKey(const ValueKey('song-tag-Live')));
    await tester.pumpAndSettle();

    expect(find.byType(SongsScreen), findsOneWidget);
    expect(find.byKey(const Key('song-tags')), findsNothing);
    expect(find.text('Carol'), findsOneWidget);
    expect(find.text('Rocker'), findsOneWidget);
    expect(find.text('Hymn'), findsNothing);
    expect(find.text('Plain'), findsNothing);
    // The filter shows the tag and can be taken back as usual.
    expect(
      find.descendant(
        of: find.byKey(const Key('songs-tags')),
        matching: find.text('Live'),
      ),
      findsOneWidget,
    );

    // A second tap on another tag replaces the filter.
    await tester.tap(find.text('Carol'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('song-tag-Advent')));
    await tester.pumpAndSettle();
    expect(find.text('Hymn'), findsOneWidget);
    expect(find.text('Rocker'), findsNothing);
  });

  testWidgets('live mode does not show the tags', (tester) async {
    await openCarol(tester);
    await tester.tap(find.byKey(const Key('play-live')));
    await tester.pumpAndSettle();
    expect(find.byType(LiveScreen), findsOneWidget);
    expect(find.byKey(const Key('song-tags')), findsNothing);
    expect(find.text('Advent'), findsNothing);
  });
}
