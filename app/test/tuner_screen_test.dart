import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/audio/microphone.dart';
import 'package:setding/audio/tuner.dart';
import 'package:setding/settings/settings.dart';
import 'package:setding/ui/overview/overview_screen.dart';
import 'package:setding/ui/tuner/tuner_screen.dart';
import 'package:setding/ui/tuner/tunings_screen.dart';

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

  Future<void> choose(WidgetTester tester, String id) async {
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    // The menu builds its entries lazily.
    final entry = find.byKey(ValueKey('tuner-tuning-$id'));
    await tester.scrollUntilVisible(
      entry,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(entry);
    await tester.pumpAndSettle();
  }

  AppSettings settingsOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
          .read(settingsProvider);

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
    await choose(tester, 'chromatic');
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
    await choose(tester, 'chromatic');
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

  testWidgets('Drop D finds the low D string; the tuner remembers the tuning '
      '(#1835)', (tester) async {
    var app = await open(tester, prefs: {'instrument': 'guitar'});
    await play(tester, app, 73.42);
    // In standard tuning a low D is a far too low E.
    expect(note(tester), 'E2');
    await choose(tester, 'guitarDropD');
    expect(note(tester), 'D2');
    expect(hint(tester), 'In tune');
    expect(settingsOf(tester).tunerTuning, 'guitarDropD');
    await app.dispose(tester);

    app = await open(
      tester,
      prefs: {'instrument': 'guitar', 'tunerTuning': 'guitarDropD'},
    );
    expect(find.text('Guitar: Drop D'), findsOneWidget);
    await app.dispose(tester);
  });

  testWidgets('a ukulele and a violin start with their own strings (#1835)', (
    tester,
  ) async {
    var app = await open(tester, prefs: {'instrument': 'ukulele'});
    expect(find.text('Ukulele'), findsOneWidget);
    expect(find.byKey(const ValueKey('tuner-string-3')), findsOneWidget);
    await play(tester, app, 392);
    expect(note(tester), 'G4');
    await app.dispose(tester);

    app = await open(tester, prefs: {'instrument': 'violin'});
    expect(find.text('Violin'), findsOneWidget);
    await play(tester, app, 659.26);
    expect(note(tester), 'E5');
    expect(hint(tester), 'In tune');
    await app.dispose(tester);
  });

  testWidgets('creates a custom tuning from a template, picks it, renames and '
      'deletes it with undo (#1835)', (tester) async {
    final app = await open(tester, prefs: {'instrument': 'ukulele'});
    await choose(tester, 'edit');
    expect(find.byType(TuningsScreen), findsOneWidget);
    expect(find.byKey(const Key('tunings-empty')), findsOneWidget);

    await tester.tap(find.byKey(const Key('tunings-new')));
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('tuning-save'));
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('tuning-name')), 'Low G');
    await tester.tap(find.byKey(const Key('tuning-template')));
    await tester.pumpAndSettle();
    final ukulele = find.byKey(const ValueKey('tuning-template-ukulele')).last;
    await tester.ensureVisible(ukulele);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: ukulele, matching: find.text('Ukulele')),
    );
    await tester.pumpAndSettle();
    // G4 down an octave to G3.
    await tester.tap(find.byKey(const ValueKey('tuning-octave-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3').last);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    var own = settingsOf(tester).customTunings.single;
    expect(own.name, 'Low G');
    expect(own.strings, [55, 60, 64, 69]);
    expect(own.isCustom, isTrue);
    expect(find.text('G3 C4 E4 A4'), findsOneWidget);

    // Rename it and add a string.
    await tester.tap(find.byKey(ValueKey('tuning-${own.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('tuning-name')), 'Mine');
    await tester.tap(find.byKey(const Key('tuning-add')));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    own = settingsOf(tester).customTunings.single;
    expect(own.name, 'Mine');
    expect(own.strings, [55, 60, 64, 69, 74]);

    // Back in the tuner the new tuning is in the menu.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await choose(tester, own.id);
    expect(find.text('Mine'), findsOneWidget);
    await play(tester, app, 196);
    expect(note(tester), 'G3');
    expect(settingsOf(tester).tunerTuning, own.id);

    // Deleted while chosen: the tuner falls back to the ukulele, undo
    // brings it back.
    await choose(tester, 'edit');
    await tester.tap(find.byKey(ValueKey('tuning-menu-${own.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('tuning-delete-${own.id}')));
    await tester.pumpAndSettle();
    expect(settingsOf(tester).customTunings, isEmpty);
    expect(find.text('“Mine” deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(settingsOf(tester).customTunings, [own]);
    await tester.tap(find.byKey(ValueKey('tuning-menu-${own.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('tuning-delete-${own.id}')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Ukulele'), findsOneWidget);
    expect(settingsOf(tester).startTuning, Tuning.ukulele);
    await app.dispose(tester);
  });

  testWidgets('a tuning has at most 12 strings and needs a name and a '
      'string (#1835)', (tester) async {
    final app = await open(tester);
    await choose(tester, 'edit');
    await tester.tap(find.byKey(const Key('tunings-new')));
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('tuning-save'));
    await tester.enterText(find.byKey(const Key('tuning-name')), '12-string');
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    final add = find.byKey(const Key('tuning-add'));
    for (var i = 0; i < 12; i++) {
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(add);
    expect(tester.widget<TextButton>(add).onPressed, isNull);
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    await tester.enterText(find.byKey(const Key('tuning-name')), '  ');
    await tester.pump();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await app.dispose(tester);
  });
}
