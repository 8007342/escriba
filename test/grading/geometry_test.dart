import 'dart:math' as math;

import 'package:escriba/grading/geometry/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

List<P2> line(P2 a, P2 b, int n) => [for (var i = 0; i < n; i++) a + (b - a) * (i / (n - 1))];

void main() {
  test('thinning keeps every part, down to a 2×2 dot', () {
    final m = Mask(16, 16);
    for (final (x, y) in [(3, 3), (4, 3), (3, 4), (4, 4)]) {
      m.set(x, y);
    }
    for (var x = 2; x < 14; x++) {
      for (var y = 10; y < 13; y++) {
        m.set(x, y);
      }
    }
    final thin = zhangSuenThin(m);
    expect(connectedComponents(thin), hasLength(2));
    expect([for (final (x, y) in [(3, 3), (4, 3), (3, 4), (4, 4)]) thin.get(x, y)].where((v) => v), hasLength(1));
  });

  group('resample', () {
    test('equidistant points on an L shape', () {
      final pts = resample([const P2(0, 0), const P2(10, 0), const P2(10, 10)], 21);
      expect(pts.length, 21);
      for (var i = 1; i < pts.length; i++) {
        expect(pts[i].distanceTo(pts[i - 1]), closeTo(1.0, 1e-6));
      }
      expect(pts.last, const P2(10, 10));
    });
    test('single point is repeated', () {
      expect(resample([const P2(3, 4)], 5), everyElement(const P2(3, 4)));
    });
  });

  test('normalizeShape gives zero centroid and unit RMS radius', () {
    final n = normalizeShape([line(const P2(5, 5), const P2(25, 15), 11)]).first;
    final c = centroid(n);
    expect(c.x, closeTo(0, 1e-9));
    expect(c.y, closeTo(0, 1e-9));
    final rms = math.sqrt(n.map((p) => p.dot(p)).reduce((a, b) => a + b) / n.length);
    expect(rms, closeTo(1, 1e-9));
  });

  test('principal axis of a diagonal is 45°', () {
    expect(principalAxisAngle(line(const P2(0, 0), const P2(10, 10), 5))!, closeTo(math.pi / 4, 1e-9));
  });

  group('raster', () {
    test('distance transform of a single pixel is Euclidean', () {
      final m = Mask(16, 16)..set(5, 5);
      final dt = distanceTransform(m);
      expect(dt[5 * 16 + 5], 0);
      expect(dt[8 * 16 + 9], closeTo(5, 1e-9)); // (4,3) away
    });
    test('chamfer: identical masks 0, shifted line ≈ shift', () {
      final a = rasterizeStrokes([line(const P2(10, 10.5), const P2(50, 10.5), 2)], penWidth: 1);
      final b = rasterizeStrokes([line(const P2(10, 14.5), const P2(50, 14.5), 2)], penWidth: 1);
      expect(chamferDistance(a, a), 0);
      expect(chamferDistance(a, b), closeTo(4, 1e-9));
    });
    test('IoU of a square with its half', () {
      final a = Mask(10, 10), b = Mask(10, 10);
      for (var y = 0; y < 10; y++) {
        for (var x = 0; x < 10; x++) {
          a.set(x, y);
          if (x < 5) b.set(x, y);
        }
      }
      expect(iou(a, b), closeTo(0.5, 1e-9));
    });
    test('Zhang-Suen thins a thick bar to a thin line', () {
      final bar = rasterizeStrokes([line(const P2(10, 32), const P2(54, 32), 2)], penWidth: 7);
      final sk = zhangSuenThin(bar);
      expect(sk.count, lessThan(bar.count ~/ 4));
      expect(sk.count, greaterThan(30));
      final b = sk.bounds!;
      expect(b.height, lessThanOrEqualTo(3));
    });
    test('dots and components', () {
      final m = rasterizeStrokes([
        line(const P2(5, 40), const P2(58, 40), 2),
        [const P2(20, 20)],
        [const P2(40, 20)],
      ], penWidth: 3);
      expect(connectedComponents(m).length, 3);
      expect(countDots(m), 2);
    });
    test('traceSkeleton follows a line', () {
      final sk = zhangSuenThin(rasterizeStrokes([line(const P2(10, 10), const P2(10, 50), 2)], penWidth: 5));
      final strokes = traceSkeleton(sk);
      expect(strokes.length, 1);
      expect(pathLength(strokes.first), greaterThan(30));
    });
  });

  group('sequence distances', () {
    final a = line(const P2(0, 0), const P2(10, 0), 11);
    final b = line(const P2(0, 2), const P2(10, 2), 21);
    test('DTW of parallel lines ≈ offset; band works', () {
      expect(dtw(a, a), 0);
      expect(dtw(a, b), closeTo(2, 0.2));
      expect(dtw(a, b, band: 3), closeTo(2, 0.2));
      expect(dtw(a, a.reversed.toList()), greaterThan(3));
    });
    test('discrete Fréchet', () {
      expect(frechet(a, b), closeTo(math.sqrt(4.25), 1e-9)); // odd samples of b sit between a's
      expect(frechet(a, a.reversed.toList()), closeTo(10, 1e-9));
    });
  });

  group('hungarian', () {
    test('square matrix optimum', () {
      final r = hungarian([
        [4.0, 1, 3],
        [2.0, 0, 5],
        [3.0, 2, 2],
      ]);
      // optimum: 0→1 (1), 1→0 (2), 2→2 (2) = 5
      expect(r, [1, 0, 2]);
    });
    test('rectangular: more rows than columns', () {
      final r = hungarian([
        [1.0, 9],
        [9.0, 1],
        [5.0, 5],
      ]);
      expect(r, [0, 1, -1]);
    });
    test('rectangular: more columns than rows', () {
      expect(hungarian([
        [9.0, 1, 9],
      ]), [1]);
    });
  });
}
