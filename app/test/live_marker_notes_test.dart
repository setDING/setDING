import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/marker_icons.dart';
import 'package:setding/data/set_repository.dart';
import 'package:setding/ui/live/live_loader.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

/// The notes of a set marker in live mode (ADR-0087, #1817).
void main() {
  final notes = find.byKey(const Key('marker-notes'));
  final long = [for (var i = 1; i <= 60; i++) 'Line $i of the reading']
      .join('\n');

  Future<TestApp> open(
    WidgetTester tester,
    List<LiveItem> items, {
    Map<String, Object> prefs = const {},
  }) async {
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    return app;
  }

  ScrollPosition position(WidgetTester tester) =>
      Scrollable.of(tester.element(notes)).position;

  testWidgets('a marker with notes shows them below its small title', (
    tester,
  ) async {
    useTabletSize(tester);
    const text = 'The LORD is my shepherd;\n\nI shall not want.';
    final app = await open(tester, const [
      LiveItem.marker(MarkerIcons.microphone, 'Reading', details: text),
      LiveItem.marker(MarkerIcons.breakIcon, 'Coffee'),
    ]);
    expect(tester.widget<Text>(notes).data, text);
    final page = find.byType(PageView);
    final title = find.descendant(of: page, matching: find.text('Reading'));
    expect(title, findsOneWidget);
    expect(
      tester.getBottomLeft(title).dy,
      lessThan(tester.getTopLeft(notes).dy),
    );
    // A short text is one page: the next turn goes on.
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(notes, findsNothing);
    expect(
      find.descendant(of: page, matching: find.text('Coffee')),
      findsOneWidget,
    );
    await app.dispose(tester);
  });

  for (final pedal in [true, false]) {
    testWidgets('turns go to the end of long notes before the next item, and '
        'back (${pedal ? 'page turner' : 'taps'})', (tester) async {
      useTabletSize(tester);
      final app = await open(tester, [
        LiveItem.marker(MarkerIcons.microphone, 'Reading', details: long),
        const LiveItem.marker(MarkerIcons.breakIcon, 'Coffee'),
      ]);
      Future<void> turn({required bool forward}) async {
        final page = tester.getRect(find.byType(PageView));
        pedal
            ? await tester.sendKeyEvent(
                forward
                    ? LogicalKeyboardKey.pageDown
                    : LogicalKeyboardKey.pageUp,
              )
            : await tester.tapAt(
                Offset(
                  forward ? page.right - 20 : page.left + 20,
                  page.center.dy,
                ),
              );
        await tester.pumpAndSettle();
      }

      expect(position(tester).pixels, 0);
      var turns = 0;
      while (position(tester).pixels < position(tester).maxScrollExtent - 2) {
        final before = position(tester).pixels;
        await turn(forward: true);
        expect(notes, findsOneWidget);
        expect(position(tester).pixels, greaterThan(before));
        // Never further than the screen: no line is skipped.
        expect(
          position(tester).pixels - before,
          lessThan(position(tester).viewportDimension),
        );
        expect(++turns, lessThan(20));
      }
      expect(turns, greaterThan(1));
      await turn(forward: true);
      final coffee = find.descendant(
        of: find.byType(PageView),
        matching: find.text('Coffee'),
      );
      expect(coffee.hitTestable(), findsOneWidget);

      await turn(forward: false);
      expect(coffee.hitTestable(), findsNothing);
      while (position(tester).pixels > 2) {
        await turn(forward: false);
        expect(++turns, lessThan(40));
      }
      await app.dispose(tester);
    });
  }

  testWidgets('the notes follow the font size of the songs', (tester) async {
    useTabletSize(tester);
    final sizes = <double>[];
    for (final size in [16.0, 28.0]) {
      final app = await open(
        tester,
        const [LiveItem.marker(null, 'Reading', details: 'Text')],
        prefs: {'fontSize': size},
      );
      sizes.add(tester.widget<Text>(notes).style!.fontSize!);
      await app.dispose(tester);
    }
    expect(sizes, [16 * 1.25, 28 * 1.25]);
  });

  testWidgets('the notes fit a phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await open(tester, [
      LiveItem.marker(
        MarkerIcons.microphone,
        'Reading of the psalm',
        details: 'Averyveryveryverylongwordwithoutanyspaces ' * 20,
      ),
    ]);
    expect(notes, findsOneWidget);
    expect(tester.takeException(), isNull);
    await app.dispose(tester);
  });

  testWidgets('live mode loads the notes of a set', (tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    late ProviderContainer container;
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) {
            container = ProviderScope.containerOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    final items = (await tester.runAsync(() async {
      final SetRepository sets = app.sets;
      final set = await sets.createSet(name: 'Service');
      await sets.addMarker(
        set,
        MarkerIcons.microphone,
        'Reading',
        details: 'Psalm 23',
      );
      return (await loadLiveSet(container, set)).items;
    }))!;
    expect(items.single.details, 'Psalm 23');
    // Kept when the order is changed in live mode (#1732).
    expect(items.single.withSetPosition(3).details, 'Psalm 23');
    await app.dispose(tester);
  });
}
