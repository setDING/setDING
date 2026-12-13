import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:setding/data/annotation_repository.dart';
import 'package:setding/data/database.dart';
import 'package:setding/ui/annotations/annotation_zoom.dart';
import 'package:setding/ui/live/live_screen.dart';

import 'test_app.dart';

/// Zooming the page while drawing freehand annotations (ADR-0032, #1790).
void main() {
  const sources = [
    '{title: First}\n[C]Amazing [G]grace\n[F]how sweet',
    '{title: Second}\n[D]Two',
  ];

  Future<TestApp> open(WidgetTester tester, {bool finger = false}) async {
    useTabletSize(tester);
    final app = await TestApp.create(
      prefs: {'language': 'en', if (finger) 'annotationFinger': true},
    );
    final items = (await tester.runAsync(() async {
      final items = <LiveItem>[];
      for (final source in sources) {
        final id = await app.songs.createSong(source: source);
        items.add(LiveItem.song((await app.songs.getSong(id))!));
      }
      return items;
    }))!;
    await tester.pumpWidget(app.build(home: LiveScreen(items: items)));
    await tester.pumpAndSettle();
    final page = tester.getRect(find.byType(PageView));
    await tester.tapAt(page.center);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('live-annotations-draw')));
    await tester.pumpAndSettle();
    return app;
  }

  Future<List<AnnotationRow>> rows(WidgetTester tester, TestApp app) async =>
      (await tester.runAsync(() => app.db.select(app.db.annotations).get()))!;

  AnnotationZoomController zoomOf(WidgetTester tester) =>
      tester.widget<AnnotationZoom>(find.byType(AnnotationZoom)).controller;

  Rect viewOf(WidgetTester tester) =>
      tester.getRect(find.byType(AnnotationZoom));

  /// Where the point [p] of the unzoomed view is on the screen now.
  Offset onScreen(WidgetTester tester, Offset p) {
    final zoom = zoomOf(tester);
    final view = viewOf(tester);
    return view.topLeft + zoom.offset + (p - view.topLeft) * zoom.scale;
  }

  Future<void> line(
    WidgetTester tester,
    Offset from,
    Offset to, {
    PointerDeviceKind kind = PointerDeviceKind.stylus,
  }) async {
    final g = await tester.startGesture(from, kind: kind);
    for (var i = 1; i <= 10; i++) {
      await g.moveTo(Offset.lerp(from, to, i / 10)!);
      await tester.pump();
    }
    await g.up();
    await tester.pumpAndSettle();
  }

  /// Two fingers from [a] and [b] moved apart by [spread] each.
  Future<void> pinch(
    WidgetTester tester,
    Offset a,
    Offset b, {
    double spread = 100,
  }) async {
    final f1 = await tester.startGesture(a, kind: PointerDeviceKind.touch);
    final f2 = await tester.startGesture(b, kind: PointerDeviceKind.touch);
    final dir = (b - a) / (b - a).distance;
    for (var i = 1; i <= 10; i++) {
      await f1.moveTo(a - dir * (spread * i / 10));
      await f2.moveTo(b + dir * (spread * i / 10));
      await tester.pump();
    }
    await f1.up();
    await f2.up();
    await tester.pumpAndSettle();
  }

  AnnotationStroke strokeOf(AnnotationRow row) =>
      AnnotationStroke.fromJson(row.id, jsonDecode(row.stroke!))!;

  testWidgets('two fingers zoom; a stroke drawn zoomed lands where it would '
      'unzoomed', (tester) async {
    final app = await open(tester);
    final view = viewOf(tester);
    final from = view.center + const Offset(-60, -20);
    final to = view.center + const Offset(80, 30);

    // Drawn without zoom.
    await line(tester, from, to);
    final plain = strokeOf((await rows(tester, app)).single);
    await tester.tap(find.byKey(const Key('annotation-undo')));
    await tester.pumpAndSettle();

    await pinch(
      tester,
      view.center - const Offset(50, 0),
      view.center + const Offset(50, 0),
    );
    final zoom = zoomOf(tester);
    expect(zoom.scale, greaterThan(2));
    expect(zoom.pinching, isFalse);
    expect(
      await rows(tester, app),
      everyElement(predicate<AnnotationRow>((r) => r.stroke == null)),
      reason: 'the pinch drew nothing',
    );

    // The same page points, drawn on the zoomed page.
    await line(tester, onScreen(tester, from), onScreen(tester, to));
    final zoomed = strokeOf(
      (await rows(tester, app)).singleWhere((r) => r.stroke != null),
    );
    expect(zoomed.points.first, closeTo(plain.points.first, 0.002));
    expect(zoomed.points[1], closeTo(plain.points[1], 0.002));
    expect(zoomed.points.last, closeTo(plain.points.last, 0.002));
    expect(zoomed.page, plain.page);
    await app.dispose(tester);
  });

  testWidgets('while zoomed a finger moves the page instead of turning; '
      '"whole page" and the pedal end the zoom', (tester) async {
    final app = await open(tester);
    final view = viewOf(tester);
    expect(find.byKey(const Key('annotation-zoom-reset')), findsNothing);
    await pinch(
      tester,
      view.center - const Offset(50, 0),
      view.center + const Offset(50, 0),
    );
    final zoom = zoomOf(tester);
    expect(zoom.zoomed, isTrue);
    final before = zoom.offset;

    await tester.flingFrom(
      Offset(view.center.dx, view.top + 100),
      const Offset(-300, 0),
      1500,
    );
    await tester.pumpAndSettle();
    expect(find.text('First'), findsWidgets, reason: 'the swipe turned');
    expect(zoom.offset.dx, lessThan(before.dx), reason: 'the page moved');

    await tester.tap(find.byKey(const Key('annotation-zoom-reset')));
    await tester.pumpAndSettle();
    expect(zoom.zoomed, isFalse);
    expect(find.byKey(const Key('annotation-zoom-reset')), findsNothing);

    // Unzoomed, a swipe turns again.
    await tester.flingFrom(
      Offset(view.center.dx, view.top + 100),
      const Offset(-400, 0),
      1500,
    );
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsWidgets);

    // A pedal turn shows the next page whole.
    await pinch(
      tester,
      view.center - const Offset(50, 0),
      view.center + const Offset(50, 0),
    );
    expect(zoom.zoomed, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('First'), findsWidgets);
    expect(zoom.zoomed, isFalse);
    await app.dispose(tester);
  });

  testWidgets('leaving drawing mode shows the whole page', (tester) async {
    final app = await open(tester);
    final view = viewOf(tester);
    await pinch(
      tester,
      view.center - const Offset(50, 0),
      view.center + const Offset(50, 0),
    );
    final zoom = zoomOf(tester);
    expect(zoom.zoomed, isTrue);
    await tester.tap(find.byKey(const Key('annotation-done')));
    await tester.pumpAndSettle();
    expect(zoom.zoomed, isFalse);

    // Outside drawing mode two fingers do not zoom.
    await pinch(
      tester,
      view.center - const Offset(50, 0),
      view.center + const Offset(50, 0),
    );
    expect(zoom.zoomed, isFalse);
    await app.dispose(tester);
  });

  testWidgets('with finger drawing, a second finger turns the stroke into a '
      'pinch', (tester) async {
    final app = await open(tester, finger: true);
    final view = viewOf(tester);
    final a = view.center - const Offset(50, 0);
    final b = view.center + const Offset(50, 0);
    final f1 = await tester.startGesture(a, kind: PointerDeviceKind.touch);
    // The first finger starts drawing ...
    for (var i = 1; i <= 3; i++) {
      await f1.moveTo(a + Offset(0, 5.0 * i));
      await tester.pump();
    }
    // ... and a second one makes it a pinch.
    final f2 = await tester.startGesture(b, kind: PointerDeviceKind.touch);
    for (var i = 1; i <= 10; i++) {
      await f1.moveTo(a + const Offset(0, 15) - Offset(10.0 * i, 0));
      await f2.moveTo(b + Offset(10.0 * i, 0));
      await tester.pump();
    }
    await f1.up();
    await f2.up();
    await tester.pumpAndSettle();
    expect(await rows(tester, app), isEmpty, reason: 'no stroke was stored');
    expect(zoomOf(tester).zoomed, isTrue);
    expect(find.text('First'), findsWidgets);

    // One finger alone still draws on the zoomed page.
    await line(
      tester,
      view.center,
      view.center + const Offset(60, 20),
      kind: PointerDeviceKind.touch,
    );
    expect(await rows(tester, app), hasLength(1));
    await app.dispose(tester);
  });

  testWidgets('a hand resting while the stylus draws does not zoom', (
    tester,
  ) async {
    final app = await open(tester);
    final view = viewOf(tester);
    final pen = await tester.startGesture(
      view.center,
      kind: PointerDeviceKind.stylus,
    );
    await pen.moveTo(view.center + const Offset(10, 10));
    await tester.pump();
    final a = view.bottomLeft + const Offset(100, -200);
    final f1 = await tester.startGesture(a, kind: PointerDeviceKind.touch);
    final f2 = await tester.startGesture(
      a + const Offset(40, 0),
      kind: PointerDeviceKind.touch,
    );
    for (var i = 1; i <= 5; i++) {
      await f1.moveTo(a - Offset(20.0 * i, 0));
      await f2.moveTo(a + Offset(40 + 20.0 * i, 0));
      await pen.moveTo(view.center + Offset(10.0 + 10 * i, 10));
      await tester.pump();
    }
    await f1.up();
    await f2.up();
    await pen.up();
    await tester.pumpAndSettle();
    expect(zoomOf(tester).zoomed, isFalse);
    expect(await rows(tester, app), hasLength(1));
    await app.dispose(tester);
  });

  test('the zoom keeps the page covering the view', () {
    final zoom = AnnotationZoomController();
    const size = Size(400, 300);
    zoom.set(10, const Offset(100, 100), size);
    expect(zoom.scale, AnnotationZoomController.maxScale);
    expect(zoom.offset, Offset.zero);
    zoom.set(2, const Offset(-1000, -1000), size);
    expect(zoom.offset, const Offset(-400, -300));
    zoom.set(0.5, Offset.zero, size);
    expect(zoom.scale, 1);
    zoom.set(3, const Offset(-10, -10), size);
    zoom.reset();
    expect(zoom.zoomed, isFalse);
    expect(zoom.offset, Offset.zero);
    zoom.dispose();
  });
}
