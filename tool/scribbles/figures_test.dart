// The poses, faces and hats on one sheet, and all scenes on others, by eye:
//   flutter test --no-pub tool/scribbles/figures_test.dart --update-goldens
// The pictures go to build/scribbles/.
import 'dart:math' as math;

import 'package:escriba/scribbles/art_shape.dart';
import 'package:escriba/scribbles/figures.dart';
import 'package:escriba/scribbles/mulberry.dart';
import 'package:escriba/scribbles/painter.dart';
import 'package:escriba/scribbles/scenes.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadUiFonts;
import '../../test/scribbles/scribble_helpers.dart';

void main() {
  setUpAll(loadUiFonts);

  testWidgets('poses', (tester) async {
    final cells = <(String, List<PenLine>)>[
      for (final (i, MapEntry(:key, :value)) in Pose.all.entries.indexed)
        (key, drawFigure(Figure(value), r: Mulberry32(i), face: value.face, hat: Hat.values[i % Hat.values.length])),
      for (final f in Face.values) (f.name, drawFigure(Figure(Pose.stand), r: Mulberry32(3), face: f)),
    ];
    await sheet(tester, 'poses', 9, const Size(150, 170), [
      for (final (name, l) in cells)
        (name, (canvas) {
          canvas.translate(75, 96);
          paintInk(
            canvas,
            SpecInk(const Turned(Offset.zero, Size(1, 1)), [for (final x in l) x.to((p) => p * 104)], ink: const Color(0xFF2F4FA8), pen: 2, scene: name),
            loadShippedLibrary(),
          );
        }),
    ]);
  });

  testWidgets('scenes', (tester) async {
    const blue = Color(0xFF2F4FA8), red = Color(0xFFC2571A);
    final library = loadShippedLibrary();
    const seed = int.fromEnvironment('SCRIBBLE_SEED', defaultValue: 1);
    await sheet(tester, 'scenes', 8, const Size(230, 250), [
      for (final s in allScenes)
        (s.id, (canvas) {
          final r = Mulberry32.stream(seed, s.id);
          Body? host;
          if (s.host case final h?) {
            final ids = [for (final a in library.art) if (h == Host.face ? noses.containsKey(a.id) : a.kind == 'main') a];
            final a = r.pick(ids);
            const big = 1.35;
            final w = a.aspect >= 1 ? big : big * a.aspect, rect = Rect.fromLTWH(-w / 2, -w / a.aspect, w, w / a.aspect);
            host = h == Host.paper ? Body(const Rect.fromLTWH(-1, -0.8, 2, 0.8)) : Body(rect, art: a, shape: shapeOf(a, library));
          }
          final out = stage(s, library, r, host: host, may: (_) => true, ink: red, other: blue);
          if (out == null) return;
          final all = host == null ? out.bounds : out.bounds.expandToInclude(host.rect);
          final k = math.min(80.0, math.min(214 / all.width, 216 / all.height));
          canvas.translate(115 - all.center.dx * k, 114 - all.center.dy * k);
          if (host != null) {
            canvas.save();
            canvas.translate(host.rect.center.dx * k, host.rect.center.dy * k);
            if (host.art case final a?) {
              paintArt(canvas, library, a.id, host.rect.width * k, blue, pen: 1.7);
            } else {
              canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: host.rect.width * k, height: host.rect.height * k), Paint()..color = const Color(0xFFFFF2A0));
            }
            canvas.restore();
          }
          paintInk(canvas, SpecInk(Turned.rect(Rect.zero), scaled(out.items, k), ink: red, pen: 1.9, scene: s.id), library);
        }),
    ]);
  });
}

Future<void> sheet(WidgetTester tester, String file, int across, Size cell, List<(String, void Function(Canvas))> of) async {
  tester.view.physicalSize = Size(cell.width * across, cell.height * (of.length / across).ceil());
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFFFFEFB),
        child: Wrap(
          children: [
            for (final (name, draw) in of)
              SizedBox.fromSize(
                size: cell,
                child: CustomPaint(
                  painter: _Draw(draw),
                  child: Align(alignment: Alignment.bottomLeft, child: Text(name, style: const TextStyle(fontFamily: 'Kalam', fontSize: 12, color: Color(0xFFC62828)))),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  await expectLater(find.byType(Wrap), matchesGoldenFile('../../build/scribbles/$file.png'));
}

class _Draw extends CustomPainter {
  _Draw(this.draw);

  final void Function(Canvas) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas);

  @override
  bool shouldRepaint(_Draw old) => true;
}
