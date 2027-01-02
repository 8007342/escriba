// Draws the versions of the axolotl side by side: in ink, by a shaky hand, and
// as the red strokes.
//   flutter test --no-pub --update-goldens tool/axolotl/versions_shots_test.dart
import 'dart:math' as math;

import 'package:escriba/app/view_models.dart' show PenSettings, PenTip, StrokeDemoView;
import 'package:escriba/ink/model.dart';
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadUiFonts;
import 'versions.dart';

const _cell = 260.0;

class _Sheet extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(NotebookPalette.paper, BlendMode.src);
    for (final (i, e) in versions.entries.indexed) {
      for (var row = 0; row < 4; row++) {
        final box = Rect.fromLTWH(i * _cell + 20, row * _cell + 30, 220, 220);
        if (row == 2) {
          StrokeDemoPainter(StrokeDemoView(glyph: 'x', strokes: e.value, cellSpace: true), box, 1).paint(canvas, size);
          continue;
        }
        final small = row == 3;
        final b = small ? Rect.fromLTWH(box.left, box.top, 90, 90) : box;
        final r = math.Random(5 + i);
        for (final s in e.value) {
          var w = Offset.zero;
          final off = Offset(r.nextDouble() - 0.5, r.nextDouble() - 0.5) * (row == 1 ? 0.07 : 0);
          final pts = [
            for (final p in s)
              () {
                w = w * 0.85 + Offset(r.nextDouble() - 0.5, r.nextDouble() - 0.5) * (row == 1 ? 0.016 : 0);
                return p + w + off;
              }(),
          ];
          final tip = row == 1 ? PenTip.round : PenTip.round;
          PenSettings(tip: tip).brushOn(unit: b.width * 0.5, nibWidth: 0.075, nibAngle: -0.61).paintStroke(canvas, [
            for (final (k, p) in pts.indexed)
              InkSample(x: b.left + p.dx * b.width, y: b.top + p.dy * b.height, tMicros: k * 12000, pressure: 0.5),
          ]);
        }
      }
      (TextPainter(
        text: TextSpan(text: e.key, style: const TextStyle(fontFamily: 'Kalam', fontSize: 18, color: NotebookPalette.pencil)),
        textDirection: TextDirection.ltr,
      )..layout()).paint(canvas, Offset(i * _cell + 24, 2));
    }
  }

  @override
  bool shouldRepaint(_Sheet old) => false;
}

void main() {
  setUpAll(loadUiFonts);
  testWidgets('versions', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(_cell * versions.length, _cell * 4);
    addTearDown(t.view.reset);
    await t.pumpWidget(CustomPaint(painter: _Sheet(), size: Size.infinite));
    await expectLater(find.byType(CustomPaint), matchesGoldenFile('../../docs/ux/axolotl/versions.png'));
  });
}
