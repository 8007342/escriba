import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:escriba/app/hint_sequence.dart';
import 'package:escriba/app/view_models.dart' show StrokeDemoView;
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/ink/ink_controller.dart';
import 'package:escriba/ink/render/brushes.dart';
import 'package:escriba/learning/learning.dart' show MasteryState;
import 'package:escriba/notebook/pages/card/breath_layer.dart';
import 'package:escriba/notebook/pages/card/slot_layers.dart';
import 'package:escriba/notebook/pages/card/wipe_layer.dart';
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts;

const surface = Size(600, 200);
const em = 100.0;
const frame = LessonFrame(left: 50, top: 20, width: 500, height: 160, baselineY: 130, unit: em);
const ms = Duration(milliseconds: 1);

/// Three red lines across the box, at a fifth, a half and four fifths of it.
const demo = StrokeDemoView(
  glyph: 'мама',
  cellSpace: true,
  strokes: [
    [Offset(0, 0.2), Offset(1, 0.2)],
    [Offset(0, 0.5), Offset(1, 0.5)],
    [Offset(0, 0.8), Offset(1, 0.8)],
  ],
);

void main() {
  setUpAll(loadScriptFonts);

  final key = GlobalKey();

  /// The layers of the writing box as the page stacks them, without the page.
  Future<(HintSequence, InkController)> pump(
    WidgetTester t, {
    TextDirection direction = TextDirection.ltr,
    bool square = false,
    String text = 'мама',
    double angle = 0,
    bool reduceMotion = false,
  }) async {
    t.view.physicalSize = surface;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final hint = HintSequence(), ink = InkController();
    const box = Rect.fromLTWH(50, 20, 500, 160);
    final g = SlotGeometry(
      frame: frame,
      box: box,
      emRect: Rect.fromLTWH(250, frame.baselineY - 0.88 * em, em, em),
      reading: box.inflate(16),
      direction: direction,
      ink: ink,
      brush: const PressurePenBrush(),
      text: text,
      glyphStyle: const TextStyle(fontFamily: 'Neucha', fontSize: em, height: 1),
      square: square,
      leftHanded: false,
    );
    await t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: RepaintBoundary(
            key: key,
            child: ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: Transform.rotate(
                angle: angle,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BreathLayer(geometry: g, hint: hint),
                    InkSurface(controller: ink, brush: g.brush, guide: GuideKind.none, frame: frame),
                    WipeLayer(geometry: g, hint: hint, demo: StrokeDemoView(glyph: text, cellSpace: true, strokes: demo.strokes)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    hint
      ..start(
        HintInputs(
          state: MasteryState.acquired,
          strokes: 8,
          characters: text.runes.length,
          known: 0.5,
          fullShown: 0,
          patience: const Duration(seconds: 3),
          rtl: direction == TextDirection.rtl,
          square: square,
        ),
      )
      ..strokesReady();
    addTearDown(hint.dispose);
    return (hint, ink);
  }

  Future<ByteData> pixels(WidgetTester t) async {
    final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return (await t.runAsync(() async {
      final image = await b.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return data!;
    }))!;
  }

  (int, int, int) at(ByteData d, double x, double y) {
    final i = (y.round() * surface.width.round() + x.round()) * 4;
    return (d.getUint8(i), d.getUint8(i + 1), d.getUint8(i + 2));
  }

  bool red(ByteData d, double x, double y) {
    final (r, g, _) = at(d, x, y);
    return r - g > 60;
  }

  /// Neither red (at most its soft edge) nor ink.
  bool clear(ByteData d, double x, double y) {
    final (r, g, b) = at(d, x, y);
    return r - g < 60 && (g - b).abs() < 12 && r > 180;
  }

  /// Shows the strokes, whole.
  Future<void> strokes(WidgetTester t, HintSequence hint) async {
    hint
      ..tap()
      ..tap();
    await t.pump();
    await t.pumpAndSettle();
    expect(t.state<StrokeOrderDemoState>(find.byType(StrokeOrderDemo)).finished, isTrue);
  }

  Future<void> draw(WidgetTester t, HintSequence hint, List<Offset> points) async {
    final g = await t.startGesture(points.first, kind: ui.PointerDeviceKind.stylus);
    hint.penDown(Offset((points.first.dx - 50) / 500, (points.first.dy - 20) / 160));
    for (final p in points.skip(1)) {
      await g.moveTo(p);
      await t.pump(ms * 8);
    }
    await g.up();
    await t.pump();
  }

  const lineY = 20 + 0.5 * 160;

  testWidgets('red goes around the pen and stays gone; far from it, it stays', (t) async {
    final (hint, _) = await pump(t);
    await strokes(t, hint);
    var d = await pixels(t);
    expect([for (final x in [150.0, 250.0, 350.0, 500.0]) red(d, x, lineY)], everyElement(isTrue));

    // A stroke just above the middle line, from 150 to 250.
    await draw(t, hint, [for (var x = 150.0; x <= 250; x += 5) Offset(x, lineY - 8)]);
    d = await pixels(t);
    for (final x in [150.0, 200.0, 250.0, 268.0]) {
      expect(clear(d, x, lineY + 2), isTrue, reason: 'under the pen and just ahead of it, at $x');
    }
    expect(red(d, 300, lineY), isTrue, reason: 'half an em ahead: the next letter keeps its strokes');
    expect(red(d, 400, lineY), isTrue);
    expect(red(d, 200, 20 + 0.8 * 160), isTrue, reason: 'the strokes under it');

    await t.pump(const Duration(seconds: 5));
    d = await pixels(t);
    expect(red(d, 200, lineY), isFalse);

    // Asked for again, they are whole again.
    hint.tap();
    await t.pump();
    await t.pumpAndSettle();
    expect(red(await pixels(t), 200, lineY), isTrue);
  });

  testWidgets('from right to left the other way, in square cells round', (t) async {
    for (final (direction, square, left, right) in [
      (TextDirection.ltr, false, true, false),
      (TextDirection.rtl, false, false, true),
      (TextDirection.ltr, true, true, true),
    ]) {
      final (hint, _) = await pump(t, direction: direction, square: square);
      await strokes(t, hint);
      await draw(t, hint, [const Offset(300, lineY), const Offset(301, lineY)]);
      final d = await pixels(t);
      expect((red(d, 300 - 22, lineY), red(d, 300 + 22, lineY)), (left, right), reason: '$direction $square');
      expect((red(d, 300 - 50, lineY), red(d, 300 + 50, lineY)), (true, true));
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets("the learner's ink is the same with and without the wipe", (t) async {
    final points = [for (var x = 150.0; x <= 400; x += 5) Offset(x, 60 + (x % 40))];
    Future<ByteData> run({required bool wiped}) async {
      final (hint, _) = await pump(t);
      if (wiped) await strokes(t, hint);
      await draw(t, hint, points);
      // Leave only the ink.
      hint.finish();
      await t.pump(ms * 200);
      await t.pump();
      final d = await pixels(t);
      await t.pumpWidget(const SizedBox());
      return d;
    }

    final (plain, over) = (await run(wiped: false), await run(wiped: true));
    expect(over.buffer.asUint8List(), plain.buffer.asUint8List());
  });

  testWidgets('the pen repaints neither the grey model nor, between places, the red', (t) async {
    final (hint, ink) = await pump(t);
    await strokes(t, hint);
    final wipe = t.state<WipeLayerState>(find.byType(WipeLayer)).wipe;
    final layers = [
      for (final k in ['breath-layer', 'wipe-layer']) t.renderObject(find.byKey(Key(k))),
    ];
    final painted = <RenderObject, int>{for (final l in layers) l: 0};
    debugOnProfilePaint = (r) {
      if (painted.containsKey(r)) painted[r] = painted[r]! + 1;
    };
    debugProfilePaintsEnabled = true;
    addTearDown(() {
      debugProfilePaintsEnabled = false;
      debugOnProfilePaint = null;
    });
    // One em in a hundred samples.
    await draw(t, hint, [for (var i = 0; i <= 100; i++) Offset(150 + i.toDouble(), lineY)]);
    debugProfilePaintsEnabled = false;
    debugOnProfilePaint = null;
    expect(ink.inkStrokes.single.samples.length, greaterThan(90));
    expect(wipe.places, inInclusiveRange(18, 22));
    expect(painted[layers[0]], 0);
    expect(painted[layers[1]], inInclusiveRange(1, 22));
  });

  testWidgets('a tap on the eye shows the first ink within a tenth of a second', (t) async {
    for (final direction in TextDirection.values) {
      for (final (text, square) in [('ма', false), ('мамамама', false), ('猫が', true)]) {
        final (hint, _) = await pump(t, direction: direction, text: text, square: square);
        hint.tap();
        await t.pump();
        await t.pump(ms * 100);
        final d = await pixels(t);
        var n = 0;
        for (var i = 0; i < d.lengthInBytes; i += 4) {
          if (d.getUint8(i) < 235) n++;
        }
        expect(n, greaterThan(60), reason: '$text $direction');
        expect(hint.sweep, lessThan(0.7), reason: 'the rest follows');
        await t.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('the model appears along the writing direction, and the pen does not stop it', (t) async {
    for (final direction in TextDirection.values) {
      final (hint, _) = await pump(t, direction: direction);
      hint.tap();
      await t.pump();
      await t.pump(hintWaits(HintInputs(state: MasteryState.acquired, strokes: 8, characters: 4, known: .5, fullShown: 0, patience: ms * 3000)).fadeIn * 0.35);
      hint.penDown(const Offset(0.9, 0.5));
      final d = await pixels(t);
      int ink(double from, double to) {
        var n = 0;
        for (var y = 20.0; y < 180; y += 2) {
          for (var x = from; x < to; x += 2) {
            if (at(d, x, y).$1 < 230) n++;
          }
        }
        return n;
      }

      final (first, last) = direction == TextDirection.ltr ? (ink(50, 260), ink(340, 550)) : (ink(340, 550), ink(50, 260));
      expect(first, greaterThan(100), reason: '$direction');
      expect(last, 0, reason: '$direction');
      expect(SchedulerBinding.instance.transientCallbackCount, greaterThan(0), reason: 'it goes on');
      await t.pumpAndSettle();
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      await t.pumpWidget(const SizedBox());
    }
  });

  testWidgets('at the end the grey is gone within 200 ms, and nothing is left running', (t) async {
    final (hint, _) = await pump(t);
    await strokes(t, hint);
    hint.finish();
    await t.pump();
    await t.pump(ms * 200);
    await t.pump();
    final d = await pixels(t);
    for (var i = 0; i < d.lengthInBytes; i += 4) {
      if (d.getUint8(i) != 255) fail('something is left in the box');
    }
    await t.pumpAndSettle();
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
  });

  testWidgets('in a turned box the red goes where the pen is', (t) async {
    final (hint, _) = await pump(t, angle: 0.2);
    await strokes(t, hint);
    final box = t.renderObject<RenderBox>(find.byType(WipeLayer));
    final line = [for (var x = 150.0; x <= 250; x += 5) box.localToGlobal(Offset(x, lineY))];
    expect(red(await pixels(t), line[10].dx, line[10].dy), isTrue);
    // Beside the line, so that the ink does not hide it.
    await draw(t, hint, [for (var x = 150.0; x <= 250; x += 5) box.localToGlobal(Offset(x, lineY - 8))]);
    expect(red(await pixels(t), line[10].dx, line[10].dy + 2), isFalse);
  });
}
