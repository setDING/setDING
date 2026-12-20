import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/sync/sync_backend.dart';
import 'package:setding/ui/routes.dart';
import 'package:setding/ui/songs/conflict_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';

import 'sync_ui_test.dart' show syncNow;
import 'test_app.dart';

const _ann = AuthUser(id: 'ann', email: 'ann@example.test', name: 'Ann');
const _bob = AuthUser(id: 'bob', email: 'bob@example.test', name: 'Bob');

const _verse = 'one\ntwo\nthree\nfour\nfive\nsix\nseven\neight\nnine\nten';
const _mine = '{title: Song}\n{key: G}\n$_verse\n[G]Morning light';
const _theirs =
    '{title: Song}\n{key: A}\n$_verse\n{comment: Solo}\n[A]Morning light';

/// The comparison of both versions of a sync conflict (ADR-0004, #1895).
void main() {
  late SongRepository songs;
  late String id;

  /// Opens the song with the conflict and, with [compare], the comparison.
  Future<TestApp> open(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    String mine = _mine,
    String theirs = _theirs,
    String? updatedBy = 'bob',
    bool conflict = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'currentBandId': 'b1'},
      user: _ann,
    );
    app.backend.addBand('b1', 'Rock', admin: _ann, organizationId: 'o1');
    app.backend.addMember('b1', _bob, BandRole.member);
    songs = TestApp.songsIn(app, 'o1');
    await tester.pumpWidget(app.build(home: const Scaffold()));
    await syncNow(tester);
    id = await songs.createSong(source: mine);
    if (conflict) {
      await app.db
          .into(app.db.songConflicts)
          .insert(
            SongConflictsCompanion.insert(
              songId: id,
              title: 'Song',
              chordproSource: theirs,
              revision: 5,
              detectedAt: DateTime(2026),
              updatedBy: Value(updatedBy),
            ),
          );
    }
    final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
    unawaited(router.push(AppPaths.song(id)));
    await tester.pumpAndSettle();
    if (conflict) {
      await tester.tap(find.byKey(const Key('conflict-compare')));
    } else {
      unawaited(router.push(AppPaths.songConflict(id)));
    }
    await tester.pumpAndSettle();
    expect(find.byType(ConflictScreen), findsOneWidget);
    return app;
  }

  Finder line(String text) => find.text(text, findRichText: true);

  testWidgets('wide: both versions stand side by side, with who and when', (
    tester,
  ) async {
    final app = await open(tester);
    expect(find.text('My version'), findsOneWidget);
    expect(find.text('Server version'), findsOneWidget);
    expect(find.textContaining('Last changed: '), findsOneWidget);
    expect(find.text('Last changed by Bob'), findsOneWidget);
    expect(find.text('2 differences'), findsOneWidget);

    final mine = tester.getTopLeft(line('{key: G}'));
    final theirs = tester.getTopLeft(line('{key: A}'));
    expect(theirs.dy, mine.dy);
    expect(theirs.dx, greaterThan(640));
    expect(mine.dx, lessThan(640));
    // An equal line stands in both columns.
    expect(line('{title: Song}'), findsNWidgets(2));
    await app.dispose(tester);
  });

  testWidgets('differences have a sign and marked words, not only a colour', (
    tester,
  ) async {
    final app = await open(tester);
    final handle = tester.ensureSemantics();
    // Two changed lines in two versions each, and one added line.
    Finder signs(String label) =>
        find.byWidgetPredicate((w) => w is Icon && w.semanticLabel == label);
    expect(signs('Changed'), findsNWidgets(4));
    expect(signs('Only in this version'), findsOneWidget);

    final text = tester.widget<RichText>(line('{key: G}').first);
    final underlined = <String>[];
    text.text.visitChildren((span) {
      if (span is TextSpan &&
          span.text != null &&
          span.style?.decoration == TextDecoration.underline) {
        underlined.add(span.text!);
      }
      return true;
    });
    expect(underlined, ['G']);
    handle.dispose();
    await app.dispose(tester);
  });

  testWidgets('long runs of equal lines are folded and open on a tap', (
    tester,
  ) async {
    final app = await open(tester);
    expect(line('five'), findsNothing);
    await tester.tap(find.text('Show 4 equal lines'));
    await tester.pumpAndSettle();
    expect(line('five'), findsNWidgets(2));
    expect(find.textContaining('equal line'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('phone: each difference shows one version above the other', (
    tester,
  ) async {
    final app = await open(tester, size: const Size(390, 844));
    expect(tester.takeException(), isNull);
    final mine = tester.getTopLeft(line('{key: G}'));
    final theirs = tester.getTopLeft(line('{key: A}'));
    expect(theirs.dx, mine.dx);
    expect(theirs.dy, greaterThan(mine.dy));
    // Equal lines are there once; every difference names both versions.
    expect(line('{title: Song}'), findsOneWidget);
    expect(find.text('My version'), findsAtLeast(2));
    expect(find.text('Server version'), findsAtLeast(2));
    await app.dispose(tester);
  });

  testWidgets('phone: a line one version lacks is named as missing', (
    tester,
  ) async {
    final app = await open(
      tester,
      size: const Size(390, 844),
      mine: '{title: Song}\na',
      theirs: '{title: Song}\na\nb',
    );
    expect(find.text('Missing in this version'), findsOneWidget);
    expect(find.text('1 difference'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('keep mine goes back to the song and keeps the text', (
    tester,
  ) async {
    final app = await open(tester);
    await tester.tap(find.byKey(const Key('conflict-keep-mine')));
    await tester.pumpAndSettle();
    expect(find.byType(ConflictScreen), findsNothing);
    expect(find.byType(SongScreen), findsOneWidget);
    expect(find.byKey(const Key('conflict-banner')), findsNothing);
    expect((await songs.getSong(id))!.chordproSource, _mine);
    expect(await app.db.select(app.db.songConflicts).get(), isEmpty);
    await app.dispose(tester);
  });

  testWidgets('use server version takes its text', (tester) async {
    final app = await open(tester);
    await tester.tap(find.byKey(const Key('conflict-take-server')));
    await tester.pumpAndSettle();
    expect(find.byType(ConflictScreen), findsNothing);
    expect((await songs.getSong(id))!.chordproSource, _theirs);
    await app.dispose(tester);
  });

  testWidgets('keep both saves my version as a song of its own', (
    tester,
  ) async {
    final app = await open(tester);
    await tester.tap(find.byKey(const Key('conflict-keep-both')));
    await tester.pumpAndSettle();
    expect(find.byType(ConflictScreen), findsNothing);
    expect(
      find.text('Your version was saved as a separate song.'),
      findsOneWidget,
    );
    final sources = [
      for (final s in await app.db.select(app.db.songs).get()) s.chordproSource,
    ];
    expect(sources, unorderedEquals([_mine, _theirs]));
    await app.dispose(tester);
  });

  testWidgets('says who changed the server version only if known', (
    tester,
  ) async {
    var app = await open(tester, updatedBy: null);
    expect(find.textContaining('Last changed by'), findsNothing);
    await app.dispose(tester);
    app = await open(tester, updatedBy: 'ann');
    expect(find.text('Last changed by you on another device'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('equal texts and a song without a conflict are said', (
    tester,
  ) async {
    var app = await open(tester, theirs: '$_mine\n');
    expect(find.text('Both versions have the same text.'), findsOneWidget);
    expect(line('five'), findsNWidgets(2));
    await app.dispose(tester);
    app = await open(tester, conflict: false);
    expect(find.text('This song has no open sync conflict.'), findsOneWidget);
    await app.dispose(tester);
  });
}
