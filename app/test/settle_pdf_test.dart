import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'test_app.dart';

/// The wait of the PDF tests (#1582): work in real time that takes longer
/// than half a second, as a PDF does under load, is waited for.
void main() {
  testWidgets('settlePdf waits for real-time work behind a loading '
      'indicator', (tester) async {
    final loaded = ValueNotifier(false);
    addTearDown(loaded.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: loaded,
          builder: (context, done, _) =>
              done ? const Text('PDF') : const CircularProgressIndicator(),
        ),
      ),
    );
    // Finishes in real time, like pdfrx, later than the wait used to last.
    await tester.runAsync(() async {
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 1500))
            .then((_) => loaded.value = true),
      );
    });

    await settlePdf(tester);
    expect(find.text('PDF'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
