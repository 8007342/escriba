// Renders every effect as a strip of moments, and the inks, into docs/ux/nf/:
//   flutter test --no-pub tool/ux_shots/effect_strips_test.dart --update-goldens
import 'package:escriba/app/rewards.dart' show Effect;
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/view_models.dart' show InkColor, PenSettings;
import 'package:escriba/grading/ref_strokes.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/notebook/pages/card/bling_layer.dart';
import 'package:escriba/notebook/pages/card/fire_layer.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show loadUiFonts;

const _box = 142.0, _cell = 190.0;

/// [glyph] written along its strokes with [pen], in a box of the iPad's size.
class Written {
  Written(this.script, RefGlyph glyph, {this.pen = const PenSettings()})
    : strokes = [
        for (final s in glyph.strokes)
          InkStroke(InkPointerKind.pen, samples: _samples(s)),
      ];

  final String script;
  final PenSettings pen;
  final List<InkStroke> strokes;

  static const unit = _box * 0.8, baseline = 24 + _box * 0.75;
  static const box = Rect.fromLTWH(24, 24, _box, _box);

  static List<InkSample> _samples(RefStroke s) {
    final out = <InkSample>[];
    final left = box.center.dx - unit / 2, top = baseline - 0.88 * unit;
    for (var i = 0; i + 1 < s.median.length; i++) {
      final a = s.median[i], b = s.median[i + 1];
      for (var k = 0; k < 4; k++) {
        out.add(
          InkSample(
            x: left + unit * (a.x + (b.x - a.x) * k / 4),
            y: top + unit * (a.y + (b.y - a.y) * k / 4),
            tMicros: out.length * 8000,
            pressure: 0.5,
          ),
        );
      }
    }
    return out;
  }

  void paint(Canvas canvas, Effect effect, double t, {bool still = false}) {
    final style = ScriptInfo.of(script).styles.first;
    final brush = pen.brushOn(unit: unit, nibWidth: style.nibWidth, nibAngle: style.nibAngle);
    canvas
      ..drawRect(box, penPaint(const Color(0x383E6FB0), width: 1))
      ..drawLine(const Offset(24, baseline), const Offset(24 + _box, baseline), penPaint(const Color(0x733E6FB0), width: 1.5));
    for (final s in strokes) {
      brush.paintStroke(canvas, s.samples);
    }
    BlingPainter(
      effect: effect,
      trace: InkTrace(strokes, brush),
      box: box,
      baselineY: baseline,
      rtl: script == 'arab',
      t: t,
      still: still,
    ).paint(canvas, const Size.square(_cell));
  }
}

class _Strips extends CustomPainter {
  _Strips(this.rows);

  final List<(Effect, Written)> rows;
  static const moments = [0.0, 0.15, 0.3, 0.45, 0.6, 0.8, 1.0];

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawColor(NotebookPalette.paper, BlendMode.src)
      ..scale(2);
    void label(String text, Offset at) {
      final tp = TextPainter(
        text: TextSpan(text: text, style: const TextStyle(fontFamily: 'Kalam', fontSize: 13, color: NotebookPalette.pencil)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, at);
    }

    for (final (r, (effect, ink)) in rows.indexed) {
      for (var c = 0; c <= moments.length; c++) {
        canvas
          ..save()
          ..translate(c * _cell, r * _cell);
        final last = c == moments.length;
        ink.paint(canvas, effect, last ? 1 : moments[c], still: last);
        label(last ? '${effect.name}: reduced motion' : '${effect.name} ${(moments[c] * effect.ms).round()} ms', const Offset(24, 4));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_Strips old) => false;
}

class _Fires extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawColor(NotebookPalette.paper, BlendMode.src)
      ..scale(2);
    for (final (i, v) in const [0.0, 0.5, 1.0].indexed) {
      canvas
        ..save()
        ..translate(i * _cell, 0)
        ..drawRect(Written.box, penPaint(const Color(0x383E6FB0), width: 1));
      FirePainter(Written.box, AlwaysStoppedAnimation(v)).paint(canvas, size);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Fires old) => false;
}

void main() {
  setUpAll(loadUiFonts);

  Future<void> shot(WidgetTester tester, CustomPainter painter, Size size, String name) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RepaintBoundary(child: CustomPaint(painter: painter, size: Size.infinite)));
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('../../docs/ux/nf/$name.png'));
  }

  Written of(String script, String set, String glyph, [PenSettings pen = const PenSettings()]) =>
      Written(script, loadRefs([glyph], set: set)[glyph]!, pen: pen);

  const wide = PenSettings();
  const strip = Size(_cell * 8, _cell * 5);
  testWidgets('good', (t) async {
    await shot(
      t,
      _Strips([
        (Effect.glint, of('cyrl', 'cyrl', 'ж')),
        (Effect.glint, of('arab', 'arab', 'ع')),
        (Effect.wetInk, of('latn', 'latn', 'R')),
        (Effect.lineLight, of('cyrl', 'cyrl', 'б')),
        (Effect.bloom, of('arab', 'arab', 'ع', wide.copyWith(color: InkColor.teal))),
      ]),
      strip,
      'effects-good',
    );
  });
  testWidgets('woah', (t) async {
    await shot(
      t,
      _Strips([
        (Effect.goldLeaf, of('hans', 'han', '学')),
        (Effect.raisedLight, of('arab', 'arab', 'ع', wide.copyWith(color: InkColor.lilac))),
        (Effect.starPoints, of('hans', 'han', '大')),
        (Effect.seal, of('hans', 'han', '学')),
        (Effect.illumination, of('latn', 'latn', 'R')),
      ]),
      strip,
      'effects-woah',
    );
  });
  testWidgets('fire', (t) => shot(t, _Fires(), const Size(_cell * 3, _cell), 'fire'));
}
