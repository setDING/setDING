import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/attachment_storage.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/songs/song_screen.dart';

import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _leo = AuthUser(id: 'leo', email: 'leo@example.test', name: 'Leo');

final _pdf = Uint8List.fromList(utf8.encode('%PDF-1.4 mine'));

/// "My PDFs" at a song (ADR-0083, #1722): PDFs that only their owner sees,
/// below the band's attachments, as a choice of the live view.
void main() {
  /// Leo, a member of Ann's band, at a song with a band PDF and no
  /// ChordPro text (the attachments are in the body).
  Future<(TestApp, SongRepository, String)> start(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: _leo,
    );
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.addMember('b1', _leo, BandRole.member);
    app.db.outboxUser = _leo.id;
    final songs = TestApp.songsIn(app, 'o1', userId: _leo.id);
    final id = (await tester.runAsync(() async {
      final id = await songs.createSong(source: '{title: Score}');
      await songs.addAttachment(
        id,
        id: 'band',
        name: 'Band score',
        bytes: _pdf,
      );
      return id;
    }))!;
    return (app, songs, id);
  }

  Future<void> open(WidgetTester tester, TestApp app, String id) async {
    await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
    await tester.pumpAndSettle();
  }

  Finder inMine(Finder f) =>
      find.descendant(of: find.byKey(const Key('my-pdfs')), matching: f);

  testWidgets('a member sees their own PDFs below the band\'s, and chooses '
      'one for live mode', (tester) async {
    final (app, songs, id) = await start(tester);
    await tester.runAsync(() async {
      await songs.addAttachment(
        id,
        id: 'mine',
        name: 'My part',
        bytes: _pdf,
        ownerId: _leo.id,
      );
      // Another account's on the same device: not shown.
      await songs.addAttachment(
        id,
        id: 'ann',
        name: 'Ann\'s part',
        bytes: _pdf,
        ownerId: _ann.id,
      );
    });
    await open(tester, app, id);

    expect(find.text('Band score'), findsOneWidget);
    expect(inMine(find.text('My PDFs (1)')), findsOneWidget);
    expect(inMine(find.byIcon(Icons.lock_outline)), findsOneWidget);
    expect(
      inMine(find.text('Only you see these, in live mode too.')),
      findsOneWidget,
    );
    expect(
      inMine(find.textContaining('PDF, at most 1 MB, up to 5 per song')),
      findsOneWidget,
    );
    expect(inMine(find.text('My part')), findsOneWidget);
    expect(find.text('Ann\'s part'), findsNothing);
    // Band attachments stay with those who maintain the library.
    expect(find.byKey(const Key('song-add-attachment')), findsNothing);
    final add = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Add my PDF'),
        matching: find.byType(TextButton),
      ),
    );
    expect(add.onPressed, isNotNull);
    // Below the band's attachments.
    expect(
      tester.getTopLeft(find.text('My part')).dy,
      greaterThan(tester.getTopLeft(find.text('Band score')).dy),
    );

    await tester.tap(find.byKey(const ValueKey('pdf-tile-mine')));
    await tester.pumpAndSettle();
    final overlay = await tester.runAsync(() => songs.getOverlay(id));
    expect(overlay!.liveView, 'mine');

    // The owner renames and deletes their own, unlike band attachments.
    await tester.tap(find.byKey(const ValueKey('attachment-menu-mine')));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('attachment-menu-band')));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsNothing);
    expect(find.text('Delete'), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    await app.dispose(tester);
  });

  testWidgets('at 5 PDFs of a song, no more can be added', (tester) async {
    final (app, songs, id) = await start(tester);
    await tester.runAsync(() async {
      for (var i = 0; i < maxPersonalPdfsPerSong; i++) {
        await songs.addAttachment(
          id,
          name: 'Part $i',
          bytes: _pdf,
          ownerId: _leo.id,
        );
      }
    });
    await open(tester, app, id);
    final add = tester.widget<TextButton>(
      find.ancestor(
        of: find.text('Add my PDF'),
        matching: find.byType(TextButton),
      ),
    );
    expect(add.onPressed, isNull);
    expect(
      inMine(
        find.textContaining(
          'You already have 5 PDFs of your own for this song',
        ),
      ),
      findsOneWidget,
    );
    await app.dispose(tester);
  });

  testWidgets('a deleted one is restored or deleted permanently at the song', (
    tester,
  ) async {
    final (app, songs, id) = await start(tester);
    await tester.runAsync(() async {
      await songs.addAttachment(
        id,
        id: 'old',
        name: 'Old part',
        bytes: _pdf,
        ownerId: _leo.id,
      );
      // Deleted after it reached the server.
      await (app.db.update(
        app.db.attachments,
      )..where((a) => a.id.equals('old'))).write(
        AttachmentsCompanion(
          revision: const Value(3),
          deleted: const Value(true),
          deletedAt: Value(DateTime.now()),
        ),
      );
    });
    await open(tester, app, id);
    expect(find.byKey(const ValueKey('my-pdf-deleted-old')), findsOneWidget);
    expect(
      find.textContaining('Deleted, still counts toward your storage'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('my-pdf-deleted-menu-old')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete permanently').last);
    await tester.pumpAndSettle();
    // Confirmed first.
    await tester.tap(find.widgetWithText(FilledButton, 'Delete permanently'));
    await tester.pumpAndSettle();
    final row = await tester.runAsync(
      () => (app.db.select(
        app.db.attachments,
      )..where((a) => a.id.equals('old'))).getSingle(),
    );
    expect(row!.purged, isTrue);
    expect(find.byKey(const ValueKey('my-pdf-deleted-old')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the local library has no "My PDFs"', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final id = (await tester.runAsync(() async {
      final id = await app.songs.createSong(source: '{title: Score}');
      await app.songs.addAttachment(id, name: 'Score', bytes: _pdf);
      return id;
    }))!;
    await open(tester, app, id);
    expect(find.text('Score'), findsWidgets);
    expect(find.byKey(const Key('my-pdfs')), findsNothing);
    await app.dispose(tester);
  });
}
