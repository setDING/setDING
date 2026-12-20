import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/l10n/generated/app_localizations.dart';
import 'package:setding/ui/songs/song_list.dart';

/// The index bar beside the song list (#1901).
void main() {
  /// 10 songs per letter A–Z, of different heights.
  final letters = [for (var c = 0; c < 26; c++) String.fromCharCode(65 + c)];
  final sections = [for (final l in letters) ...List.filled(10, l)];

  Future<void> pump(WidgetTester tester, List<String?> sections) async {
    tester.view.physicalSize = const Size(600, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SongListView(
            sections: sections,
            tile: (i) => SizedBox(
              height: 48.0 + (i % 3) * 24,
              child: Text('song $i', key: ValueKey('song-$i')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The top of the list's viewport.
  double top(WidgetTester tester) =>
      tester.getTopLeft(find.byType(ListView)).dy;

  Finder header(String label) => find.ancestor(
    of: find.text(label),
    matching: find.byKey(const ValueKey('song-section-header')),
  );

  test('too many sections collapse to their initials', () {
    final artists = [
      (label: 'ABBA', row: 0),
      (label: 'Adele', row: 2),
      (label: 'Beatles', row: 4),
      (label: 'Ärzte', row: 6),
      (label: '10cc', row: 8),
    ];
    expect(songIndexEntries(artists, 5), artists);
    expect(songIndexEntries(artists, 4), [
      (label: 'A', row: 0),
      (label: 'B', row: 4),
      (label: 'A', row: 6),
      (label: '#', row: 8),
    ]);
  });

  testWidgets('a divider sets every section but the first apart (#1917)', (
    tester,
  ) async {
    await pump(tester, ['A', 'A', 'B', 'C']);
    Finder divider(String label) => find.descendant(
      of: header(label),
      matching: find.byKey(const Key('section-divider')),
    );
    expect(divider('A'), findsNothing);
    expect(divider('B'), findsOneWidget);
    expect(divider('C'), findsOneWidget);
  });

  testWidgets('a tap on a letter jumps to its section', (tester) async {
    await pump(tester, sections);
    expect(find.byKey(const ValueKey('song-index-bar')), findsOneWidget);
    for (final letter in ['T', 'C', 'Z', 'M', 'A']) {
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('song-index-bar')),
          matching: find.text(letter),
        ),
      );
      await tester.pumpAndSettle();
      final last = letter == 'Z';
      if (last) {
        // The end of the list cannot scroll to the top.
        expect(header('Z'), findsOneWidget);
      } else {
        expect(
          tester.getTopLeft(header(letter)).dy,
          top(tester),
          reason: letter,
        );
      }
    }
  });

  testWidgets('a drag along the bar shows the letter in a bubble', (
    tester,
  ) async {
    await pump(tester, sections);
    final bar = tester.getRect(find.byKey(const ValueKey('song-index-bar')));
    final gesture = await tester.startGesture(
      Offset(bar.center.dx, bar.top + 2),
    );
    await tester.pump();
    final bubble = find.byKey(const ValueKey('song-index-bubble'));
    expect(
      find.descendant(of: bubble, matching: find.text('A')),
      findsOneWidget,
    );
    // Down to the entry of K (the eleventh of 26).
    await gesture.moveTo(
      Offset(bar.center.dx, bar.top + bar.height * 10.5 / 26),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: bubble, matching: find.text('K')),
      findsOneWidget,
    );
    expect(tester.getTopLeft(header('K')).dy, top(tester));
    await gesture.up();
    await tester.pump();
    expect(bubble, findsNothing);
  });

  testWidgets('each entry has a label for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, sections);
    expect(find.bySemanticsLabel('Jump to Q'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('no bar with fewer than two sections', (tester) async {
    await pump(tester, List.filled(30, 'A'));
    expect(find.byKey(const ValueKey('song-index-bar')), findsNothing);
    await pump(tester, List.filled(30, null));
    expect(find.byKey(const ValueKey('song-index-bar')), findsNothing);
  });
}
