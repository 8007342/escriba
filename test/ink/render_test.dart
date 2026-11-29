import 'dart:math' as math;

import 'package:escriba/ink/model.dart';
import 'package:escriba/ink/render/brushes.dart';
import 'package:escriba/ink/render/filters.dart';
import 'package:flutter_test/flutter_test.dart';

List<InkPoint> _line(double x0, double y0, double x1, double y1, {int n = 20, double p = 0.5}) => [
  for (var i = 0; i <= n; i++) InkPoint(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, i * 4167, p),
];

List<InkSample> _samples(double length, int dtMicros, {int n = 30}) => [
  for (var i = 0; i <= n; i++) InkSample(x: length * i / n, y: 100, tMicros: i * dtMicros),
];

void main() {
  group('broad nib', () {
    test('width depends on stroke direction relative to the nib angle', () {
      const nib = BroadNibBrush(size: 10, hairline: 1, nibAngle: 0, pressureEffect: 0);
      final horizontal = nib.outline(_line(0, 0, 100, 0)).getBounds();
      final vertical = nib.outline(_line(0, 0, 0, 100)).getBounds();
      // Moving along the nib edge leaves a hairline; across it, the full nib.
      expect(horizontal.height, closeTo(1, 1e-6));
      expect(vertical.width, closeTo(10, 1e-6));
      expect(nib.widthFor(0), closeTo(1, 1e-9));
      expect(nib.widthFor(math.pi / 2), closeTo(10, 1e-9));
    });

    test('a 45° nib makes 45° strokes thin and 135° strokes thick', () {
      const nib = BroadNibBrush(size: 10, hairline: 1, nibAngle: math.pi / 4, pressureEffect: 0);
      expect(nib.widthFor(math.pi / 4), closeTo(1, 1e-9));
      expect(nib.widthFor(3 * math.pi / 4), closeTo(10, 1e-9));
      // Horizontal: W·sin45 + h·cos45 thick, measured on the path bounds.
      final h = nib.outline(_line(0, 0, 100, 0)).getBounds();
      expect(h.height, closeTo(nib.widthFor(0), 1e-6));
      expect(h.height, closeTo((10 + 1) * math.sqrt1_2, 1e-6));
    });

    test('outline covers the path and nothing far from it', () {
      const nib = BroadNibBrush(size: 10, hairline: 1, nibAngle: math.pi / 4);
      final path = nib.outline(_line(0, 0, 100, 0));
      for (final x in [5.0, 50.0, 95.0]) {
        expect(path.contains(Offset(x, 0)), isTrue);
      }
      expect(path.contains(const Offset(50, 6)), isFalse);
    });

    test('a single sample draws one nib footprint', () {
      const nib = BroadNibBrush(size: 10, hairline: 2, nibAngle: 0, pressureEffect: 0);
      final b = nib.outline([const InkPoint(0, 0, 0, .5)]).getBounds();
      expect(b.width, closeTo(10, 1e-6));
      expect(b.height, closeTo(2, 1e-6));
    });
  });

  test('convexHull returns the extreme points', () {
    final hull = convexHull(const [
      Offset(0, 0),
      Offset(2, 0),
      Offset(1, 1),
      Offset(2, 2),
      Offset(0, 2),
      Offset(1, .5),
    ]);
    expect(hull.toSet(), {const Offset(0, 0), const Offset(2, 0), const Offset(2, 2), const Offset(0, 2)});
  });

  group('pressure pen', () {
    test('without device pressure, slow strokes render wider than fast ones', () {
      const pen = PressurePenBrush(size: 10, smooth: false);
      double height(List<InkSample> s) => pen.outline(displayPoints(s, smooth: false)).getBounds().height;
      final slow = height(_samples(150, 20000)); // 250 px/s
      final fast = height(_samples(150, 1000)); // 5000 px/s
      expect(slow, greaterThan(fast + 1));
    });

    test('real pressure drives width', () {
      const pen = PressurePenBrush(size: 10, smooth: false);
      final light = pen.outline(_line(0, 0, 100, 0, p: 0.1)).getBounds().height;
      final heavy = pen.outline(_line(0, 0, 100, 0, p: 0.9)).getBounds().height;
      expect(heavy, greaterThan(light + 2));
    });

    test('monoline width ignores pressure', () {
      const mono = MonolineBrush(size: 6);
      final a = mono.outline(_line(0, 0, 100, 0, p: 0.1)).getBounds().height;
      final b = mono.outline(_line(0, 0, 100, 0, p: 0.9)).getBounds().height;
      expect(a, closeTo(b, 0.01));
    });

    test('pointed brush tapers: ends are thinner than the middle', () {
      const brush = PointedBrush(size: 12);
      final path = brush.outline(_line(0, 0, 200, 0, n: 60, p: .7));
      final mid = path.contains(const Offset(100, 4));
      final tip = path.contains(const Offset(198, 4));
      expect(mid, isTrue);
      expect(tip, isFalse);
    });
  });

  group('filters', () {
    test('simulated pressure falls with speed', () {
      final slow = simulatedPressure(_samples(30, 20000));
      final fast = simulatedPressure(_samples(300, 2000));
      expect(slow.last, greaterThan(fast.last));
      expect(fast.every((p) => p >= 0.15 && p <= 1), isTrue);
    });

    test('1€ filter reduces jitter on a still pen and passes constants', () {
      final f = OneEuroFilter();
      final rnd = math.Random(1);
      final out = <double>[];
      for (var i = 0; i < 200; i++) {
        out.add(f.filter(50 + (rnd.nextDouble() - .5) * 2, i / 240));
      }
      double sd(List<double> v) {
        final m = v.reduce((a, b) => a + b) / v.length;
        return math.sqrt(v.map((x) => (x - m) * (x - m)).reduce((a, b) => a + b) / v.length);
      }

      expect(sd(out.sublist(50)), lessThan(0.577 / 2), reason: 'raw sd of U(-1,1) ≈ 0.577');
      final g = OneEuroFilter();
      for (var i = 0; i < 10; i++) {
        expect(g.filter(7, i / 100), 7);
      }
    });

    test('displayPoints keep raw samples untouched and end at the raw lift point', () {
      final raw = [
        for (var i = 0; i < 10; i++)
          InkSample(x: i * 10.0 + (i.isEven ? 1 : -1), y: 0, tMicros: i * 4167, pressure: .5),
      ];
      final copy = List.of(raw);
      final pts = displayPoints(raw);
      expect(raw, copy);
      expect(pts.last.x, raw.last.x);
      expect(pts.map((p) => p.pressure).toSet(), {.5});
    });
  });
}
