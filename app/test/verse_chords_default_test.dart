import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/database.dart' show VerseChords;
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/settings_screen.dart';
import 'package:setding/ui/songs/song_screen.dart';

import 'test_app.dart';

/// The setting of the device for the chords in verses and stacked choruses,
/// which a song without an own choice follows (ADR-0040, #1493).
void main() {
  const twoVerses =
      '{title: X}\n{start_of_verse: Verse 1}\n[G]First line\n'
      '{end_of_verse}\n{start_of_verse: Verse 2}\n'
      '[Em]Second line\n{end_of_verse}';

  bool badge(WidgetTester tester) => tester
      .widget<Badge>(
        find.descendant(
          of: find.byKey(const Key('open-personal-adjustments')),
          matching: find.byType(Badge),
        ),
      )
      .isLabelVisible;

  Future<void> choose(WidgetTester tester, String mode) async {
    await tester.tap(find.byKey(const Key('verse-chords-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('verse-chords-$mode')));
    await tester.pumpAndSettle();
  }

  testWidgets('a song without an own choice follows the device, and its own '
      'choice wins', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'verseChords': 'first'},
    );
    final id = (await tester.runAsync(
      () => app.songs.createSong(source: twoVerses),
    ))!;
    Future<VerseChords?> stored() async =>
        (await tester.runAsync(() => app.songs.getOverlay(id)))!.verseChords;

    await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
    await tester.pumpAndSettle();
    // The setting of the device: verse 2 without its chords, and that is
    // no adjustment of the song.
    expect(find.text('Em'), findsNothing);
    expect(find.text('G'), findsOneWidget);
    expect(badge(tester), isFalse);

    await tester.tap(find.byTooltip('Personal adjustments'));
    await tester.pumpAndSettle();
    expect(find.text('Chords in verse 1 only'), findsOneWidget);
    // All chords for this song only: a choice against the device.
    await choose(tester, 'all');
    expect(find.text('Em'), findsOneWidget);
    expect(await stored(), VerseChords.all);
    expect(badge(tester), isTrue);

    // Back to what the device has: no choice of the song any more.
    await choose(tester, 'first');
    expect(find.text('Em'), findsNothing);
    expect(await stored(), isNull);
    expect(badge(tester), isFalse);

    // The reset returns to the setting of the device.
    await choose(tester, 'all');
    await tester.tap(find.text('Reset personal adjustments'));
    await tester.pumpAndSettle();
    expect(find.text('Em'), findsNothing);
    expect(await stored(), isNull);
    await app.dispose(tester);
  });

  testWidgets('choruses follow the device, and a song can turn them off', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'stackedChoruses': true},
    );
    final id = (await tester.runAsync(
      () => app.songs.createSong(
        source:
            '{title: X}\n{soc}\n[G]Sing it [D]loud\n{eoc}\n'
            '{sov}\n[A]Verse\n{eov}\n{soc}\n[G]Sing it [D]soft\n{eoc}',
      ),
    ))!;
    await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
    await tester.pumpAndSettle();
    expect(find.text('G'), findsOneWidget);
    expect(badge(tester), isFalse);

    await tester.tap(find.byTooltip('Personal adjustments'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('verse-chords-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxMenuButton));
    await tester.pumpAndSettle();
    expect(find.text('G'), findsNWidgets(2));
    final overlay = await tester.runAsync(() => app.songs.getOverlay(id));
    expect(overlay!.stackedChoruses, isFalse);
    expect(badge(tester), isTrue);
    await app.dispose(tester);
  });

  testWidgets('live mode follows the device and offers the choice only '
      'where it changes the song', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'verseChords': 'first'},
    );
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final source in [twoVerses, '{title: Y}\n{sov}\n[G]Only\n{eov}']) {
        final id = await app.songs.createSong(source: source);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    expect(find.text('Em'), findsNothing);
    expect(find.textContaining('Second line'), findsOneWidget);

    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await choose(tester, 'all');
    expect(find.text('Em'), findsOneWidget);
    final id = items.first.song!.id;
    expect(
      (await tester.runAsync(() => app.songs.getOverlay(id)))!.verseChords,
      VerseChords.all,
    );

    // A song with one verse: nothing to choose, whatever the device has.
    await tester.fling(find.byType(PageView), const Offset(-600, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.text('Only'), findsOneWidget);
    expect(find.byKey(const Key('verse-chords-button')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the settings of this device have both options', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build(home: const SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-category-live')));
    await tester.pumpAndSettle();

    final verses = find.byKey(const Key('settings-verse-chords'));
    await tester.ensureVisible(verses);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: verses, matching: find.text('Verses stacked')),
    );
    await tester.pumpAndSettle();
    expect(app.prefs.getString('verseChords'), 'stacked');

    final choruses = find.byKey(const Key('settings-stacked-choruses'));
    await tester.ensureVisible(choruses);
    await tester.pumpAndSettle();
    await tester.tap(choruses);
    await tester.pumpAndSettle();
    expect(app.prefs.getBool('stackedChoruses'), isTrue);
    await app.dispose(tester);
  });
}
