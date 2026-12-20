import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart';
import 'package:setding/data/song_drafts.dart';
import 'package:setding/data/song_repository.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// Saving keeps the editor open, and unsaved text survives as a draft on
/// the device (#1860).
void main() {
  const saved = '{title: T}\n';
  const changed = '{title: T}\n[G]la\n';

  Future<(TestApp, String)> setUpSong(WidgetTester tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    addTearDown(() => app.dispose(tester));
    final id = (await tester.runAsync(
      () => app.songs.createSong(source: saved),
    ))!;
    return (app, id);
  }

  Future<void> open(
    WidgetTester tester,
    TestApp app, {
    String? id,
    String source = saved,
  }) async {
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => SongEditorScreen(
                    songId: id,
                    initialSource: id == null ? null : source,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  TextEditingController text(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!;

  Future<SongDraft?> draft(WidgetTester tester, TestApp app, String? id) =>
      tester.runAsync<SongDraft?>(() => app.songs.getDraft(id));

  Future<void> save(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('saving keeps the editor open with its undo history', (
    tester,
  ) async {
    final (app, id) = await setUpSong(tester);
    await open(tester, app, id: id);
    // The undo history records the text after a short pause.
    await tester.tap(find.byType(TextField));
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextField), changed);
    await tester.pump(const Duration(seconds: 1));
    final selection = text(tester).selection;

    await save(tester);
    expect(
      (await tester.runAsync(() => app.songs.getSong(id)))!.chordproSource,
      changed,
    );
    expect(find.byType(SongEditorScreen), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
    expect(text(tester).selection, selection);
    final undo = find.widgetWithIcon(IconButton, Icons.undo);
    expect(tester.widget<IconButton>(undo).onPressed, isNotNull);

    // Nothing unsaved: Esc leaves without asking.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(SongEditorScreen), findsNothing);
  });

  testWidgets('a new song is created once, later saves update it', (
    tester,
  ) async {
    final (app, id) = await setUpSong(tester);
    await open(tester, app);
    await tester.enterText(find.byType(TextField), '{title: New}\n[C]a\n');
    await tester.pump(const Duration(seconds: 1));
    await save(tester);
    expect(find.text('Edit song'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '{title: New}\n[C]ab\n');
    await tester.pump(const Duration(seconds: 1));
    await save(tester);

    final songs = (await tester.runAsync(() => app.songs.watchSongs().first))!;
    final others = songs.where((s) => s.id != id).toList();
    expect(others.single.chordproSource, '{title: New}\n[C]ab\n');
    expect(await draft(tester, app, null), isNull);
    expect(await draft(tester, app, others.single.id), isNull);
  });

  testWidgets('unsaved text is kept and offered again', (tester) async {
    final (app, id) = await setUpSong(tester);
    await open(tester, app, id: id);
    await tester.enterText(find.byType(TextField), changed);
    await tester.pump(editorDraftDelay);
    await tester.pumpAndSettle();
    expect((await draft(tester, app, id))!.source, changed);

    // The app ends without the editor being closed.
    await tester.pumpWidget(const SizedBox());
    await open(tester, app, id: id);
    expect(find.text('Restore unsaved text?'), findsOneWidget);
    expect(find.textContaining('The song has changed'), findsNothing);
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();
    expect(text(tester).text, changed);

    await save(tester);
    expect(await draft(tester, app, id), isNull);
  });

  testWidgets('a draft can be discarded and says when the song changed', (
    tester,
  ) async {
    final (app, id) = await setUpSong(tester);
    await tester.runAsync(
      () => app.songs.saveDraft(id, source: changed, baseSource: 'older'),
    );
    await open(tester, app, id: id);
    expect(find.textContaining('The song has changed since'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(text(tester).text, saved);
    expect(await draft(tester, app, id), isNull);
  });

  testWidgets('discarding the changes removes the draft', (tester) async {
    final (app, id) = await setUpSong(tester);
    await open(tester, app, id: id);
    await tester.enterText(find.byType(TextField), changed);
    await tester.pump(editorDraftDelay);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-action')));
    await tester.pumpAndSettle();
    expect(find.byType(SongEditorScreen), findsNothing);
    expect(await draft(tester, app, id), isNull);
  });

  testWidgets('a change made elsewhere meanwhile is not lost silently', (
    tester,
  ) async {
    final (app, id) = await setUpSong(tester);
    await open(tester, app, id: id);
    await tester.enterText(find.byType(TextField), changed);
    await tester.pump(const Duration(seconds: 1));
    const other = '{title: T}\nother\n';
    await tester.runAsync(() => app.songs.updateSource(id, other));
    Future<String> stored() async =>
        (await tester.runAsync(() => app.songs.getSong(id)))!.chordproSource;

    await save(tester);
    expect(find.text('Song changed in the meantime'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await stored(), other);

    await save(tester);
    await tester.tap(find.text('Overwrite'));
    await tester.pumpAndSettle();
    expect(await stored(), changed);
  });

  testWidgets('drafts belong to one person', (tester) async {
    final (app, id) = await setUpSong(tester);
    final other = SongRepository(app.db, app.songs.storage, userId: 'ann');
    await tester.runAsync(
      () => other.saveDraft(id, source: changed, baseSource: saved),
    );
    await open(tester, app, id: id);
    expect(find.byType(AlertDialog), findsNothing);
  });
}
