// Screenshots of the sets of the other bands of the organization, read-only
// (ADR-0081, #1678). See screenshot_support.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/sync/band_service.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/sync/sync_engine.dart';
import 'package:setding/ui/sets/sets_screen.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import '../test/test_app.dart';

import 'screenshot_support.dart';

const _anna = AuthUser(id: 'anna', email: 'anna@example.test', name: 'Anna');
const _beat = AuthUser(id: 'beat', email: 'beat@example.test', name: 'Beat');

void main() {
  setUpScreenshots();

  const songs = [
    ('morning', 'Morning Light', 'D'),
    ('grace', 'Endless Grace', 'G'),
    ('river', 'River Song', 'E'),
    ('home', 'Coming Home', 'A'),
  ];

  /// A church with three worship bands: Anna plans the sets of "Abendrot";
  /// Beat leads "Lobpreis" and "Jugendband", whose services Anna sees.
  Future<TestApp> setup(
    WidgetTester tester,
    String lang,
    bool dark, {
    bool songList = false,
  }) async {
    useTabletSize(tester);
    final de = lang == 'de';
    final app = await TestApp.create(
      prefs: {
        'language': lang,
        'themeMode': dark ? 'dark' : 'light',
        'currentBandId': 'abendrot',
        'lastSync.${_anna.id}': DateTime.now().toIso8601String(),
      },
      user: _anna,
    );
    final server = app.backend;
    server.addBand('abendrot', 'Abendrot', admin: _beat, organizationId: 'o1');
    server.addMember('abendrot', _anna, BandRole.planner);
    // Anna also plans the choir's sets: a copy can go to either band.
    server.addBand(
      'choir',
      de ? 'Chor' : 'Choir',
      admin: _beat,
      organizationId: 'o1',
    );
    server.addMember('choir', _anna, BandRole.planner);
    server.addBand('praise', 'Lobpreis', admin: _beat, organizationId: 'o1');
    server.addBand('youth', 'Jugendband', admin: _beat, organizationId: 'o1');
    for (final (id, title, key) in songs) {
      server.putSong(
        RemoteSong(
          id: id,
          organizationId: 'o1',
          title: title,
          chordpro: '{title: $title}\n{key: $key}\n{tempo: 76}\n[$key]La la',
        ),
      );
    }
    server.putArrangement(
      const RemoteArrangement(
        id: 'a-grace',
        bandId: 'praise',
        songId: 'grace',
        transpose: -2,
        tempo: 68,
        sequence: 'I V C V C B C',
      ),
      by: 'beat',
    );
    final now = DateTime.now();
    DateTime day(int offset) => DateTime(now.year, now.month, now.day + offset);
    RemoteSetItem marker(String id, String icon, String text) =>
        RemoteSetItem(id: id, type: SetItemType.marker, icon: icon, note: text);
    RemoteSetItem song(String id, String songId, {PlayedValues? played}) =>
        RemoteSetItem(
          id: id,
          type: SetItemType.song,
          songId: songId,
          played: played,
        );
    void service(
      String id,
      String band,
      String name,
      int offset,
      List<RemoteSetItem> items,
    ) => server.putSet(
      RemoteSet(
        id: id,
        bandId: band,
        name: name,
        gigDate: day(offset),
        venue: de ? 'Kirche Mitte' : 'Central Church',
        items: items,
      ),
      by: 'beat',
    );
    service(
      'advent3',
      'praise',
      de ? 'Gottesdienst 3. Advent' : 'Service, 3rd Advent',
      4,
      [
        marker('m1', 'announcement', de ? 'Begrüssung' : 'Welcome'),
        song('s1', 'morning'),
        song('s2', 'grace'),
        marker(
          'm2',
          'microphone',
          de ? 'Lesung und Predigt' : 'Reading and sermon',
        ),
        song('s3', 'home'),
        marker('m3', 'info', de ? 'Segen' : 'Blessing'),
      ],
    );
    service('youth', 'youth', de ? 'Jugendgottesdienst' : 'Youth service', 9, [
      song('y1', 'river'),
      song('y2', 'grace'),
    ]);
    service(
      'advent2',
      'praise',
      de ? 'Gottesdienst 2. Advent' : 'Service, 2nd Advent',
      -3,
      [
        song(
          'p1',
          'grace',
          played: const PlayedValues(
            key: 'F',
            tempo: 68,
            sequence: 'I V C V C B C',
          ),
        ),
        song('p2', 'river', played: const PlayedValues(key: 'E', tempo: 76)),
      ],
    );
    service(
      'advent1',
      'praise',
      de ? 'Gottesdienst 1. Advent' : 'Service, 1st Advent',
      -10,
      [song('q1', 'home', played: const PlayedValues(key: 'A', tempo: 76))],
    );
    await tester.runAsync(
      () => SyncEngine(
        app.db,
        app.backend,
        BandService(app.db, app.backend),
      ).sync(),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: UniqueKey(),
        child: app.build(
          home: songList ? const SongsScreen() : const SetsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (songList) return app;
    await tester.tap(find.byKey(const Key('sets-other-bands')));
    await tester.pumpAndSettle();
    return app;
  }

  // The list of the other bands' sets, upcoming and past.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('other band sets $lang', (tester) async {
      final app = await setup(tester, lang, dark);
      expect(find.byKey(const ValueKey('other-set-advent3')), findsOneWidget);
      await shot(tester, '${lang}_71_other_band_sets');
      await app.dispose(tester);
    });
  }

  // A service of another band, read-only, with its flow and keys.
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('other band set $lang', (tester) async {
      final app = await setup(tester, lang, dark);
      await tester.tap(find.byKey(const ValueKey('other-set-advent3')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('other-item-m2')), findsOneWidget);
      await shot(tester, '${lang}_71b_other_band_set');
      await app.dispose(tester);
    });
  }

  // Copying a service as a template: the choice of the own band (#1679).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('other band set copy $lang', (tester) async {
      final app = await setup(tester, lang, dark);
      await tester.tap(find.byKey(const ValueKey('other-set-advent3')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('other-set-copy')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('copy-to-choir')), findsOneWidget);
      await shot(tester, '${lang}_71c_other_band_set_copy');
      await app.dispose(tester);
    });
  }

  // The song list names the nearest set of another band with a song
  // (#1680).
  for (final (lang, dark) in [('de', false), ('en', true)]) {
    screenshotTest('other band gig hint $lang', (tester) async {
      final app = await setup(tester, lang, dark, songList: true);
      expect(find.byKey(const ValueKey('song-other-band-gig')), findsWidgets);
      await shot(tester, '${lang}_71d_other_band_gig');
      await app.dispose(tester);
    });
  }
}
