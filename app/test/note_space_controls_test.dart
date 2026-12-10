import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart' show NoteSpace;
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/settings_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';

import 'test_app.dart';

/// Choosing the space for notes below the sequence (ADR-0082, #1716): in
/// the Font menu of live mode, in the personal adjustments of a song and as
/// the personal default in the settings.
void main() {
  const source = '{title: Short}\n[C]Hello [G]there';

  Future<String> createSong(WidgetTester tester, TestApp app) async =>
      (await tester.runAsync(() => app.songs.createSong(source: source)))!;

  Future<NoteSpace?> chosen(
    WidgetTester tester,
    TestApp app,
    String id,
  ) async => (await tester.runAsync(() => app.songs.getOverlay(id)))!.noteSpace;

  testWidgets('the Font menu of live mode chooses the space for the song', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'noteSpace': 'small'},
    );
    final id = await createSong(tester, app);
    final song = (await tester.runAsync(() => app.songs.getSong(id)))!;
    await tester.pumpWidget(
      app.build(home: LiveScreen(items: [LiveItem.song(song)])),
    );
    await tester.pumpAndSettle();

    Future<void> choose(NoteSpace space) async {
      if (find.byKey(const Key('live-font')).evaluate().isEmpty) {
        await tester.tapAt(tester.getCenter(find.byType(PageView)));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byKey(const Key('live-font')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('live-note-space')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('live-note-space-${space.name}')));
      await tester.pumpAndSettle();
    }

    await choose(NoteSpace.large);
    expect(await chosen(tester, app, id), NoteSpace.large);
    // The size of the setting is no choice of the song.
    await choose(NoteSpace.small);
    expect(await chosen(tester, app, id), isNull);
    await choose(NoteSpace.none);
    expect(await chosen(tester, app, id), NoteSpace.none);
    await app.dispose(tester);
  });

  testWidgets('the personal adjustments choose it, follow the setting and '
      'reset it', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final id = await createSong(tester, app);
    await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Personal adjustments'));
    await tester.pumpAndSettle();
    expect(find.text('Space for notes: None'), findsOneWidget);

    await tester.tap(find.byKey(const Key('note-space-button')));
    await tester.pumpAndSettle();
    expect(find.text('As in the settings (None)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('note-space-large')));
    await tester.pumpAndSettle();
    expect(find.text('Space for notes: Large'), findsOneWidget);
    expect(await chosen(tester, app, id), NoteSpace.large);

    await tester.tap(find.text('Reset personal adjustments'));
    await tester.pumpAndSettle();
    expect(find.text('Space for notes: None'), findsOneWidget);
    expect(await chosen(tester, app, id), isNull);
    await app.dispose(tester);
  });

  testWidgets('the settings choose the default', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-category-live')));
    await tester.pumpAndSettle();

    final tile = find.byKey(const Key('settings-note-space'));
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: tile, matching: find.text('Large')));
    await tester.pumpAndSettle();
    // A personal setting: stored with the account, not on the device.
    expect(
      tester
          .widget<SegmentedButton<NoteSpace>>(
            find.descendant(
              of: tile,
              matching: find.byType(SegmentedButton<NoteSpace>),
            ),
          )
          .selected,
      {NoteSpace.large},
    );
    expect(app.prefs.getString('noteSpace'), isNull);
    await app.dispose(tester);
  });
}
