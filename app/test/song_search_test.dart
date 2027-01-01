import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/songs/song_list.dart';
import 'package:setding/ui/songs/songs_screen.dart';

import 'test_app.dart';

/// The search field of the song list and of the song picker of a set
/// (#1930): it has the focus when the screen is shown, and it can search
/// only the titles.
void main() {
  bool searchFocused(WidgetTester tester) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byType(SongSearchBar),
          matching: find.byType(EditableText),
        ),
      )
      .focusNode
      .hasFocus;

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(SongSearchBar),
        matching: find.byType(TextField),
      ),
      text,
    );
    await tester.pump(songSearchDelay * 2);
    await tester.pumpAndSettle();
  }

  Future<(TestApp, String)> start(WidgetTester tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    final set = (await tester.runAsync(() async {
      await app.songs.createSong(
        source: '{title: Rain Song}\n{artist: Ann}\n[G]Sun is shining',
      );
      await app.songs.createSong(
        source: '{title: Dry}\n{artist: Rain Band}\n[C]in the rain again',
      );
      return app.sets.createSet(name: 'Next');
    }))!;
    return (app, set);
  }

  testWidgets('the song list has the focus in its search field', (
    tester,
  ) async {
    useTabletSize(tester);
    final (app, _) = await start(tester);
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isTrue);
    await app.dispose(tester);
  });

  testWidgets('the song picker of a set has the focus in its search field', (
    tester,
  ) async {
    useTabletSize(tester);
    final (app, set) = await start(tester);
    await tester.pumpWidget(app.build(home: SetScreen(setId: set)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add songs'));
    await tester.pumpAndSettle();
    expect(searchFocused(tester), isTrue);
    await app.dispose(tester);
  });

  testWidgets('a tab takes the focus again when it is chosen again', (
    tester,
  ) async {
    final shown = ValueNotifier(false);
    final focus = FocusNode();
    addTearDown(focus.dispose);
    addTearDown(shown.dispose);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: Scaffold(
          body: Column(
            children: [
              const TextField(key: Key('other')),
              ValueListenableBuilder(
                valueListenable: shown,
                builder: (_, on, child) =>
                    TickerMode(enabled: on, child: child!),
                child: SongSearchBar(focusNode: focus, onQuery: (_) {}),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // Not chosen: it leaves the focus alone.
    expect(focus.hasFocus, isFalse);
    shown.value = true;
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    await tester.tap(find.byKey(const Key('other')));
    shown.value = false;
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
    shown.value = true;
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    await app.dispose(tester);
  });

  testWidgets('the search can look only in the titles, stored per device', (
    tester,
  ) async {
    useTabletSize(tester);
    final (app, set) = await start(tester);
    await tester.pumpWidget(app.build(home: const SongsScreen()));
    await tester.pumpAndSettle();
    await search(tester, 'rain');
    expect(find.byType(SongTile), findsNWidgets(2));

    final toggle = find.byKey(const Key('song-search-title-only'));
    expect(tester.widget<IconButton>(toggle).isSelected, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(toggle).isSelected, isTrue);
    expect(find.text('Search song titles'), findsOne);
    expect(find.byType(SongTile), findsOne);
    expect(
      tester.widget<SongTile>(find.byType(SongTile)).song.title,
      'Rain Song',
    );
    expect(app.prefs.getBool('songSearchTitleOnly'), isTrue);

    // The song picker of a set searches only the titles too.
    await tester.pumpWidget(
      KeyedSubtree(
        key: UniqueKey(),
        child: app.build(home: SetScreen(setId: set)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add songs'));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(toggle).isSelected, isTrue);
    await search(tester, 'rain');
    expect(find.byType(SongTile), findsOne);
    await app.dispose(tester);
  });

  group('Esc clears the search (#2200)', () {
    String text(WidgetTester tester) => tester
        .widget<EditableText>(
          find.descendant(
            of: find.byType(SongSearchBar),
            matching: find.byType(EditableText),
          ),
        )
        .controller
        .text;

    Future<void> escape(WidgetTester tester) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }

    Future<void> openPicker(
      TestApp app,
      WidgetTester tester,
      String set,
    ) async {
      await tester.pumpWidget(app.build());
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(Scaffold).last))
          .push(MaterialPageRoute<void>(builder: (_) => SetScreen(setId: set)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add songs'));
      await tester.pumpAndSettle();
    }

    testWidgets('in the song list, and the focus stays', (tester) async {
      useTabletSize(tester);
      final (app, _) = await start(tester);
      await tester.pumpWidget(app.build(home: const SongsScreen()));
      await tester.pumpAndSettle();
      await search(tester, 'Dry');
      expect(find.text('Rain Song'), findsNothing);
      await escape(tester);
      expect(text(tester), isEmpty);
      expect(find.text('Rain Song'), findsOne);
      expect(searchFocused(tester), isTrue);
      await app.dispose(tester);
    });

    testWidgets('after the selection, one per press', (tester) async {
      useTabletSize(tester);
      final (app, _) = await start(tester);
      await tester.pumpWidget(app.build(home: const SongsScreen()));
      await tester.pumpAndSettle();
      await search(tester, 'Dry');
      await tester.longPress(find.byType(SongTile));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOne);
      // A held key is one press.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.escape);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsNothing);
      expect(text(tester), 'Dry');
      await escape(tester);
      expect(text(tester), isEmpty);
      await app.dispose(tester);
    });

    testWidgets('at once, also before the search ran', (tester) async {
      final queries = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final app = await TestApp.create(prefs: {'language': 'en'});
      await tester.pumpWidget(
        app.build(
          home: SongSearchShortcuts(
            search: controller,
            child: Scaffold(
              body: SongSearchBar(controller: controller, onQuery: queries.add),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Dry');
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(songSearchDelay * 2);
      expect(controller.text, isEmpty);
      expect(queries, ['']);
      await app.dispose(tester);
    });

    for (final focused in [true, false]) {
      testWidgets('in the song picker, which stays open '
          '(${focused ? 'focus in the search' : 'focus elsewhere'})', (
        tester,
      ) async {
        useTabletSize(tester);
        final (app, set) = await start(tester);
        await openPicker(app, tester, set);
        await search(tester, 'Dry');
        await tester.tap(find.byType(SongTile));
        await tester.pumpAndSettle();
        if (!focused) {
          FocusManager.instance.primaryFocus!.unfocus();
          await tester.pumpAndSettle();
        }
        expect(searchFocused(tester), focused);
        await escape(tester);
        expect(text(tester), isEmpty);
        expect(find.text('Rain Song'), findsOne);
        expect(find.text('1 selected'), findsOne);
        if (!focused) {
          // Nothing left to clear: back, as before.
          await escape(tester);
          expect(find.byType(SongSearchBar), findsNothing);
          expect(find.byType(SetScreen), findsOne);
        }
        await app.dispose(tester);
      });
    }
  });
}
