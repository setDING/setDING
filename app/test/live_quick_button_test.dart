import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/live/live_screen.dart';
import 'package:setding/ui/settings_screen.dart';

import 'test_app.dart';

/// The quick button of live mode with own actions (#2097, ADR-0007).
void main() {
  const button = Key('live-quick-button');
  Finder action(LiveQuickAction a) =>
      find.byKey(ValueKey('live-quick-${a.name}'));

  Future<TestApp> open(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    Size? size,
    List<String> sources = const [
      '{title: First}\n{key: C}\n{tempo: 120}\n[C]One',
      '{title: Second}\n{key: D}\n[D]Two',
    ],
  }) async {
    if (size == null) {
      useTabletSize(tester);
    } else {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
    }
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final source in sources) {
        final id = await app.songs.createSong(source: source);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => LiveScreen(items: items),
                ),
              ),
              child: const Text('Play'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    return app;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  void expectItem(int number) => expect(find.text('$number / 2'), findsOne);

  testWidgets('opens the standard actions at the bottom right', (tester) async {
    final app = await open(tester);
    final stage = tester.getRect(find.byType(PageView));
    final rect = tester.getRect(find.byKey(button));
    expect(rect.right, stage.right - 16);
    expect(rect.bottom, stage.bottom - 24);
    expect(action(LiveQuickAction.leave), findsNothing);

    await tap(tester, find.byKey(button));
    for (final a in AppSettings.defaultLiveQuickActions) {
      expect(action(a), findsOne);
    }
    // The way out is the furthest from the button.
    expect(
      tester.getCenter(action(LiveQuickAction.leave)).dy,
      lessThan(tester.getCenter(action(LiveQuickAction.controls)).dy),
    );

    await tap(tester, action(LiveQuickAction.controls));
    expect(find.byKey(const Key('live-top-bar')), findsOne);
    // The control bar takes its place.
    expect(find.byKey(button), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('the actions are icons, with their names if wanted', (
    tester,
  ) async {
    final overview = action(LiveQuickAction.overview);
    final name = find.descendant(
      of: overview,
      matching: find.text('Set overview'),
    );
    var app = await open(tester);
    await tap(tester, find.byKey(button));
    expect(name, findsNothing);
    // In one line with the button; the name shows on a long press.
    expect(
      tester.getRect(overview).size,
      tester.getRect(find.byKey(button)).size,
    );
    expect(find.byTooltip('Set overview'), findsOne);
    await app.dispose(tester);

    app = await open(tester, prefs: {'liveQuickLabels': true});
    await tap(tester, find.byKey(button));
    expect(name, findsOne);
    await tap(tester, action(LiveQuickAction.leave));
    expect(find.byType(LiveScreen), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('leaves live mode', (tester) async {
    final app = await open(tester);
    await tap(tester, find.byKey(button));
    await tap(tester, action(LiveQuickAction.leave));
    expect(find.byType(LiveScreen), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('a single action is triggered directly', (tester) async {
    final app = await open(tester, prefs: {'liveQuickActions': 'leave'});
    expect(find.byTooltip('Exit live mode'), findsOne);
    await tap(tester, find.byKey(button));
    expect(find.byType(LiveScreen), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('a near miss does not turn the page', (tester) async {
    final app = await open(tester);
    final rect = tester.getRect(find.byKey(button));
    for (final near in [
      rect.centerLeft - const Offset(10, 0),
      rect.topCenter - const Offset(0, 10),
      rect.centerRight + const Offset(10, 0),
      rect.bottomCenter + const Offset(0, 10),
    ]) {
      await tester.tapAt(near);
      await tester.pumpAndSettle();
      expectItem(1);
    }
    // Further away it does.
    await tester.tapAt(rect.topCenter - const Offset(0, 60));
    await tester.pumpAndSettle();
    expectItem(2);
    await app.dispose(tester);
  });

  testWidgets('a swipe that starts on the button turns', (tester) async {
    final app = await open(tester);
    await tester.fling(find.byKey(button), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expectItem(2);
    await app.dispose(tester);
  });

  testWidgets('a tap beside, a turn, Escape and back close the actions', (
    tester,
  ) async {
    final app = await open(tester);
    final leave = action(LiveQuickAction.leave);
    final stage = tester.getRect(find.byType(PageView));

    await tap(tester, find.byKey(button));
    await tester.tapAt(stage.centerRight - const Offset(20, 100));
    await tester.pumpAndSettle();
    expect(leave, findsNothing);
    expectItem(1);

    await tap(tester, find.byKey(button));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(leave, findsNothing);
    expect(find.byType(LiveScreen), findsOne);

    await tap(tester, find.byKey(button));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(leave, findsNothing);
    expect(find.byKey(const Key('live-back-again')), findsNothing);
    expect(find.byType(LiveScreen), findsOne);

    await tap(tester, find.byKey(button));
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expect(leave, findsNothing);
    expectItem(2);
    await app.dispose(tester);
  });

  // The bar without and with labels (#1463).
  for (final (name, size) in [
    ('phone', const Size(400, 800)),
    ('tablet', const Size(1280, 800)),
  ]) {
    testWidgets('$name: key, capo and font open their menu', (tester) async {
      final app = await open(
        tester,
        size: size,
        prefs: {'liveQuickActions': 'key,capo,font'},
      );
      for (final (a, entry) in [
        (LiveQuickAction.key, find.byType(CheckedPopupMenuItem<int>)),
        (LiveQuickAction.capo, find.byKey(const Key('capo-fret-3'))),
        (LiveQuickAction.font, find.byKey(const Key('live-font-larger'))),
      ]) {
        await tap(tester, find.byKey(button));
        await tap(tester, action(a));
        expect(entry, findsWidgets, reason: a.name);
        // A tap beside closes the menu, a turn the bar.
        await tester.tapAt(const Offset(200, 200));
        await tester.pumpAndSettle();
        expect(entry, findsNothing, reason: a.name);
        await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
        await tester.pumpAndSettle();
        expect(find.byKey(button), findsOne);
      }
      await app.dispose(tester);
    });
  }

  testWidgets('starts and stops the beat, where the song has one', (
    tester,
  ) async {
    final app = await open(
      tester,
      prefs: {'liveQuickActions': 'beat', 'beatDisplay': true},
    );
    expect(find.byTooltip('Start the beat'), findsOne);
    await tester.tap(find.byKey(button));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byTooltip('Stop the beat'), findsOne);
    await tester.tap(find.byKey(button));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byTooltip('Start the beat'), findsOne);
    // The second song has no tempo.
    await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
    await tester.pumpAndSettle();
    expectItem(2);
    expect(find.byKey(button), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('switches the chord view', (tester) async {
    final app = await open(tester, prefs: {'liveQuickActions': 'chordView'});
    final id = tester
        .widget<LiveScreen>(find.byType(LiveScreen))
        .items
        .first
        .song!
        .id;
    Future<String?> view() async =>
        (await tester.runAsync(() => app.songs.getOverlay(id)))!
            .chordView
            ?.name;
    final seen = <String?>[];
    for (var i = 0; i < 3; i++) {
      await tap(tester, find.byKey(button));
      seen.add(await view());
    }
    // Back at the setting of the device, stored as no choice.
    expect(seen, ['nashville', 'numerals', null]);
    await app.dispose(tester);
  });

  for (final labels in [false, true]) {
    testWidgets('five actions fit a phone in landscape, labels: $labels', (
      tester,
    ) async {
      final app = await open(
        tester,
        size: const Size(700, 340),
        prefs: {
          'liveQuickActions': 'leave,overview,controls,draw,report',
          'liveQuickLabels': labels,
        },
      );
      await tap(tester, find.byKey(button));
      final stage = Offset.zero & const Size(700, 340);
      for (final a in ['leave', 'overview', 'controls', 'draw', 'report']) {
        final rect = tester.getRect(find.byKey(ValueKey('live-quick-$a')));
        expect(stage.contains(rect.topLeft), isTrue, reason: a);
        expect(stage.contains(rect.bottomRight), isTrue, reason: a);
      }
      await app.dispose(tester);
    });
  }

  testWidgets('drummer view: no actions of the chord sheet', (tester) async {
    final app = await open(
      tester,
      prefs: {
        'instrument': 'drums',
        'clickStart': 'manual',
        'liveQuickActions': 'leave,key,draw',
      },
    );
    await tap(tester, find.byKey(button));
    expect(action(LiveQuickAction.leave), findsOne);
    expect(action(LiveQuickAction.key), findsNothing);
    expect(action(LiveQuickAction.draw), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('signed out there is no sync (#2101)', (tester) async {
    final app = await open(tester, prefs: {'liveQuickActions': 'sync,leave'});
    await tap(tester, find.byKey(button));
    expect(action(LiveQuickAction.leave), findsOne);
    expect(action(LiveQuickAction.sync), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('gives way to the drawing tools', (tester) async {
    final app = await open(tester, prefs: {'liveQuickActions': 'draw'});
    await tap(tester, find.byKey(button));
    expect(find.byKey(button), findsNothing);
    await app.dispose(tester);
  });

  testWidgets('off, and at the left', (tester) async {
    var app = await open(tester, prefs: {'liveQuickButton': false});
    expect(find.byKey(button), findsNothing);
    await app.dispose(tester);
    app = await open(tester, prefs: {'liveQuickButtonLeft': true});
    expect(tester.getRect(find.byKey(button)).left, 16);
    await app.dispose(tester);
  });

  group('settings', () {
    AppSettings decode(Object? actions) =>
        AppSettings.fromJson({'liveQuickActions': actions});

    test('unknown and repeated actions are dropped, at most five kept', () {
      expect(decode('leave,fromTheFuture,key,leave').liveQuickActions, [
        LiveQuickAction.leave,
        LiveQuickAction.key,
      ]);
      expect(
        decode(LiveQuickAction.values.map((a) => a.name).join(','))
            .liveQuickActions,
        hasLength(AppSettings.maxLiveQuickActions),
      );
      for (final none in [null, '', 'fromTheFuture', 3]) {
        expect(
          decode(none).liveQuickActions,
          AppSettings.defaultLiveQuickActions,
        );
      }
    });

    test('stored and synced with the account', () {
      final json = const AppSettings(
        liveQuickActions: [LiveQuickAction.key, LiveQuickAction.beat],
      ).toJson();
      expect(json['liveQuickActions'], 'key,beat');
      expect(jsonDecode(jsonEncode(json)), json);
      for (final key in [
        'liveQuickButton',
        'liveQuickActions',
        'liveQuickLabels',
        'liveQuickButtonLeft',
      ]) {
        expect(AppSettings.scopes[key], SettingSyncScope.personal);
      }
    });

    testWidgets('labels are off until switched on', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(app.build(home: const SettingsScreen()));
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.display);
      final tile = find.byKey(const Key('settings-live-quick-labels'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      expect(const AppSettings().liveQuickLabels, isFalse);
      await tap(tester, tile);
      expect(app.personal()['liveQuickLabels'], isTrue);
      await app.dispose(tester);
    });

    testWidgets('choose and order the actions', (tester) async {
      useTabletSize(tester);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(app.build(home: const SettingsScreen()));
      await tester.pumpAndSettle();
      await openSettingsCategory(tester, SettingsCategory.display);
      final tile = find.byKey(const Key('settings-live-quick-actions'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tap(tester, tile);
      Finder box(LiveQuickAction a) => find.descendant(
        of: find.byKey(ValueKey('live-quick-choice-${a.name}')),
        matching: find.byType(Checkbox),
      );
      Future<void> toggle(LiveQuickAction a) async {
        await tester.ensureVisible(box(a));
        await tester.pumpAndSettle();
        await tap(tester, box(a));
      }

      String? stored() => app.personal()['liveQuickActions'] as String?;

      await toggle(LiveQuickAction.key);
      expect(stored(), 'leave,overview,controls,key');
      await toggle(LiveQuickAction.beat);
      // Five are chosen: no sixth.
      expect(
        tester.widget<Checkbox>(box(LiveQuickAction.report)).onChanged,
        isNull,
      );
      for (final a in ['leave', 'controls', 'beat']) {
        await toggle(LiveQuickAction.values.byName(a));
      }
      expect(stored(), 'overview,key');

      final handle = find.byIcon(Icons.drag_handle);
      await tester.ensureVisible(handle.first);
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(tester.getCenter(handle.first));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 8; i++) {
        await gesture.moveBy(const Offset(0, 10));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(stored(), 'key,overview');

      // One always stays.
      await toggle(LiveQuickAction.key);
      expect(
        tester.widget<Checkbox>(box(LiveQuickAction.overview)).onChanged,
        isNull,
      );
      await app.dispose(tester);
    });
  });
}
