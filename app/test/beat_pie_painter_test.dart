import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/ui/live/live_beat.dart';

/// The pie of a beat (#1745): painted pieces and when it repaints.
void main() {
  BeatPiePainter painter({int filled = 0, double? sweep}) => BeatPiePainter(
    pieces: 4,
    filled: filled,
    sweep: sweep,
    beatColor: const Color(0xFF000001),
    pieceColor: const Color(0xFF000002),
    currentColor: const Color(0xFF000003),
    offColor: const Color(0xFF000004),
    backgroundColor: const Color(0xFF000005),
    borderColor: const Color(0xFF000006),
  );

  Future<ui.Image> render(BeatPiePainter p) async {
    final recorder = ui.PictureRecorder();
    p.paint(Canvas(recorder), const Size(100, 100));
    return recorder.endRecording().toImage(100, 100);
  }

  Future<Color> pixel(ui.Image image, int x, int y) async {
    final data = (await image.toByteData())!;
    final i = (y * image.width + x) * 4;
    return Color.fromARGB(
      data.getUint8(i + 3),
      data.getUint8(i),
      data.getUint8(i + 1),
      data.getUint8(i + 2),
    );
  }

  test('in steps: the beat piece, the current piece, the rest off', () async {
    final image = await render(painter(filled: 2));
    // Top right quarter: the beat; bottom right: the current piece (the
    // "e"); bottom left and top left: not yet.
    expect(await pixel(image, 75, 25), const Color(0xFF000001));
    expect(await pixel(image, 75, 75), const Color(0xFF000003));
    expect(await pixel(image, 25, 75), const Color(0xFF000004));
    expect(await pixel(image, 25, 25), const Color(0xFF000004));
    // The hole in the middle.
    expect(await pixel(image, 50, 50), const Color(0xFF000005));
  });

  test('flowing: filled up to the sweep', () async {
    final image = await render(painter(sweep: 0.5));
    expect(await pixel(image, 75, 25), const Color(0xFF000001));
    expect(await pixel(image, 75, 75), const Color(0xFF000002));
    expect(await pixel(image, 25, 75), const Color(0xFF000004));
  });

  test('repaints when the filling changes', () {
    expect(painter(filled: 1).shouldRepaint(painter(filled: 1)), isFalse);
    expect(painter(filled: 2).shouldRepaint(painter(filled: 1)), isTrue);
    expect(painter(sweep: 0.2).shouldRepaint(painter(sweep: 0.3)), isTrue);
  });
}
