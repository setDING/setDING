import 'package:chordpro/chordpro.dart' hide Key;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/live/live_hidden_parts.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

/// Hidden parts named in the header of live mode and shown for now (#1981).
void main() {
  const source =
      '{title: Seq}\n{x_sequence: V1, C}\n'
      '{sov}\nfirst verse\n{eov}\n{soc: Chorus}\nthe chorus\n{eoc}\n'
      '{sob}\nthe bridge\n{eob}\n{soc: Chorus}\nthe chorus\n{eoc}\n';
  const plain = '{title: Plain}\n{sov}\nonly verse\n{eov}\n';
  const hiding = {
    'language': 'en',
    'showOutsideSequence': false,
    'repeatedChorusOnce': true,
  };
  final chip = find.byKey(const Key('hidden-parts'));
  final entry = find.byKey(const Key('live-hidden-parts'));

  Future<void> show(WidgetTester tester, TestApp app, List<LiveItem> items) =>
      tester
          .pumpWidget(
            app.build(
              home: LiveScreen(key: UniqueKey(), items: items),
            ),
          )
          .then((_) => tester.pumpAndSettle());

  Future<List<LiveItem>> createSongs(
    WidgetTester tester,
    TestApp app,
    List<String> sources,
  ) async => (await tester.runAsync(
    () async => [
      for (final source in sources)
        LiveItem.song(
          (await app.songs.getSong(
            await app.songs.createSong(source: source),
          ))!,
        ),
    ],
  ))!;

  Future<void> openMore(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('live-more')));
    await tester.pumpAndSettle();
  }

  test('names the parts outside the sequence and the repeated choruses', () {
    HiddenParts of({bool keepOutside = false, bool chorusOnce = true}) =>
        HiddenParts.of(
          parseChordPro(source),
          sequence: 'V1, C',
          keepOutside: keepOutside,
          chorusOnce: chorusOnce,
        );
    expect(of().outside, ['B']);
    expect(of().choruses, 1);
    expect(of().count, 2);
    expect(of(keepOutside: true).outside, isEmpty);
    expect(of(keepOutside: true).choruses, 1);
    expect(of(chorusOnce: false).choruses, 0);
    expect(of(keepOutside: true, chorusOnce: false).isEmpty, isTrue);
  });

  testWidgets('the chip shows the hidden parts and hides them again', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: hiding);
    final items = await createSongs(tester, app, [source, plain]);
    await show(tester, app, items);
    expect(find.text('2 parts hidden: B, Chorus (repeated)'), findsOneWidget);
    expect(find.textContaining('the bridge'), findsNothing);
    expect(find.textContaining('the chorus'), findsOneWidget);
    expect(tester.getSize(chip).height, greaterThanOrEqualTo(48));

    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      find.text('2 hidden parts shown: B, Chorus (repeated)'),
      findsOneWidget,
    );
    expect(find.textContaining('the chorus'), findsNWidgets(2));
    // As with the setting, a part outside the sequence comes back dimmed.
    expect(
      find.ancestor(
        of: find.textContaining('the bridge'),
        matching: find.byKey(const ValueKey('dimmed-section')),
      ),
      findsOneWidget,
    );
    // The tap neither turned the page nor opened the controls.
    expect(find.byKey(const Key('live-more')), findsNothing);
    // Only for now: the settings stay.
    final settings = ProviderScope.containerOf(
      tester.element(find.byType(LiveScreen)),
    ).read(settingsProvider);
    expect(settings.showOutsideSequence, isFalse);
    expect(settings.repeatedChorusOnce, isTrue);

    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.textContaining('the bridge'), findsNothing);

    // Shown until live mode is left: opened again, they are hidden.
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.textContaining('the bridge'), findsOneWidget);
    await show(tester, app, items);
    expect(find.textContaining('the bridge'), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the More menu shows and hides them, only where any are', (
    tester,
  ) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: hiding);
    final items = await createSongs(tester, app, [source, plain]);
    await show(tester, app, items);
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await openMore(tester);
    expect(find.text('Show hidden parts'), findsOneWidget);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.textContaining('the bridge'), findsOneWidget);
    await openMore(tester);
    expect(find.text('Hide parts again'), findsOneWidget);
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.textContaining('the bridge'), findsNothing);

    // A song that hides nothing has neither chip nor entry.
    await show(tester, app, [items.last]);
    expect(chip, findsNothing);
    await tester.tapAt(tester.getCenter(find.byType(PageView)));
    await tester.pumpAndSettle();
    await openMore(tester);
    expect(entry, findsNothing);
    await app.dispose(tester);
  });

  testWidgets('on a phone the number stays when the names are cut off', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: hiding);
    final parts = [
      for (final name in ['Coda', 'Prayer', 'Reading', 'Vamp', 'Ending'])
        '{start_of_verse: $name}\n$name text\n{end_of_verse}\n',
    ].join();
    final items = await createSongs(tester, app, ['$source$parts']);
    await show(tester, app, items);
    expect(find.textContaining('7 parts hidden: '), findsOneWidget);
    expect(tester.getRect(chip).right, lessThanOrEqualTo(360));
    expect(tester.takeException(), isNull);
    await app.dispose(tester);
  });
}
