import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/songs/song_list.dart';
import 'package:setding/ui/widgets/select_all_on_focus.dart';

import 'test_app.dart';

/// Taps the field found by [field] after taking the focus away and checks
/// that its whole text is selected, then that a second tap places the
/// caret (#1935).
Future<void> expectTapSelectsAll(WidgetTester tester, Finder field) async {
  final editable = find.descendant(
    of: field,
    matching: find.byType(EditableText),
    matchRoot: true,
  );
  final controller = tester.widget<EditableText>(editable).controller;
  expect(controller.text, isNotEmpty);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.tap(editable);
  await tester.pumpAndSettle();
  expect(
    controller.selection,
    TextSelection(baseOffset: 0, extentOffset: controller.text.length),
  );
  // A second tap, after the double-tap time, places the caret.
  await tester.pump(const Duration(seconds: 1));
  await tester.tap(editable);
  await tester.pumpAndSettle();
  expect(controller.selection.isCollapsed, isTrue);
}

/// A tap in a search field selects the text already in it (#1935), on
/// touch platforms too, where Flutter places the caret by default.
void main() {
  final platforms = TargetPlatformVariant(const {
    TargetPlatform.android,
    TargetPlatform.iOS,
    TargetPlatform.linux,
    TargetPlatform.windows,
  });

  testWidgets('SelectAllOnFocus selects the text when the field gets focus', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'old search');
    final focus = FocusNode();
    final selectAll = SelectAllOnFocus(focus, controller);
    addTearDown(() {
      selectAll.dispose();
      focus.dispose();
      controller.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const TextField(key: Key('other')),
              SearchBar(controller: controller, focusNode: focus),
            ],
          ),
        ),
      ),
    );
    await expectTapSelectsAll(tester, find.byType(SearchBar));
    // A keyboard shortcut that focuses the field selects too.
    await tester.tap(find.byKey(const Key('other')));
    await tester.pumpAndSettle();
    focus.requestFocus();
    await tester.pumpAndSettle();
    expect(
      controller.selection,
      const TextSelection(baseOffset: 0, extentOffset: 10),
    );
  }, variant: platforms);

  testWidgets('a tap in the song search selects its text', (tester) async {
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(
      app.build(
        home: Scaffold(body: SongSearchBar(onQuery: (_) {})),
      ),
    );
    await tester.enterText(
      find.descendant(
        of: find.byType(SongSearchBar),
        matching: find.byType(TextField),
      ),
      'rain',
    );
    await tester.pump(songSearchDelay * 2);
    await expectTapSelectsAll(tester, find.byType(SongSearchBar));
    await app.dispose(tester);
  }, variant: platforms);
}
