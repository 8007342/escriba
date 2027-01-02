/// The versions of the axolotl that were drawn to choose from
/// (`openspec/changes/r4-axolotl/design.md` D1). Cell space, y down.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset;

typedef Lines = List<List<Offset>>;

const _c = Offset(0.5, 0.55);

List<Offset> ring(double rx, double ry, {double from = -75}) => [
  for (var i = 0; i <= 48; i++)
    _c + Offset(rx * math.cos((from - i * 7.6) * math.pi / 180), ry * math.sin((from - i * 7.6) * math.pi / 180)),
];

List<Offset> curve(Offset a, Offset b, Offset c, [int n = 12]) => [
  for (var i = 0; i <= n; i++)
    a * ((1 - i / n) * (1 - i / n)) + b * (2 * i / n * (1 - i / n)) + c * (i / n * i / n),
];

List<Offset> dot(double x, double y) => [Offset(x, y), Offset(x + 0.004, y + 0.012)];
List<Offset> smile([double w = 0.075, double y = 0.60, double deep = 0.07]) =>
    curve(Offset(0.5 - w, y), Offset(0.5, y + deep), Offset(0.5 + w, y));

Offset at(double deg, double rx, double ry) =>
    _c + Offset(rx * math.cos(deg * math.pi / 180), ry * math.sin(deg * math.pi / 180));
List<Offset> mirror(List<Offset> l) => [for (final p in l) Offset(1 - p.dx, p.dy)];

/// Three places on the left of the head and the ends of the gills there.
const _degs = [228.0, 196.0, 164.0];

List<Offset> _tip(int i) => [const Offset(0.13, 0.13), const Offset(0.02, 0.38), const Offset(0.07, 0.66)].sublist(i, i + 1);

Lines _both(Lines left) => [...left, for (final l in left) mirror(l)];

Lines face(double rx, double ry) => [ring(rx, ry), dot(0.5 - rx * 0.55, 0.51), dot(0.5 + rx * 0.55, 0.51), smile()];

Lines whiskers() {
  const rx = 0.25, ry = 0.22;
  return [
    ...face(rx, ry),
    ..._both([
      for (var i = 0; i < 3; i++)
        curve(at(_degs[i], rx, ry), at(_degs[i], rx * 1.5, ry * 1.5) + const Offset(0, -0.05), _tip(i).first),
    ]),
  ];
}

Lines petals([double fat = 0.055]) {
  const rx = 0.25, ry = 0.22;
  return [
    ...face(rx, ry),
    ..._both([
      for (var i = 0; i < 3; i++)
        () {
          final a = at(_degs[i] + 4, rx, ry), z = at(_degs[i] - 8, rx, ry), t = _tip(i).first;
          final d = (t - a) / (t - a).distance, n = Offset(-d.dy, d.dx), m = (a + t) / 2;
          return [...curve(a, m + d * 0.05 + n * fat * 1.7, t), ...curve(t, m + d * 0.05 - n * fat * 1.7, z).skip(1)];
        }(),
    ]),
  ];
}

Lines fronds() {
  const rx = 0.25, ry = 0.22;
  final l = <Offset>[at(240, rx, ry)];
  for (var i = 0; i < 3; i++) {
    final t = _tip(i).first;
    final d = (t - l.last) / (t - l.last).distance, n = Offset(-d.dy, d.dx);
    l.addAll(curve(l.last, (l.last + t) / 2 + n * 0.05, t).skip(1));
    final z = at(_degs[i] - 16, rx, ry);
    l.addAll(curve(t, (t + z) / 2 + n * -0.03, z).skip(1));
  }
  return [...face(rx, ry), l, mirror(l)];
}

Lines feathers() {
  const rx = 0.25, ry = 0.22;
  return [
    ...face(rx, ry),
    ..._both([
      for (var i = 0; i < 3; i++)
        () {
          final a = at(_degs[i], rx, ry), t = _tip(i).first, d = (t - a) / (t - a).distance, n = Offset(-d.dy, d.dx);
          final len = (t - a).distance;
          return [
            for (var k = 0; k <= 48; k++)
              a + d * (len * k / 48) + n * (0.032 * math.sin(k / 48 * math.pi * 7) * math.min(1, k / 8)),
          ];
        }(),
    ]),
  ];
}

Lines curls() {
  const rx = 0.25, ry = 0.22;
  return [
    ...face(rx, ry),
    ..._both([
      for (var i = 0; i < 3; i++)
        () {
          final a = at(_degs[i], rx, ry), t = _tip(i).first + const Offset(0.015, 0.03), m = (a + t) / 2;
          final d = (t - a) / (t - a).distance, n = Offset(-d.dy, d.dx) * -1.0;
          final c = t - n * 0.045;
          return [
            ...curve(a, m - n * 0.02, t),
            for (var k = 1; k <= 12; k++)
              c + Offset.fromDirection(n.direction - k * 20 * math.pi / 180 * -1 * (-1), 0.045 * (1 - k / 20)),
          ];
        }(),
    ]),
  ];
}

Lines loops([List<Offset>? tips]) {
  const rx = 0.25, ry = 0.22;
  final l = <Offset>[];
  for (var i = 0; i < 3; i++) {
    final a = at(_degs[i] + 10, rx, ry), z = at(_degs[i] - 12, rx, ry), t = tips?[i] ?? _tip(i).first;
    final d = (t - a) / (t - a).distance, n = Offset(-d.dy, d.dx), m = (a + t) / 2;
    l
      ..addAll(curve(a, m + d * 0.16 + n * 0.10, t))
      ..addAll(curve(t, m + d * 0.02 - n * 0.14, z).skip(1));
  }
  return [...face(rx, ry), l, mirror(l)];
}

/// Three rounded feathers a side in one line, fanned out like those of the
/// cover; [apart]: a stroke each.
Lines fan({bool apart = false, double fat = 0.062, double rx = 0.25, double ry = 0.215}) {
  const from = [222.0, 196.0, 170.0], to = [204.0, 178.0, 150.0];
  const tips = [Offset(0.10, 0.15), Offset(0.0, 0.40), Offset(0.06, 0.675)];
  final left = <List<Offset>>[[]];
  for (var i = 0; i < 3; i++) {
    final a = at(from[i], rx, ry), z = at(to[i], rx, ry), t = tips[i], m = (a + z) / 2;
    final d = (t - m) / (t - m).distance, n = Offset(-d.dy, d.dx) * -1.0;
    final c = t - d * fat; // The round end.
    if (apart && i > 0) left.add([]);
    left.last
      ..addAll(curve(a, (a + c) / 2 + n * fat * 0.9, c + n * fat))
      ..addAll([for (var k = 1; k < 10; k++) c + Offset.fromDirection(n.direction + k * math.pi / 10, fat)])
      ..addAll(curve(c - n * fat, (z + c) / 2 - n * fat * 0.9, z));
  }
  return [...face(rx, ry), ...left, for (final l in left) mirror(l)];
}

final versions = <String, Lines>{
  'A whiskers, 10': whiskers(),
  'B petals, 10': petals(),
  'C fronds, 6': fronds(),
  'D feathers, 10': feathers(),
  'E curls, 10': curls(),
  'F loops, 6': loops(),
  'G fan, 6': fan(),
  'H fan apart, 10': fan(apart: true),
  'I loops lower, 6 (chosen)': loops(const [Offset(0.085, 0.20), Offset(0.0, 0.43), Offset(0.065, 0.68)]),
};
