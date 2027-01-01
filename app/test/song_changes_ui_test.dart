import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/routes.dart';
import 'package:setding/ui/songs/song_changes_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'sync_ui_test.dart' show syncNow;
import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// The change history of songs (ADR-0092, #2212).
void main() {
  RemoteSong song(String id, String chordpro, {String? title}) => RemoteSong(
    id: id,
    organizationId: 'o1',
    title: title ?? 'Song $id',
    chordpro: chordpro,
  );

  Finder inTile(String text) => find.textContaining(text, findRichText: true);

  Future<TestApp> start(WidgetTester tester, {AuthUser? user = _ann}) async {
    final app = await TestApp.create(
      prefs: {'language': 'en', if (user != null) 'currentBandId': 'b1'},
      user: user,
    );
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.addMember('b1', _bob, BandRole.member);
    app.backend
      ..putSong(song('s1', '{key: G}\nOne\nTwo'), by: 'ann')
      ..putSong(song('s2', 'La'), by: 'gone')
      ..putSong(song('s1', '{key: A}\nOne\nThree'), by: 'bob');
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    if (user != null) await syncNow(tester);
    await tester.pumpAndSettle();
    return app;
  }

  Future<void> open(WidgetTester tester, String path) async {
    unawaited(
      GoRouter.of(tester.element(find.byType(Scaffold).first)).push(path),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the menu of the song list opens the changes of the library', (
    tester,
  ) async {
    final app = await start(tester);
    await tester.tap(find.byKey(const Key('songs-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('songs-changes')));
    await tester.pumpAndSettle();
    expect(find.byType(SongChangesScreen), findsOneWidget);
    // One heading for the day, newest first, with the person.
    expect(find.text('Today'), findsOneWidget);
    expect(
      inTile('Key A instead of G, 2 lines changed\nBob · '),
      findsOneWidget,
    );
    expect(inTile('New song\nAnn · '), findsOneWidget);
    expect(inTile('New song\nUnknown person · '), findsOneWidget);
    expect(
      tester.getTopLeft(inTile('Bob · ')).dy,
      lessThan(tester.getTopLeft(inTile('Unknown person · ')).dy),
    );

    // The lines before and after.
    expect(find.text('Three', findRichText: true), findsNothing);
    await tester.tap(inTile('Key A instead of G'));
    await tester.pumpAndSettle();
    expect(find.text('Before'), findsWidgets);
    expect(find.text('After'), findsWidgets);
    expect(find.text('Two', findRichText: true), findsOneWidget);
    expect(find.text('Three', findRichText: true), findsOneWidget);

    await tester.tap(find.text('Open song'));
    await tester.pumpAndSettle();
    expect(find.byType(SongScreen), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the menu of a song opens only its changes', (tester) async {
    final app = await start(tester, user: _bob);
    app.backend.putAttachment(
      const RemoteAttachment(
        id: 'a1',
        organizationId: 'o1',
        songId: 's1',
        name: 'Score',
        pages: 1,
      ),
      by: 'ann',
    );
    await open(tester, AppPaths.song('s1'));
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('song-changes')));
    await tester.pumpAndSettle();
    expect(find.text('Change history · Song s1'), findsOneWidget);
    expect(find.text('Attachment "Score" added'), findsOneWidget);
    expect(find.text('Key A instead of G, 2 lines changed'), findsOneWidget);
    expect(find.text('New song'), findsOneWidget);
    expect(inTile('Unknown person'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('older changes load on demand', (tester) async {
    final app = await start(tester);
    for (var i = 0; i < 30; i++) {
      app.backend.putSong(song('s2', 'v$i'), by: 'bob');
    }
    await open(tester, AppPaths.libraryChanges('o1'));
    final list = find.byKey(const Key('song-changes-list'));
    final more = find.byKey(const Key('song-changes-more'));
    await tester.dragUntilVisible(more, list, const Offset(0, -400));
    await tester.tap(more);
    await tester.pumpAndSettle();
    final oldest = inTile('New song\nAnn · ');
    await tester.dragUntilVisible(oldest, list, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(oldest, findsOneWidget);
    expect(more, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('without a connection it says so and tries again', (
    tester,
  ) async {
    final app = await start(tester);
    app.backend.songChangesError = const BackendException(
      BackendErrorKind.network,
    );
    await open(tester, AppPaths.libraryChanges('o1'));
    expect(inTile('Connect to the internet'), findsOneWidget);
    app.backend.songChangesError = null;
    await tester.tap(find.byKey(const Key('song-changes-retry')));
    await tester.pumpAndSettle();
    expect(inTile('Bob · '), findsOneWidget);

    // A server from before the history.
    app.backend.songChangesError = const BackendException(
      BackendErrorKind.notAllowed,
    );
    await open(tester, AppPaths.songChanges('s1'));
    expect(inTile('does not have it yet'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the local library has no change history', (tester) async {
    final app = await start(tester, user: null);
    final id = await app.songs.createSong(source: '{title: Mine}');
    await tester.tap(find.byKey(const Key('songs-menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('songs-changes')), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await open(tester, AppPaths.song(id));
    await tester.tap(find.byType(PopupMenuButton<String>).last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('song-changes')), findsNothing);
    await app.dispose(tester);
  });
}
