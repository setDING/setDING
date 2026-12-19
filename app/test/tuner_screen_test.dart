import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/audio/microphone.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/overview/overview_screen.dart';
import 'package:setding/ui/tuner/tuner_screen.dart';

import 'test_app.dart';

/// The tuner screen (ADR-0085).
void main() {
  Future<TestApp> open(
    WidgetTester tester, {
    Map<String, Object> prefs = const {},
    MicrophoneProblem? problem,
  }) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en', ...prefs});
    app.microphone.problem = problem;
    await tester.pumpWidget(app.build(home: const TunerScreen()));
    await tester.pumpAndSettle();
    return app;
  }

  Future<void> play(WidgetTester tester, TestApp app, double frequency) async {
    app.microphone.play(frequency);
    await tester.pumpAndSettle();
  }

  String hint(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('tuner-hint'))).data!;
  String note(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const Key('tuner-note')))
      .textSpan!
      .toPlainText();

  testWidgets('opens from the overview on a narrow phone and switches the '
      'microphone off when left', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final app = await TestApp.create(prefs: {'language': 'en'});
    await tester.pumpWidget(app.build());
    await tester.pumpAndSettle();
    expect(find.byType(OverviewScreen), findsOneWidget);
    expect(app.microphone.starts, 0);
    await tester.tap(find.byKey(const Key('overview-tuner')));
    await tester.pumpAndSettle();
    expect(find.byType(TunerScreen), findsOneWidget);
    expect(app.microphone.running, isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(TunerScreen), findsNothing);
    expect(app.microphone.running, isFalse);
    await app.dispose(tester);
  });

  testWidgets('shows the string, how far it is off and when it is in tune', (
    tester,
  ) async {
    final app = await open(tester, prefs: {'instrument': 'guitar'});
    expect(hint(tester), 'Play a string');
    await play(tester, app, 108);
    expect(note(tester), 'A2');
    expect(hint(tester), '32 cents too low');
    await play(tester, app, 111);
    expect(hint(tester), '16 cents too high');
    await play(tester, app, 110);
    expect(hint(tester), 'In tune');
    await play(tester, app, 0);
    expect(hint(tester), 'Play a string');
    await app.dispose(tester);
  });

  testWidgets('a 5-string bass has a low B, in German notation an H', (
    tester,
  ) async {
    final app = await open(
      tester,
      prefs: {'instrument': 'bass', 'bassStrings': 5, 'notation': 'german'},
    );
    await play(tester, app, 30.87);
    expect(note(tester), 'H0');
    expect(hint(tester), 'In tune');
    await app.dispose(tester);
  });

  testWidgets('the reference pitch and the mode change the reading', (
    tester,
  ) async {
    final app = await open(tester, prefs: {'instrument': 'guitar'});
    await tester.tap(find.byKey(const ValueKey('tuner-mode-chromatic')));
    await tester.pumpAndSettle();
    await play(tester, app, 440);
    expect(note(tester), 'A4');
    expect(hint(tester), 'In tune');
    await tester.tap(find.byKey(const Key('tuner-reference-up')));
    await tester.pumpAndSettle();
    expect(find.text('441 Hz'), findsOneWidget);
    expect(hint(tester), '4 cents too low');
    await app.dispose(tester);
  });

  testWidgets('the reference pitch can be typed, within 415 to 466 Hz', (
    tester,
  ) async {
    final app = await open(tester, prefs: {'instrument': 'guitar'});
    await tester.tap(find.byKey(const ValueKey('tuner-mode-chromatic')));
    await tester.pumpAndSettle();
    await play(tester, app, 432);
    await tester.tap(find.byKey(const Key('tuner-reference')));
    await tester.pumpAndSettle();
    final field = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    expect(tester.widget<TextField>(field).controller!.text, '440');
    await tester.enterText(field, '467');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a whole number from 415 to 466 Hz.'),
      findsOneWidget,
    );
    await tester.enterText(field, '4x3');
    expect(tester.widget<TextField>(field).controller!.text, '43');
    await tester.enterText(field, '432');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('432 Hz'), findsOneWidget);
    expect(note(tester), 'A4');
    expect(hint(tester), 'In tune');
    expect(
      ProviderScope.containerOf(tester.element(find.byType(TunerScreen)))
          .read(settingsProvider)
          .tunerReferencePitch,
      432,
    );

    await tester.tap(find.byKey(const Key('tuner-reference')));
    await tester.pumpAndSettle();
    await tester.enterText(field, '415');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('415 Hz'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byKey(const Key('tuner-reference-down')))
          .onPressed,
      isNull,
    );
    await app.dispose(tester);
  });

  testWidgets('says that the microphone is not allowed, and tries again', (
    tester,
  ) async {
    final app = await open(tester, problem: MicrophoneProblem.denied);
    expect(find.textContaining('may not use the microphone'), findsOneWidget);
    app.microphone.problem = null;
    await tester.tap(find.byKey(const Key('tuner-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tuner-problem')), findsNothing);
    await play(tester, app, 110);
    expect(note(tester), 'A2');
    app.microphone.unplug();
    await tester.pumpAndSettle();
    expect(find.text('The microphone is not available.'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('the microphone is off while the app is in the background', (
    tester,
  ) async {
    final app = await open(tester);
    void go(List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);
    go([AppLifecycleState.inactive, AppLifecycleState.hidden]);
    await tester.pumpAndSettle();
    expect(app.microphone.running, isFalse);
    go([AppLifecycleState.inactive, AppLifecycleState.resumed]);
    await tester.pumpAndSettle();
    expect(app.microphone.running, isTrue);
    expect(app.microphone.starts, 2);
    await app.dispose(tester);
  });
}
