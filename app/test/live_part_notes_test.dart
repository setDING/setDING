import 'package:drift/drift.dart' show Value;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

/// Personal notes on the parts of the song map (ADR-0091, #2174).
void main() {
  const source = '''
{title: One}
{tempo: 96}
{x_sequence: V, C, V, C}
{start_of_verse}
[G]Amazing grace
{end_of_verse}
{start_of_chorus}
{comment-drums: Crash on 1}
[C]Through many dangers
{end_of_chorus}
{start_of_verse}
[G]Twas grace that taught
{end_of_verse}
''';
  const second = '{title: Two}\n{tempo: 100}\n[D]Two';
  late String songId;

  Future<TestApp> open(
    WidgetTester tester, {
    PartNotes? notes,
    Size? size,
    String language = 'en',
  }) async {
    if (size == null) {
      useTabletSize(tester);
    } else {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }
    final app = await TestApp.create(
      prefs: {
        'language': language,
        'instrument': 'drums',
        'clickStart': 'manual',
        'drumPanelView': 'songMap',
      },
    );
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final text in [source, second]) {
        final id = await app.songs.createSong(source: text);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      songId = items.first.song!.id;
      if (notes != null) {
        await app.songs.updateOverlay(
          songId,
          (o) => o.copyWith(partNotes: Value(notes)),
        );
      }
      return items;
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    return app;
  }

  Future<Map<String, String>> stored(WidgetTester tester, TestApp app) async =>
      (await tester.runAsync(() => app.songs.getOverlay(songId)))!.partNotes
          ?.toJson() ??
      const {};

  Finder inBlock(int i, Finder what) =>
      find.descendant(of: find.byKey(Key('song-map-$i')), matching: what);

  Future<void> tapOn(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> write(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('part-note-text')), text);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) =>
      tapOn(tester, find.byKey(const Key('part-note-save')));

  testWidgets('a note for this place only, then one for every chorus', (
    tester,
  ) async {
    final app = await open(tester);
    await tapOn(tester, find.byKey(const ValueKey('part-note-add-chorus||2')));
    expect(find.text('Note: Chorus, pass 2'), findsOneWidget);
    await write(tester, 'Break');
    await save(tester);
    expect(inBlock(3, find.text('Break')), findsOneWidget);
    expect(inBlock(1, find.text('Break')), findsNothing);
    expect(await stored(tester, app), {'chorus||2': 'Break'});

    // The button now offers the other scope.
    await tapOn(tester, find.byKey(const ValueKey('part-note-add-chorus||2')));
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('part-note-every')))
          .value,
      isTrue,
    );
    await write(tester, 'Ride');
    await save(tester);
    expect(inBlock(1, find.text('Ride')), findsOneWidget);
    expect(inBlock(3, find.text('Ride')), findsOneWidget);
    expect(inBlock(0, find.text('Ride')), findsNothing);
    // Both are taken there, beside the drum note of the song.
    expect(find.byKey(const ValueKey('part-note-add-chorus||2')), findsNothing);
    expect(inBlock(3, find.text('Crash on 1')), findsOneWidget);
    // Nothing turned the page.
    expect(find.text('1 / 2'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the scope of a note changes; a note there is joined', (
    tester,
  ) async {
    final app = await open(
      tester,
      notes: PartNotes({'chorus||1': 'Break', 'chorus': 'Ride'}),
    );
    await tapOn(tester, find.byKey(const ValueKey('part-note-chorus||1')));
    await tapOn(tester, find.byKey(const Key('part-note-every')));
    await save(tester);
    expect(await stored(tester, app), {'chorus': 'Ride\nBreak'});

    await tapOn(tester, find.byKey(const ValueKey('part-note-chorus')).first);
    await tapOn(tester, find.byKey(const Key('part-note-every')));
    await save(tester);
    expect(await stored(tester, app), {'chorus||1': 'Ride\nBreak'});
    await app.dispose(tester);
  });

  testWidgets(
    'notes too long together are not joined, and the dialog says so',
    (tester) async {
      final notes = {'chorus||1': 'a' * 150, 'chorus': 'b' * 150};
      final app = await open(tester, notes: PartNotes(notes));
      await tapOn(tester, find.byKey(const ValueKey('part-note-chorus||1')));
      await tapOn(tester, find.byKey(const Key('part-note-every')));
      await save(tester);
      expect(find.textContaining('longer than 200'), findsOneWidget);
      await tapOn(tester, find.text('Cancel'));
      expect(await stored(tester, app), notes);
      await app.dispose(tester);
    },
  );

  testWidgets('an empty new note changes nothing', (tester) async {
    final app = await open(tester);
    await tapOn(tester, find.byKey(const ValueKey('part-note-add-verse|1|1')));
    await save(tester);
    final rows = await tester.runAsync(
      () => app.db.select(app.db.personalOverlays).get(),
    );
    expect(rows, isEmpty);
    await app.dispose(tester);
  });

  testWidgets('the words are inserted at the cursor', (tester) async {
    final app = await open(tester);
    await tapOn(tester, find.byKey(const ValueKey('part-note-add-verse|1|1')));
    await tapOn(tester, find.byKey(const ValueKey('part-note-word-Break')));
    await tapOn(tester, find.byKey(const ValueKey('part-note-word-louder')));
    await save(tester);
    expect(await stored(tester, app), {'verse|1|1': 'Break louder'});
    await app.dispose(tester);
  });

  testWidgets('deleted with an undo', (tester) async {
    final app = await open(tester, notes: const PartNotes({'chorus||2': 'X'}));
    await tapOn(tester, find.byKey(const ValueKey('part-note-chorus||2')));
    await tapOn(tester, find.byKey(const Key('part-note-delete')));
    expect(await stored(tester, app), isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await stored(tester, app), {'chorus||2': 'X'});
    await app.dispose(tester);
  });

  testWidgets('the beat goes on and the pedal turns nothing while writing', (
    tester,
  ) async {
    final app = await open(tester);
    await tester.tap(find.byKey(const Key('large-beat-toggle')));
    await tester.pump(const Duration(milliseconds: 100));
    final loops = app.clickOutput.loops.length;
    expect(loops, 1);
    await tester.tap(find.byKey(const ValueKey('part-note-add-verse|1|1')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('part-note-dialog')), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('1 / 2'), findsOneWidget);
    expect(app.clickOutput.loops, hasLength(loops));
    expect(find.text('Stop the beat'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('large-beat-toggle')));
    await tester.pump(const Duration(milliseconds: 600));
    await app.dispose(tester);
  });

  testWidgets('notes without their part at the end, with its name', (
    tester,
  ) async {
    final app = await open(
      tester,
      notes: const PartNotes({
        'bridge': 'Toms',
        'chorus||3': 'Stop',
        'other:coda||1': 'Ring out',
      }),
    );
    expect(find.text('Notes without their part'), findsOneWidget);
    for (final text in ['Bridge (all)', 'Chorus, pass 3', 'Coda']) {
      expect(find.text(text), findsOneWidget);
    }
    // One for every part has no place to be moved to.
    await tapOn(tester, find.byKey(const ValueKey('part-note-bridge')));
    expect(find.byKey(const Key('part-note-every')), findsNothing);
    await write(tester, 'Toms only');
    await save(tester);
    // The other can become one for every chorus.
    await tapOn(tester, find.byKey(const ValueKey('part-note-chorus||3')));
    await tapOn(tester, find.byKey(const Key('part-note-every')));
    await save(tester);
    expect(await stored(tester, app), {
      'bridge': 'Toms only',
      'chorus': 'Stop',
      'other:coda||1': 'Ring out',
    });
    await app.dispose(tester);
  });

  for (final language in ['de', 'fr']) {
    testWidgets('fits on a small phone with large text ($language)', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final app = await open(
        tester,
        size: const Size(360, 640),
        language: language,
        notes: PartNotes({'verse|1|1': 'W' * 60, 'chorus': 'Ride'}),
      );
      // Taller than the map: the top of the note is on the screen.
      final note = find.byKey(const ValueKey('part-note-verse|1|1'));
      await tester.ensureVisible(note);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getTopLeft(note) + const Offset(12, 12));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('part-note-dialog')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await app.dispose(tester);
    });
  }

  testWidgets('touch targets of at least 48', (tester) async {
    final app = await open(
      tester,
      notes: const PartNotes({'chorus||1': 'Break'}),
    );
    for (final key in ['part-note-chorus||1', 'part-note-add-verse|1|1']) {
      final size = tester.getSize(find.byKey(ValueKey(key)));
      expect(size.shortestSide, greaterThanOrEqualTo(48), reason: key);
    }
    await app.dispose(tester);
  });
}
