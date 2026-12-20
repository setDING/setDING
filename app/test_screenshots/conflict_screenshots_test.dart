// Screenshots of the comparison of both versions of a song with a sync
// conflict (ADR-0004, #1895). See screenshot_support.dart.

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/songs/conflict_screen.dart';

import '../test/sync_ui_test.dart' show syncNow;
import '../test/test_app.dart';

import 'screenshot_support.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _ben = AuthUser(id: 'ben', email: 'ben@example.test', name: 'Ben');

String _song({required String key, required bool mine, required bool de}) {
  final chords = key == 'D' ? ('D', 'G', 'A') : ('E', 'A', 'B');
  final (one, four, five) = chords;
  return [
    '{title: Morning Light}',
    '{artist: Ann Trainor}',
    '{key: $key}',
    '{tempo: 92}',
    '',
    '{start_of_verse: ${de ? 'Strophe' : 'Verse'} 1}',
    '[$one]Morning light on the [$four]hill',
    '[$five]Shining on the [$one]road',
    '{end_of_verse}',
    '',
    '{start_of_chorus}',
    'Carry me home, carry me home',
    mine ? 'Over the river and far away' : 'Over the rivers and far away',
    '{end_of_chorus}',
    if (!mine) ...['', '{comment: ${de ? 'Solo Gitarre' : 'Guitar solo'}}'],
  ].join('\n');
}

void main() {
  setUpScreenshots();

  for (final (lang, dark) in [('de', false), ('en', true)]) {
    for (final (name, size) in [
      ('54_song_conflict', const Size(1280, 800)),
      ('54b_song_conflict_phone', const Size(390, 844)),
    ]) {
      screenshotTest('song conflict $name $lang', (tester) async {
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
        await tester.pumpWidget(app.build(home: const Scaffold()));
        await syncNow(tester);
        final song = (await tester.runAsync(() async {
          final de = lang == 'de';
          final id = await TestApp.songsIn(app, 'o1').createSong(
            source: _song(key: 'D', mine: true, de: de),
          );
          // A fixed day, so the picture does not change from day to day.
          await (app.db.update(
            app.db.songs,
          )..where((s) => s.id.equals(id))).write(
            SongsCompanion(updatedAt: Value(DateTime(2026, 12, 12, 18, 5))),
          );
          await app.db
              .into(app.db.songConflicts)
              .insert(
                SongConflictsCompanion.insert(
                  songId: id,
                  title: 'Morning Light',
                  chordproSource: _song(key: 'E', mine: false, de: de),
                  revision: 5,
                  detectedAt: DateTime(2026, 12, 12),
                  updatedBy: const Value('ben'),
                ),
              );
          return id;
        }))!;
        await tester.pumpWidget(
          RepaintBoundary(
            key: UniqueKey(),
            child: app.build(home: ConflictScreen(songId: song)),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Ben'), findsOneWidget);
        await shot(tester, '${lang}_$name');
        await app.dispose(tester);
      });
    }
  }
}
