import 'package:escriba/app/adapters.dart' show gradingStrokes;
import 'package:escriba/app/reading_margin.dart' show readInk;
import 'package:escriba/ink/ink_controller.dart';
import 'package:escriba/ink/input/listener_ink_source.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/ink/scribble_erase.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _origin = Offset(100, 100); // top-left of the 400x400 surface

Future<InkController> _pump(WidgetTester tester) async {
  final controller = InkController();
  final source = ListenerInkSource(controller);
  await tester.pumpWidget(Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 100, top: 100),
        child: SizedBox(width: 400, height: 400, child: source.wrap(const SizedBox.expand())),
      ),
    ),
  ));
  return controller;
}

Duration _ms(num ms) => Duration(microseconds: (ms * 1000).round());

Future<void> _stroke(WidgetTester tester, PointerDeviceKind kind, Offset from, Offset to,
    {int buttons = kPrimaryButton, int steps = 5, double t0 = 0}) async {
  final g = await tester.createGesture(kind: kind, buttons: buttons);
  await g.down(_origin + from, timeStamp: _ms(t0));
  for (var i = 1; i <= steps; i++) {
    await g.moveTo(_origin + Offset.lerp(from, to, i / steps)!, timeStamp: _ms(t0 + i * 4.167));
  }
  await g.up(timeStamp: _ms(t0 + steps * 4.167 + 1));
}

