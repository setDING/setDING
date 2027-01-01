// Screenshots of the change history of a library and of a song (ADR-0092,
// #2212). See screenshot_support.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/songs/song_changes_screen.dart';

import '../test/sync_ui_test.dart' show syncNow;
import '../test/test_app.dart';

import 'screenshot_support.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _ben = AuthUser(id: 'ben', email: 'ben@example.test', name: 'Ben');

String _song({required bool after}) => [
  '{title: Morning Light}',
  '{key: ${after ? 'E' : 'D'}}',
  '{tempo: 92}',
  '',
  after ? '[E]Morning light on the [A]hill' : '[D]Morning light on the [G]hill',
  'Shining on the road',
  'Carry me home, carry me home',
  'Over the river and far away',
].join('\n');

/// Fixed days, so the pictures do not change from day to day.
List<RemoteSongChange> _changes() => [
  RemoteSongChange(
    id: 'c5',
    songId: 's1',
    kind: SongChangeKind.text,
    at: DateTime(2026, 12, 12, 18, 5),
    userId: 'ben',
    title: 'Morning Light',
    chordpro: _song(after: true),
    previous: (title: 'Morning Light', chordpro: _song(after: false)),
  ),
  RemoteSongChange(
    id: 'c4',
    songId: 's2',
    kind: SongChangeKind.attachmentAdded,
    at: DateTime(2026, 12, 12, 17, 40),
    userId: 'ann',
    attachment: 'Leadsheet',
  ),
  RemoteSongChange(
    id: 'c3',
    songId: 's2',
    kind: SongChangeKind.text,
    at: DateTime(2026, 12, 10, 20, 15),
    userId: 'ann',
    title: 'Harbour Lights',
    chordpro: '{title: Harbour Lights}\n{tempo: 104}\nLa',
    previous: (
      title: 'Harbour Lights',
      chordpro: '{title: Harbour Lights}\n{tempo: 98}\nLa',
    ),
  ),
  RemoteSongChange(
    id: 'c2',
    songId: 's2',
    kind: SongChangeKind.created,
    at: DateTime(2026, 12, 10, 19, 50),
    userId: 'ann',
    title: 'Harbour Lights',
  ),
  RemoteSongChange(
    id: 'c1',
    songId: 's1',
    kind: SongChangeKind.created,
    at: DateTime(2026, 12, 3, 9, 30),
    userId: 'ann',
    title: 'Morning Light',
  ),
];

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    for (final (name, size, song) in [
      ('73_song_changes', const Size(1280, 800), false),
      ('73b_song_changes_phone', const Size(390, 844), true),
    ]) {
      screenshotTest('song changes $name $lang', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final app = await TestApp.create(
          prefs: {
            'language': lang,
            'themeMode': dark ? 'dark' : 'light',
            'currentBandId': 'b1',
          },
          user: _ann,
        );
        app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
        app.backend.addMember('b1', _ben, BandRole.member);
        for (final (id, title) in [
          ('s1', 'Morning Light'),
          ('s2', 'Harbour Lights'),
        ]) {
          app.backend.putSong(
            RemoteSong(
              id: id,
              organizationId: 'o1',
              title: title,
              chordpro: '{title: $title}',
            ),
            by: 'ann',
          );
        }
        app.backend.songChanges
          ..clear()
          ..addAll([
            for (final (i, change) in _changes().reversed.indexed)
              (seq: i + 1, change: change),
          ]);
        await tester.pumpWidget(app.build(home: const Scaffold()));
        await syncNow(tester);
        await tester.pumpWidget(
          RepaintBoundary(
            key: UniqueKey(),
            child: app.build(
              home: song
                  ? const SongChangesScreen.song(songId: 's1')
                  : const SongChangesScreen.library(organizationId: 'o1'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('song-change-c5')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Ben'), findsOneWidget);
        await shot(tester, '${lang}_$name');
        await app.dispose(tester);
      });
    }
  }
}
