/// The axolotl of the first launch, in the format of our letters' strokes
/// (`openspec/changes/r4-axolotl/design.md` D1).
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import '../app/view_models.dart' show StrokeDemoView;
import '../grading/geometry/point.dart';
import '../grading/ref_strokes.dart';

/// The parts of the figure, in the order they are drawn.
enum AxolotlPart { head, leftEye, rightEye, smile, leftGills, rightGills }

/// One stroke for each [AxolotlPart], in the space of the whole box.
final RefGlyph axolotl = RefGlyph(
  glyph: 'axolotl',
  source: 'drawn for Escriba',
  space: 'cell',
  strokes: [
    for (final s in _figure) RefStroke([for (final p in s) P2(p.dx, p.dy)]),
  ],
);

/// The same as points, by part.
List<Offset> axolotlStroke(AxolotlPart part) => _figure[part.index];

final List<List<Offset>> axolotlStrokes = List.unmodifiable(_figure);

/// Where the figure lies in the box.
final Rect axolotlBounds = boundsOf(_figure);

Rect boundsOf(Iterable<List<Offset>> strokes) {
  var l = double.infinity, t = l, r = -l, b = -l;
  for (final s in strokes) {
    for (final p in s) {
      l = math.min(l, p.dx);
      r = math.max(r, p.dx);
      t = math.min(t, p.dy);
      b = math.max(b, p.dy);
    }
  }
  return l > r ? Rect.zero : Rect.fromLTRB(l, t, r, b);
}

/// The pen's share of the box for this figure: its em is half the box.
const double axolotlEm = 0.5;

/// The red strokes of [parts] (null: all), and the box to play them in
/// within [box]. The demo's pen and numbers are made for a letter that fills
/// its box; half the box makes them fit this figure.
({StrokeDemoView demo, Rect box}) axolotlDemo(Rect box, [Set<AxolotlPart>? parts]) => (
  demo: StrokeDemoView(
    glyph: [
      'axolotl',
      if (parts != null)
        for (final p in AxolotlPart.values)
          if (parts.contains(p)) p.name,
    ].join(' '),
    cellSpace: true,
    strokes: [
      for (final p in AxolotlPart.values)
        if (parts == null || parts.contains(p))
          [for (final o in axolotlStroke(p)) (o - const Offset(0.5, 0.5)) / _demoBox + const Offset(0.5, 0.5)],
    ],
  ),
  box: Rect.fromCenter(center: box.center, width: box.width * _demoBox, height: box.height * _demoBox),
);

const double _demoBox = 0.5;

final List<List<Offset>> _figure = () {
  // Drawn from edge to edge; the hand needs a little room in the box.
  Offset within(Offset p) => const Offset(0.5, 0.5) + (p - const Offset(0.5, 0.485)) * 0.88;
  const middle = Offset(0.5, 0.55), rx = 0.25, ry = 0.22;
  Offset rim(double deg) =>
      middle + Offset(rx * math.cos(deg * math.pi / 180), ry * math.sin(deg * math.pi / 180));
  List<Offset> curve(Offset a, Offset b, Offset c, [int n = 12]) => [
    for (var i = 0; i <= n; i++)
      a * ((1 - i / n) * (1 - i / n)) + b * (2 * i / n * (1 - i / n)) + c * (i / n * i / n),
  ];
  // Three feathers fanned out like those of the cover, from the top down.
  const tips = [Offset(0.085, 0.20), Offset(0.0, 0.43), Offset(0.065, 0.68)];
  final gills = <Offset>[];
  for (final (i, tip) in tips.indexed) {
    final a = rim(238 - 32.0 * i), z = rim(216 - 32.0 * i), m = (a + tip) / 2;
    final d = (tip - a) / (tip - a).distance, n = Offset(-d.dy, d.dx);
    gills
      ..addAll(curve(a, m + d * 0.16 + n * 0.10, tip))
      ..addAll(curve(tip, m + d * 0.02 - n * 0.14, z).skip(1));
  }
  const eye = rx * 0.55;
  final drawn = [
    // From the top, anticlockwise, a little past the start.
    [for (var i = 0; i <= 48; i++) rim(-75 - i * 7.6)],
    const [Offset(0.5 - eye, 0.505), Offset(0.5 - eye, 0.52)],
    const [Offset(0.5 + eye, 0.505), Offset(0.5 + eye, 0.52)],
    curve(const Offset(0.425, 0.60), const Offset(0.5, 0.67), const Offset(0.575, 0.60)),
    gills,
    [for (final p in gills) Offset(1 - p.dx, p.dy)],
  ];
  return [for (final s in drawn) [for (final p in s) within(p)]];
}();