void main() {
  testWidgets('taps of one and two samples reach the grader, each by itself', (tester) async {
    final c = await _pump(tester);
    await _stroke(tester, PointerDeviceKind.stylus, const Offset(100, 250), const Offset(300, 250));
    for (final (i, x) in const [180.0, 192.0, 204.0].indexed) {
      // Down and up; down, a hair's move, and up. Quick and close together.
      await _stroke(tester, PointerDeviceKind.stylus, Offset(x, 180), Offset(x + i * 0.4, 180), steps: i == 0 ? 0 : 1, t0: 400.0 + i * 60);
    }
    expect(c.inkStrokes, hasLength(4));
    expect(c.inkStrokes.skip(1).every((s) => s.samples.length <= 3), isTrue);
    expect(const ScribbleErase().rubbedOut(c.inkStrokes.last, c.inkStrokes.toList(), 150), isEmpty);
    const frame = LessonFrame(left: 50, top: 100, width: 300, height: 200, baselineY: 250, unit: 150);
    expect(gradingStrokes(readInk(c.inkStrokes, frame)), hasLength(4));
  });

  testWidgets('a stylus stroke is recorded as pen with µs timestamps and local coords', (tester) async {
    final c = await _pump(tester);
    await _stroke(tester, PointerDeviceKind.stylus, const Offset(10, 10), const Offset(60, 10));
    expect(c.inkStrokes, hasLength(1));
    final s = c.inkStrokes.single;
    expect(s.kind, InkPointerKind.pen);
    expect(s.samples.first.x, 10);
    expect(s.samples.first.y, 10);
    expect(s.samples.length, 7); // down + 5 moves + up
    expect(s.samples.map((e) => e.tMicros).take(3), [0, 4167, 8334]);
    // TestGesture reports constant pressure: recorded as absent.
    expect(s.samples.every((e) => e.pressure == null), isTrue);
  });

  testWidgets('varying pen pressure is normalised by pressureMin/Max and kept', (tester) async {
    final c = await _pump(tester);
    const k = PointerDeviceKind.stylus;
    tester.binding.handlePointerEvent(const PointerAddedEvent(pointer: 7, device: 3, kind: k, position: Offset(110, 110)));
    tester.binding.handlePointerEvent(const PointerDownEvent(
        pointer: 7, device: 3, kind: k, position: Offset(110, 110), pressure: 0.5, pressureMin: 0, pressureMax: 2, tilt: 0.3));
    tester.binding.handlePointerEvent(PointerMoveEvent(
        pointer: 7, device: 3, kind: k, position: const Offset(120, 110), timeStamp: _ms(4), pressure: 1.0, pressureMin: 0, pressureMax: 2, tilt: 0.3));
    tester.binding.handlePointerEvent(PointerMoveEvent(
        pointer: 7, device: 3, kind: k, position: const Offset(130, 110), timeStamp: _ms(8), pressure: 1.6, pressureMin: 0, pressureMax: 2, tilt: 0.3));
    tester.binding.handlePointerEvent(PointerUpEvent(
        pointer: 7, device: 3, kind: k, position: const Offset(130, 110), timeStamp: _ms(9), pressureMin: 0, pressureMax: 2));
    await tester.pump();
    final s = c.inkStrokes.single;
    expect(s.samples.map((e) => e.pressure).take(3), [0.25, 0.5, 0.8]);
    expect(s.samples.last.pressure, 0.8, reason: 'the up sample (pressure 0) takes the previous pressure');
  });

  testWidgets('a palm touch during a pen stroke creates no ink', (tester) async {
    final c = await _pump(tester);
    final pen = await tester.createGesture(kind: PointerDeviceKind.stylus);
    final palm = await tester.createGesture(kind: PointerDeviceKind.touch);
    await pen.down(_origin + const Offset(20, 20));
    await pen.moveTo(_origin + const Offset(40, 30));
    await palm.down(_origin + const Offset(300, 300));
    await palm.moveTo(_origin + const Offset(310, 320));
    await pen.moveTo(_origin + const Offset(60, 40));
    await palm.moveTo(_origin + const Offset(320, 340));
    await pen.up();
    await palm.up();
    expect(c.strokes, hasLength(1), reason: 'no touch stroke, not even a cancelled one');
    expect(c.inkStrokes.single.kind, InkPointerKind.pen);
    expect(c.inkStrokes.single.samples.map((s) => s.x), [20, 40, 60]);
  });

  testWidgets('pen-down cancels a touch stroke in progress', (tester) async {
    final c = await _pump(tester);
    final palm = await tester.createGesture(kind: PointerDeviceKind.touch);
    await palm.down(_origin + const Offset(300, 300));
    await palm.moveTo(_origin + const Offset(310, 310));
    expect(c.activeStroke?.kind, InkPointerKind.touch);
    await _stroke(tester, PointerDeviceKind.stylus, const Offset(10, 10), const Offset(50, 50));
    await palm.moveTo(_origin + const Offset(320, 320));
    await palm.up();
    expect(c.strokes.where((s) => s.cancelled).single.kind, InkPointerKind.touch);
    expect(c.inkStrokes.single.kind, InkPointerKind.pen);
  });

  testWidgets('sticky pen mode: after a pen, touch does not ink until re-enabled', (tester) async {
    final c = await _pump(tester);
    await _stroke(tester, PointerDeviceKind.touch, const Offset(10, 10), const Offset(50, 10));
    expect(c.inkStrokes, hasLength(1), reason: 'touch inks before any pen is seen');
    await _stroke(tester, PointerDeviceKind.stylus, const Offset(10, 50), const Offset(50, 50));
    expect(c.allowTouch, isFalse);
    await _stroke(tester, PointerDeviceKind.touch, const Offset(10, 90), const Offset(50, 90));
    expect(c.inkStrokes, hasLength(2));
    c.allowTouch = true;
    await _stroke(tester, PointerDeviceKind.touch, const Offset(10, 130), const Offset(50, 130));
    expect(c.inkStrokes, hasLength(3));
    expect(c.inkStrokes.last.kind, InkPointerKind.touch);
  });

  testWidgets('pen hover alone enables pen mode and is kept as in-air samples', (tester) async {
    final c = await _pump(tester);
    final pen = await tester.createGesture(kind: PointerDeviceKind.stylus);
    await pen.addPointer(location: _origin + const Offset(5, 5), timeStamp: _ms(0));
    await pen.moveTo(_origin + const Offset(8, 8), timeStamp: _ms(4));
    await pen.moveTo(_origin + const Offset(10, 10), timeStamp: _ms(8));
    expect(c.penSeen, isTrue);
    expect(c.hoverSeen, isTrue);
    await _stroke(tester, PointerDeviceKind.touch, const Offset(100, 100), const Offset(150, 150));
    expect(c.inkStrokes, isEmpty);

    await pen.down(_origin + const Offset(10, 10), timeStamp: _ms(20));
    await pen.moveTo(_origin + const Offset(30, 10), timeStamp: _ms(24));
    await pen.up(timeStamp: _ms(28));
    final s = c.inkStrokes.single;
    expect(s.hoverBefore.length, greaterThanOrEqualTo(2));
    expect(s.hoverBefore.last.x, 10);
    expect(s.hoverBefore.every((h) => h.pressure == null), isTrue);
  });

  testWidgets('very large touch contacts (palms) are rejected', (tester) async {
    final c = await _pump(tester);
    tester.binding.handlePointerEvent(const PointerDownEvent(
        pointer: 9, kind: PointerDeviceKind.touch, position: Offset(200, 200), radiusMajor: 40));
    tester.binding.handlePointerEvent(const PointerMoveEvent(
        pointer: 9, kind: PointerDeviceKind.touch, position: Offset(210, 210), radiusMajor: 40));
    tester.binding.handlePointerEvent(const PointerUpEvent(pointer: 9, kind: PointerDeviceKind.touch, position: Offset(210, 210)));
    await tester.pump();
    expect(c.strokes, isEmpty);
  });

  testWidgets('mouse: only the primary button inks', (tester) async {
    final c = await _pump(tester);
    await _stroke(tester, PointerDeviceKind.mouse, const Offset(10, 10), const Offset(50, 10), buttons: kSecondaryButton);
    expect(c.strokes, isEmpty);
    await _stroke(tester, PointerDeviceKind.mouse, const Offset(10, 10), const Offset(50, 10));
    expect(c.inkStrokes.single.kind, InkPointerKind.mouse);
  });

  testWidgets('the eraser end (buttons & 32) undoes the last stroke', (tester) async {
    final c = await _pump(tester);
    await _stroke(tester, PointerDeviceKind.stylus, const Offset(10, 10), const Offset(50, 10));
    await _stroke(tester, PointerDeviceKind.stylus, const Offset(10, 50), const Offset(50, 50));
    await _stroke(tester, PointerDeviceKind.stylus, const Offset(10, 90), const Offset(50, 90),
        buttons: kPrimaryButton | kEraserButtonBit);
    expect(c.inkStrokes, hasLength(1));
    expect(c.undoLog.single.action, UndoAction.undo);
  });

  testWidgets('every move sample is kept in order (no per-frame dropping)', (tester) async {
    final c = await _pump(tester);
    await _stroke(tester, PointerDeviceKind.stylus, const Offset(0, 0), const Offset(200, 0), steps: 40);
    final xs = c.inkStrokes.single.samples.map((s) => s.x).toList();
    expect(xs.length, 42); // down + 40 moves + up
    for (var i = 1; i < 41; i++) {
      expect(xs[i], greaterThan(xs[i - 1]));
    }
  });
}
