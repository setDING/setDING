import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/sets/set_screen.dart';
import 'package:setding/ui/widgets/dialogs.dart';

import 'test_app.dart';

/// Save without a required name says why the dialog stays open (#1926).
void main() {
  testWidgets('the set dialog says that the name is required', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    final id = (await tester.runAsync(
      () => app.sets.createSet(name: 'Service'),
    ))!;
    await tester.pumpWidget(app.build(home: SetScreen(setId: id)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('edit-set')));
    await tester.pumpAndSettle();
    final name = find.byKey(const Key('set-dialog-name'));
    await tester.enterText(name, '  ');
    expect(find.text('Required.'), findsNothing);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    // The dialog stays open and says why.
    expect(find.text('Required.'), findsOneWidget);
    expect(find.byKey(const Key('set-dialog-name')), findsOneWidget);

    // Typing clears the error; a name saves.
    await tester.enterText(name, 'Mass');
    await tester.pump();
    expect(find.text('Required.'), findsNothing);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('set-dialog-name')), findsNothing);
    final set = await tester.runAsync(() => app.sets.getSet(id));
    expect(set!.name, 'Mass');
    await app.dispose(tester);
  });

  testWidgets('askText says that a required text is missing', (tester) async {
    useTabletSize(tester);
    final app = await TestApp.create(prefs: {'language': 'en'});
    String? result = 'unset';
    await tester.pumpWidget(
      app.build(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  result = await askText(context, title: 'Rename'),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Required.'), findsOneWidget);
    expect(result, 'unset');

    await tester.enterText(find.byType(TextField), 'New');
    await tester.pump();
    expect(find.text('Required.'), findsNothing);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(result, 'New');
    await app.dispose(tester);
  });
}
