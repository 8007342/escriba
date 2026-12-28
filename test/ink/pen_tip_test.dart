import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/ink/render/filters.dart';
import 'package:escriba/ink/render/brushes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final naskh = ScriptInfo.of('arab').styles.first;
  BroadNibBrush nib(double size) =>
      brushFor(naskh.brushKind, size: size, nibAngle: naskh.nibAngle) as BroadNibBrush;

  test('the naskh nib is thick along the line and thin down an alif, as in the model font', () {
    final b = nib(10);
    final line = b.widthFor(0), alif = b.widthFor(math.pi / 2);
    // Amiri: 0.087 em along the line, 0.034 to 0.045 em downwards.
    expect(line / alif, inInclusiveRange(1.8, 2.6));
    expect(b.widthFor(30 * math.pi / 180), greaterThan(b.widthFor(-50 * math.pi / 180)));
  });

  test('a tap leaves a square dot, not a sliver', () {
    final b = nib(10).outline(const [InkPoint(50, 50, 0, 0.5)]).getBounds();
    expect(b.width, greaterThan(9));
    expect(b.height, greaterThan(9));
    expect(b.center.dx, closeTo(50, 0.01));
  });

  test('every tip gets finer with the letters and never coarser than usual', () {
    for (final kind in BrushKind.values) {
      final sizes = [for (final u in [30.0, 60.0, 90.0, 120.0, 240.0]) ScriptStyle.brushSizeFor(kind, unit: u)];
      for (var i = 1; i < sizes.length; i++) {
        expect(sizes[i], greaterThanOrEqualTo(sizes[i - 1]));
      }
      expect(sizes.first, lessThan(sizes.last), reason: '$kind');
      expect(sizes.first, lessThanOrEqualTo(30 * 0.081), reason: '$kind leaves room between strokes');
    }
  });
}
