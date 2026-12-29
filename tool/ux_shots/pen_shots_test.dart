// Renders the calligraphy page and a sheet of pens into docs/ux/:
//   flutter test tool/ux_shots/pen_shots_test.dart --update-goldens
import 'package:escriba/app/app.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/ref_strokes.dart';
import 'package:escriba/ink/model.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  Future<void> page(WidgetTester tester, Size size, String name, {String? tab, String track = 'cyrl', PenSettings pen = const PenSettings()}) async {
    final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: [track]));
    final vms = await pumpReal(tester, size, s);
    vms.practice.setPen(pen);
    await tester.pump(const Duration(milliseconds: 500));
    if (tab != null) {
      await tester.tap(find.byKey(Key('tab-$tab')));
      await finishFlip(tester);
    }
    final where = find.byKey(Key(tab == null ? 'slot-target' : 'pen-try'));
    final r = tester.getRect(where);
    final g = await tester.startGesture(r.center - const Offset(60, 0));
    for (var i = 1; i <= 40; i++) {
      await g.moveTo(r.center + Offset(-60 + i * 3.0, (i ~/ 10).isEven ? -(i % 10) * 3.0 : -30 + (i % 10) * 3.0));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 100));
    await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/$name.png'));
    s.dispose();
  }

  const tablet = Size(1180, 820), phone = Size(390, 844);
  const gold = PenSettings(color: InkColor.violet, shimmer: Shimmer.gold);
  testWidgets('tablet pen', (t) => page(t, tablet, 'tablet-landscape-pen', tab: 'practice-pen', pen: gold));
  testWidgets('phone pen', (t) => page(t, phone, 'phone-portrait-pen', tab: 'practice-pen'));
  testWidgets('phone telugu, left hand', (t) => page(t, phone, 'phone-portrait-beta-left', track: 'telu', pen: const PenSettings(leftHanded: true)));

  testWidgets('pens', (tester) async {
    tester.view.physicalSize = const Size(1240, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final letters = [
      for (final (script, set, g) in [
        ('latn', 'latn', 'a'), ('latn', 'latn', 'R'), ('grek', 'grek', 'β'), ('cyrl', 'cyrl', 'ж'), ('deva', 'deva', 'क'),
        ('arab', 'arab', 'ع'), ('hans', 'han', '学'), ('hans', 'han', '大'), ('jpan', 'kana', 'あ'), ('hang', 'hangul', '가'),
      ])
        (ScriptInfo.of(script).styles.first, loadRefs([g], set: set)[g]!),
    ];
    await tester.pumpWidget(CustomPaint(painter: _Sheet(letters), size: Size.infinite));
    await expectLater(find.byType(CustomPaint), matchesGoldenFile('../../docs/ux/pens.png'));
  });
}

/// Rows of pens, columns of letters, each written along its strokes.
class _Sheet extends CustomPainter {
  const _Sheet(this.letters);

  final List<(ScriptStyle, RefGlyph)> letters;

  static const pens = [
    PenSettings(),
    PenSettings(shimmer: Shimmer.gold, color: InkColor.violet),
    PenSettings(tip: PenTip.brush, color: InkColor.black),
    PenSettings(tip: PenTip.round, color: InkColor.sepia),
    PenSettings(size: TipSize.broad, shimmer: Shimmer.silver, color: InkColor.teal),
    PenSettings(size: TipSize.fine, shimmer: Shimmer.rose, color: InkColor.plum),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFFFFEFB), BlendMode.src);
    const em = 104.0;
    for (final (row, pen) in pens.indexed) {
      for (final (col, (style, glyph)) in letters.indexed) {
        final o = Offset(12 + col * 122.0, 10 + row * 124.0);
        final brush = pen.brushOn(unit: em, nibWidth: style.nibWidth, nibAngle: style.nibAngle);
        for (final s in glyph.strokes) {
          // Eight samples between the points, 8 ms apart.
          final samples = <InkSample>[];
          for (var i = 0; i < s.median.length; i++) {
            final a = s.median[i], b = s.median[i + 1 < s.median.length ? i + 1 : i];
            for (var k = 0; k < 4; k++) {
              samples.add(InkSample(
                x: o.dx + em * (a.x + (b.x - a.x) * k / 4),
                y: o.dy + em * (a.y + (b.y - a.y) * k / 4),
                tMicros: samples.length * 8000,
              ));
            }
          }
          brush.paintStroke(canvas, samples);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Sheet old) => false;
}
