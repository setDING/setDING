import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setding/ui/songs/song_editor_screen.dart';

import 'test_app.dart';

/// Regression tests for #1418: with Android's three-button navigation the
/// app draws under a 48 pixel bar that takes the taps. Long editor menus
/// and the last lines of the editor text reached under it.
void main() {
  const height = 400.0;
  const bar = 48.0;

  Future<void> pumpEditor(WidgetTester tester, String source) async {
    tester.view.physicalSize = const Size(1280, height);
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(bottom: bar);
    tester.view.viewPadding = const FakeViewPadding(bottom: bar);
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    // The editor watches the library's tags (#1549): close the database.
    addTearDown(() => app.dispose(tester));
    await tester.pumpWidget(
      app.build(home: SongEditorScreen(initialSource: source)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a long editor menu stays above the navigation bar', (
    tester,
  ) async {
    await pumpEditor(tester, '{title: Song}\n');
    await tester.tap(find.byKey(const ValueKey('editor-menu-sections')));
    await tester.pumpAndSettle();

    final menu = find.ancestor(
      of: find.byType(MenuItemButton).first,
      matching: find.byType(Scrollable),
    );
    expect(tester.getRect(menu.first).bottom, lessThanOrEqualTo(height - bar));
  });

  testWidgets('the editor text ends above the navigation bar', (tester) async {
    await pumpEditor(tester, '{title: Song}\n');
    expect(
      tester.getRect(find.byType(TextField)).bottom,
      lessThanOrEqualTo(height - bar),
    );
  });
}
