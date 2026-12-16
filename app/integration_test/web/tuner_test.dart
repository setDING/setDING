// The microphone of the tuner in a real browser (make web-test,
// docs/development/web-tests.md): the audio worklet of `record` runs under
// the server's Content Security Policy and isolation headers (ADR-0018,
// ADR-0085). The driver gives the browser a fake microphone and allows it.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/audio/microphone.dart';
import 'package:setding/ui/home_screen.dart';
import 'package:setding/ui/routes.dart';
import 'package:setding/ui/tuner/tuner_screen.dart';

import '../support.dart';
import 'web_support.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the tuner hears the microphone', (tester) async {
    await startApp();
    await signIn(tester);

    unawaited(
      GoRouter.of(tester.element(find.byType(HomeScreen))).push(AppPaths.tuner),
    );
    await pumpUntil(tester, find.byType(TunerScreen));
    await pumpFor(tester, const Duration(seconds: 3));
    expect(find.byKey(const Key('tuner-problem')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await pumpFor(tester, const Duration(seconds: 1));

    // One second of sound, not only silence.
    final heard = await tester.runAsync(() async {
      final microphone = RecordMicrophone();
      try {
        var bytes = 0;
        var loud = false;
        final stream = await microphone.start();
        await for (final chunk in stream.timeout(const Duration(seconds: 10))) {
          bytes += chunk.length;
          loud = loud || chunk.any((b) => b > 8 && b < 248);
          if (bytes >= Microphone.sampleRate * 2 && loud) break;
        }
        return (bytes, loud);
      } finally {
        await microphone.dispose();
      }
    });
    expect(heard!.$1, greaterThanOrEqualTo(Microphone.sampleRate * 2));
    expect(heard.$2, isTrue);
  });
}
