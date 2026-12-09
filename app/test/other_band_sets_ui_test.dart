import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/sets/other_band_sets_screen.dart';
import 'package:setding/ui/sets/sets_screen.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

/// The sets of the other bands of the organization, read-only, in the sets
/// tab (ADR-0081, #1678).
void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  /// Ann is [role] of Rock; Bob leads Rock and Worship, whose sets Ann may
  /// see as a band leader or set planner.
  Future<TestApp> start(
    WidgetTester tester,
    BandRole role, {
    bool plansChoir = false,
  }) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: _ann,
    );
    final server = app.backend;
    server.addBand('b1', 'Rock', admin: _bob, organizationId: 'o1');
    server.addBand('b2', 'Worship', admin: _bob, organizationId: 'o1');
    server.addBand('b3', 'Youth', admin: _bob, organizationId: 'o1');
    server.addMember('b1', _ann, role);
    if (plansChoir) {
      server.addBand('b4', 'Choir', admin: _bob, organizationId: 'o1');
      server.addMember('b4', _ann, BandRole.planner);
    }
    // The song as the sync stores it on the device.
    final song = await tester.runAsync(
      () => TestApp.songsIn(
        app,
        'o1',
      ).createSong(source: '{title: Amazing}\n{key: G}'),
    );
    server.putSet(
      RemoteSet(
        id: 'sunday',
        bandId: 'b2',
        name: 'Sunday service',
        gigDate: today.add(const Duration(days: 4)),
        venue: 'Church',
        items: [
          const RemoteSetItem(
            id: 'm1',
            type: SetItemType.marker,
            icon: 'announcement',
            note: 'Welcome',
          ),
          RemoteSetItem(
            id: 'i1',
            type: SetItemType.song,
            songId: song,
            note: 'Start a cappella',
          ),
        ],
      ),
      by: 'bob',
    );
    server.putSet(
      RemoteSet(
        id: 'advent',
        bandId: 'b2',
        name: 'Advent',
        gigDate: today.subtract(const Duration(days: 10)),
        items: [
          RemoteSetItem(
            id: 'i2',
            type: SetItemType.song,
            songId: song,
            played: const PlayedValues(key: 'D', tempo: 80, sequence: 'V C'),
          ),
        ],
      ),
      by: 'bob',
    );
    server.putSet(
      RemoteSet(
        id: 'youth',
        bandId: 'b3',
        name: 'Youth night',
        gigDate: today.add(const Duration(days: 2)),
      ),
      by: 'bob',
    );
    // What the sync stores from the route (ADR-0081).
    await tester.runAsync(() async {
      final data = await server.fetchOtherBandSets();
      await app.db
          .into(app.db.otherBandSetsCache)
          .insert(
            OtherBandSetsCacheCompanion.insert(
              userId: _ann.id,
              data: data.encode(),
              fetchedAt: today,
            ),
          );
    });
    await tester.pumpWidget(app.build(home: const SetsScreen()));
    await tester.pumpAndSettle();
    return app;
  }

  testWidgets('a set planner opens the sets of the other bands, chooses a '
      'band and opens a set read-only', (tester) async {
    final app = await start(tester, BandRole.planner);
    await tester.tap(find.byKey(const Key('sets-other-bands')));
    await tester.pumpAndSettle();

    expect(find.byType(OtherBandSetsScreen), findsOneWidget);
    expect(find.text('Sets of other bands'), findsOneWidget);
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Past (1)'), findsOneWidget);
    expect(find.text('Sunday service'), findsOneWidget);
    expect(find.text('Youth night'), findsOneWidget);
    expect(find.text('Advent'), findsOneWidget);
    // Upcoming sets in date order: the youth night comes first.
    expect(
      tester.getTopLeft(find.text('Youth night')).dy,
      lessThan(tester.getTopLeft(find.text('Sunday service')).dy),
    );

    await tester.tap(find.text('Worship'));
    await tester.pumpAndSettle();
    expect(find.text('Youth night'), findsNothing);
    expect(find.text('Sunday service'), findsOneWidget);

    await tester.tap(find.text('Sunday service'));
    await tester.pumpAndSettle();
    expect(find.byType(OtherBandSetScreen), findsOneWidget);
    expect(find.text('Read-only: a set of Worship'), findsOneWidget);
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('Amazing'), findsOneWidget);
    // Songs are numbered without the markers.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('other-item-i1')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    // Derived from the song's key: approximate.
    expect(find.textContaining('≈ G'), findsOneWidget);
    // No notes of song items, no live mode, no editing.
    expect(find.text('Start a cappella'), findsNothing);
    expect(find.byIcon(Icons.play_arrow), findsNothing);
    expect(find.byIcon(Icons.edit), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('a past set shows the values it was played with', (tester) async {
    final app = await start(tester, BandRole.admin);
    await tester.tap(find.byKey(const Key('sets-other-bands')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advent'));
    await tester.pumpAndSettle();
    expect(find.text('D · 80 BPM'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a set planner copies a set of another band as a new set of '
      'their band and sees it there (#1679)', (tester) async {
    final app = await start(tester, BandRole.planner);
    await tester.tap(find.byKey(const Key('sets-other-bands')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sunday service'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('other-set-copy')));
    await tester.pumpAndSettle();

    final copies = await tester.runAsync(
      () => (app.db.select(
        app.db.setlists,
      )..where((s) => s.bandId.equals('b1'))).get(),
    );
    expect(copies!.single.name, 'Sunday service');
    expect(copies.single.origin, 'sunday');
    expect(copies.single.gigDate, isNull);
    expect(
      find.text('Copied as a new set to Rock. Set its date and lineup.'),
      findsOneWidget,
    );
    // The copy is open in the own band: an ordinary, editable set.
    expect(find.text('Sunday service'), findsWidgets);
    expect(find.text('Welcome'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('who plans sets in several bands chooses where the copy goes', (
    tester,
  ) async {
    final app = await start(tester, BandRole.planner, plansChoir: true);
    await tester.tap(find.byKey(const Key('sets-other-bands')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sunday service'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('other-set-copy')));
    await tester.pumpAndSettle();
    expect(find.text('Copy to'), findsOneWidget);
    expect(find.byKey(const ValueKey('copy-to-b1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('copy-to-b4')));
    await tester.pumpAndSettle();

    final copies = await tester.runAsync(
      () => (app.db.select(
        app.db.setlists,
      )..where((s) => s.origin.equals('sunday'))).get(),
    );
    expect(copies!.single.bandId, 'b4');
    expect(app.prefs.getString('currentBandId'), 'b4');
    await app.dispose(tester);
  });

  testWidgets('the song list names the nearest set of another band with the '
      'song within four weeks, for set planners only (#1680)', (tester) async {
    for (final (role, shown) in [
      (BandRole.planner, true),
      (BandRole.member, false),
    ]) {
      final app = await start(tester, role);
      await tester.pumpWidget(app.build(home: const SongsScreen()));
      await tester.pumpAndSettle();
      final hint = find.byKey(const ValueKey('song-other-band-gig'));
      if (!shown) {
        expect(find.text('Amazing'), findsOneWidget);
        expect(hint, findsNothing);
        await app.dispose(tester);
        continue;
      }
      // Sunday service in four days and Advent ten days ago, both Worship.
      final date = DateFormat.yMMMd('en')
          .format(today.add(const Duration(days: 4)));
      expect(
        find.descendant(of: hint, matching: find.text('Worship · $date · +1')),
        findsOneWidget,
      );
      await app.dispose(tester);
    }
  });

  testWidgets('band members do not get the button', (tester) async {
    final app = await start(tester, BandRole.member);
    expect(find.byKey(const Key('sets-repertoire')), findsOneWidget);
    expect(find.byKey(const Key('sets-other-bands')), findsNothing);
    await app.dispose(tester);
  });
}
