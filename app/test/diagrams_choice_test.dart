import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/render/chord_diagram.dart';
import 'package:setding/ui/songs/song_screen.dart';

import 'test_app.dart';

/// The chord diagrams of a song shown or hidden as a personal adjustment
/// (ADR-0006, #1501), from the ⋮ menu of live mode and the personal panel.
void main() {
  const chords = '{title: X}\n[C]one [G]two [Am]three';

  Future<void> toggleInLive(WidgetTester tester, String label) async {
    await tester.tap(find.byKey(const Key('live-more')));
    await tester.pumpAndSettle();
    expect(find.text(label), findsOneWidget);
    await tester.tap(find.byKey(const Key('live-diagrams')));
    await tester.pumpAndSettle();
  }

  testWidgets('the live menu shows and hides the diagrams of the song', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final source in [chords, '{title: Y}\nNo chords here']) {
        final id = await app.songs.createSong(source: source);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    final id = items.first.song!.id;
    Future<bool?> stored() async =>
        (await tester.runAsync(() => app.songs.getOverlay(id)))!.diagrams;

    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    // The setting of the device: no diagrams.
    expect(find.byType(ChordDiagramView), findsNothing);

    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await toggleInLive(tester, 'Show chord diagrams');
    expect(find.byType(ChordDiagramView), findsNWidgets(3));
    expect(await stored(), isTrue);

    // Hidden again is what the device shows: no choice of the song.
    await toggleInLive(tester, 'Hide chord diagrams');
    expect(find.byType(ChordDiagramView), findsNothing);
    expect(await stored(), isNull);

    // A song without chords has no diagrams to show.
    await tester.fling(find.byType(PageView), const Offset(-600, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.textContaining('No chords here'), findsOneWidget);
    // The turn closed the controls (#1660).
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('live-more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-diagrams')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('hides the diagrams of the device for one song in live mode', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'diagrams': 'bottom'},
    );
    final id = (await tester.runAsync(
      () => app.songs.createSong(source: chords),
    ))!;
    final song = (await tester.runAsync(() => app.songs.getSong(id)))!;
    await tester.pumpWidget(
      app.build(home: LiveScreen(items: [LiveItem.song(song)])),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChordDiagramView), findsNWidgets(3));

    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await toggleInLive(tester, 'Hide chord diagrams');
    expect(find.byType(ChordDiagramView), findsNothing);
    final overlay = await tester.runAsync(() => app.songs.getOverlay(id));
    expect(overlay!.diagrams, isFalse);
    await app.dispose(tester);
  });

  testWidgets('no entry for an instrument without diagrams', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', 'instrument': 'vocals'},
    );
    final id = (await tester.runAsync(
      () => app.songs.createSong(source: chords),
    ))!;
    final song = (await tester.runAsync(() => app.songs.getSong(id)))!;
    await tester.pumpWidget(
      app.build(home: LiveScreen(items: [LiveItem.song(song)])),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('live-more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('live-diagrams')), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the personal panel of the song has the same choice, which '
      'counts as an adjustment', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final id = (await tester.runAsync(
      () => app.songs.createSong(source: chords),
    ))!;
    Future<bool?> stored() async =>
        (await tester.runAsync(() => app.songs.getOverlay(id)))!.diagrams;
    bool badge() => tester
        .widget<Badge>(
          find.descendant(
            of: find.byKey(const Key('open-personal-adjustments')),
            matching: find.byType(Badge),
          ),
        )
        .isLabelVisible;

    await tester.pumpWidget(app.build(home: SongScreen(songId: id)));
    await tester.pumpAndSettle();
    expect(find.byType(ChordDiagramView), findsNothing);
    expect(badge(), isFalse);

    await tester.tap(find.byTooltip('Personal adjustments'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('diagrams-chip')));
    await tester.pumpAndSettle();
    expect(find.byType(ChordDiagramView), findsNWidgets(3));
    expect(await stored(), isTrue);
    expect(badge(), isTrue);

    await tester.tap(find.text('Reset personal adjustments'));
    await tester.pumpAndSettle();
    expect(find.byType(ChordDiagramView), findsNothing);
    expect(await stored(), isNull);
    expect(badge(), isFalse);
    await app.dispose(tester);
  });
}
