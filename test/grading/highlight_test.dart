import 'package:escriba/grading/assessment.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/input.dart';
import 'package:escriba/grading/reference_mask.dart';
import 'package:escriba/grading/render/reference_renderer.dart';
import 'package:escriba/grading/stage0.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Error regions of the stage-0 comparison mapped back onto the ink
/// (handwriting-assessment spec, "Error regions").
void main() {
  const verifier = Stage0Verifier();
  final renderer = ReferenceMaskRenderer();
  Future<ReferenceMask> cy(String g) => renderer.render(g, const TextStyle(fontFamily: latinCyrillicFamily), latinFrame);
  Bounds inkBounds(List<GradingStroke> s) => Bounds.of([for (final st in s) for (final p in st.points) P2(p.x, p.y)])!;

  testWidgets('a missing part is a ghost where it belongs; an extra stroke is marked on the ink', (tester) async {
    await tester.runAsync(() async {
      await loadGradingFonts();
      final pe = await cy('П');
      final full = skeletonToCanvasStrokes(pe, latinFrame, perturb: jitter(1, amount: 0.2));
      final ok = verifier.assess(full, latinFrame, pe, []);
      expect(ok.legible, isTrue);
      expect(ok.highlight.missing, isEmpty);
      expect(ok.highlight.extra, isEmpty);
      expect(ok.highlight.model, isNotEmpty, reason: 'the model is always placed on the ink');

      // Without its right leg: П's bounds shrink, so the legs are matched
      // by the fit; the ghost must lie to the right of the written ink.
      final b = inkBounds(full);
      final noRight = [
        for (final s in full)
          if (s.points.where((p) => p.x < b.minX + b.width * 0.8).toList() case final pts when pts.length > 1)
            GradingStroke(pts),
      ];
      final missing = verifier.assess(noRight, latinFrame, pe, []);
      expect(missing.highlight.missing, isNotEmpty, reason: 'scores ${missing.scores.toJson()}');
      final ghost = Bounds.of(missing.highlight.missing.expand((l) => l))!;
      final written = inkBounds(noRight);
      expect(ghost.maxX, greaterThan(written.maxX - 2), reason: 'ghost $ghost, ink ${written.minX}..${written.maxX}');

      // An extra diagonal inside the box.
      final extraStroke = GradingStroke([
        for (var i = 0; i <= 10; i++) GPoint(b.minX + b.width * (0.2 + 0.06 * i), b.minY + b.height * (0.2 + 0.06 * i)),
      ]);
      final extra = verifier.assess([...full, extraStroke], latinFrame, pe, []);
      expect(extra.highlight.extra, isNotEmpty);
      final marked = extra.highlight.extra.expand((l) => l).toList();
      final onDiagonal = marked.where((p) => (p.x - b.minX) / b.width - (p.y - b.minY) / b.height < 0.08).length;
      expect(onDiagonal / marked.length, greaterThan(0.8), reason: 'the highlight is on the extra stroke');
    });
  });

  testWidgets('the font model is placed on the ink: same bounds as the attempt', (tester) async {
    await tester.runAsync(() async {
      await loadGradingFonts();
      final zhe = await cy('Ж');
      // Written small and off to the left of the box.
      final strokes = skeletonToCanvasStrokes(zhe, latinFrame, perturb: jitter(2, scale: 0.7, amount: 0.2, shift: const P2(-6, 3)));
      final a = verifier.assess(strokes, latinFrame, zhe, []);
      final t = a.highlight.fontTransform!;
      // The reference skeleton's bounds in the canvas, mapped by the model transform.
      final m = GridMapping(latinFrame);
      final r = zhe.skeletonBounds!;
      P2 canvas(double gx, double gy) => P2(gx / m.scale + m.originX, gy / m.scale + m.originY);
      final lo = t.apply(canvas(r.minX + 0.5, r.minY + 0.5)), hi = t.apply(canvas(r.maxX - 0.5, r.maxY - 0.5));
      final ink = inkBounds(strokes);
      const tol = 200 * 0.04;
      expect((lo.x - ink.minX).abs(), lessThan(tol), reason: 'left $lo vs $ink');
      expect((lo.y - ink.minY).abs(), lessThan(tol));
      expect((hi.x - ink.maxX).abs(), lessThan(tol));
      expect((hi.y - ink.maxY).abs(), lessThan(tol));
      // The model centrelines lie on the ink.
      final model = Bounds.of(a.highlight.model.expand((l) => l))!;
      expect((model.centerX - ink.centerX).abs(), lessThan(tol));
      expect((model.centerY - ink.centerY).abs(), lessThan(tol));
    });
  });

  test('an attempt with too little ink has no highlight', () {
    final ref = ReferenceMask.fromMask('x', 'k', rasterizeStrokes([
      [const P2(10, 10), const P2(50, 50)],
    ], penWidth: 4));
    final a = verifier.assess(canvasStrokes([
      [
        [100, 100],
        [100.5, 100.2],
      ],
    ]), latinFrame, ref, []);
    expect(a.feedbackKeys, [FeedbackKeys.tooLittleInk]);
    expect(a.highlight.hasErrors, isFalse);
  });
}
