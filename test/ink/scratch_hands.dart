// Simulated hands that rub ink out, and writing that looks like it.
import 'dart:math' as math;

import 'package:escriba/ink/model.dart';

typedef Line = List<(double, double)>;

double _between(math.Random r, double a, double b) => a + (b - a) * r.nextDouble();

/// [p] as a pen gives it: round corners ([soft]: how round, in letter
/// heights), a little tremor, a sample every [ms].
InkStroke penned(Line p, double unit, math.Random r, {required double speed, int ms = 8, double soft = 0, double tremor = 0.006, int start = 0, double tilt = 0.5}) {
  // Along the line in small even steps, each place the mean of its near ones.
  final fine = <(double, double)>[];
  const step = 0.01;
  for (var i = 1; i < p.length; i++) {
    final (ax, ay) = p[i - 1];
    final (bx, by) = p[i];
    final d = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
    final n = math.max(1, (d / step).round());
    for (var k = 0; k < n; k++) {
      fine.add((ax + (bx - ax) * k / n, ay + (by - ay) * k / n));
    }
  }
  fine.add(p.last);
  final w = (soft / step).round();
  final out = <InkSample>[];
  final every = math.max(1, (speed * ms / 1000 / step).round());
  for (var i = 0, t = start; i < fine.length; i += every, t += ms * 1000) {
    var x = 0.0, y = 0.0, n = 0;
    final reach = math.min(w, math.min(i, fine.length - 1 - i));
    for (var k = i - reach; k <= i + reach; k++) {
      x += fine[k].$1;
      y += fine[k].$2;
      n++;
    }
    out.add(InkSample(
      x: (x / n + _between(r, -tremor, tremor)) * unit,
      y: (y / n + _between(r, -tremor, tremor)) * unit,
      tMicros: t,
      tilt: tilt,
    ));
  }
  return InkStroke(InkPointerKind.pen, samples: out);
}

/// Back and forth [legs] times about ([x], [y]), in letter heights. Legs of
/// uneven [length], bent as a hand turning about the wrist bends them
/// ([bend]), moving on over [width] across.
Line scratch(math.Random r, {required int legs, required double length, required double width, required double angle, double uneven = 0.15, double bend = 0.08, double x = 0, double y = 0}) {
  final c = math.cos(angle), s = math.sin(angle);
  double u() => _between(r, -uneven, uneven);
  final corners = [
    for (var i = 0; i <= legs; i++) ((i.isEven ? -length : length) / 2 * (1 + u()), width * (i / legs - 0.5) + width / legs * u() * 2),
  ];
  final out = <(double, double)>[];
  for (var i = 0; i < legs; i++) {
    final (ax, ay) = corners[i];
    final (bx, by) = corners[i + 1];
    for (var k = 0; k < 8; k++) {
      final t = k / 8;
      out.add((ax + (bx - ax) * t, ay + (by - ay) * t + bend * length * 4 * t * (1 - t)));
    }
  }
  out.add(corners.last);
  return [for (final (px, py) in out) (x + px * c - py * s, y + px * s + py * c)];
}

/// Round and round, [turns] times, wandering on by [drift] in all.
Line circles(math.Random r, {required double turns, required double wide, required double high, required double drift, double x = 0, double y = 0}) {
  final a0 = _between(r, 0, 6.28), way = r.nextBool() ? 1 : -1, to = _between(r, 0, 6.28);
  final n = (turns * 24).round();
  var size = 1.0;
  return [
    for (var i = 0; i <= n; i++)
      () {
        size += _between(r, -0.02, 0.02) + (1 - size) * 0.05;
        final a = a0 + way * i / 24 * 2 * math.pi, d = drift * (i / n - 0.5);
        return (x + wide / 2 * size * math.cos(a) + d * math.cos(to), y + high / 2 * size * math.sin(a) + d * math.sin(to));
      }(),
  ];
}

/// Ink to rub out, about the middle: a name, its strokes, and its size.
final Map<String, List<Line>> targets = {
  'o': [[for (var a = 0; a <= 24; a++) (math.cos(a / 24 * 6.29) * .22, math.sin(a / 24 * 6.29) * .26)]],
  'stem': const [[(0, -.35), (0, .35)]],
  'plus': const [[(-.25, 0), (.25, 0)], [(0, -.25), (0, .25)]],
  'z': const [[(-.2, -.25), (.2, -.25), (-.2, .25), (.2, .25)]],
  'bowl': [[for (var a = 0; a <= 16; a++) (-math.cos(a / 16 * math.pi) * .4, math.sin(a / 16 * math.pi) * .25 - .17)]],
};

/// One way of rubbing out: the strokes of the scratch and the ink under it.
typedef Scene = ({List<InkStroke> scratch, List<InkStroke> ink});

InkStroke _old(Line l, double u) => InkStroke(InkPointerKind.pen, samples: [
  for (final (i, (x, y)) in [
    for (var i = 1; i < l.length; i++)
      for (var k = 0; k < 8; k++) (l[i - 1].$1 + (l[i].$1 - l[i - 1].$1) * k / 8, l[i - 1].$2 + (l[i].$2 - l[i - 1].$2) * k / 8),
    l.last,
  ].indexed)
    InkSample(x: x * u, y: y * u, tMicros: i * 8000),
]);

/// A word: five or six letters side by side.
List<InkStroke> _word(math.Random r, double u) {
  final names = targets.keys.toList();
  return [
    for (var i = 0; i < 6; i++)
      for (final l in targets[names[r.nextInt(names.length)]]!) _old([for (final (x, y) in l) (x + (i - 2.5) * .55, y)], u),
  ];
}

/// The ways of rubbing out that are measured, by name.
final Map<String, Scene Function(math.Random r, double u)> hands = () {
  List<InkStroke> letter(math.Random r, double u) => [for (final l in targets.values.elementAt(r.nextInt(targets.length))) _old(l, u)];
  Scene one(math.Random r, double u, Line l, double speed, {List<InkStroke>? ink, int? ms, double? soft}) =>
      (scratch: [penned(l, u, r, speed: speed, ms: ms ?? (r.nextBool() ? 8 : 4), soft: soft ?? _between(r, 0, .03))], ink: ink ?? letter(r, u));
  double way(math.Random r) => _between(r, 0, math.pi);
  return <String, Scene Function(math.Random, double)>{
    'usual': (r, u) => one(r, u, scratch(r, legs: 7 + r.nextInt(6), length: _between(r, .4, .9), width: _between(r, .2, .5), angle: way(r)), _between(r, 4, 10)),
    'slow': (r, u) => one(r, u, scratch(r, legs: 7 + r.nextInt(5), length: _between(r, .35, .7), width: _between(r, .2, .4), angle: way(r)), _between(r, 1, 2.5)),
    'small': (r, u) => one(r, u, scratch(r, legs: 6 + r.nextInt(5), length: _between(r, .2, .32), width: _between(r, .1, .22), angle: way(r), x: 0, y: r.nextBool() ? .22 : -.22), _between(r, 1.5, 4),
        ink: [_old(targets['z']!.single, u), _old(targets['stem']!.single, u)]),
    'few turns': (r, u) => one(r, u, scratch(r, legs: 5, length: _between(r, .5, .9), width: _between(r, .15, .35), angle: way(r)), _between(r, 3, 8)),
    'round': (r, u) => one(r, u, circles(r, turns: _between(r, 3.2, 6), wide: _between(r, .35, .7), high: _between(r, .3, .6), drift: _between(r, 0, .3)), _between(r, 3, 9), soft: 0),
    'over a dot': (r, u) => one(r, u, scratch(r, legs: 6 + r.nextInt(5), length: _between(r, .16, .35), width: _between(r, .08, .2), angle: way(r)), _between(r, 1.2, 3.5), ink: [
          InkStroke(InkPointerKind.pen, samples: [for (var i = 0; i < 1 + r.nextInt(5); i++) InkSample(x: (i * .008) * u, y: (i * .006) * u, tMicros: i * 8000)]),
        ]),
    'along a word': (r, u) => one(r, u, scratch(r, legs: 5 + r.nextInt(5), length: _between(r, 2.4, 3.4), width: _between(r, .2, .5), angle: _between(r, -.12, .12), bend: .03), _between(r, 6, 14), ink: _word(r, u)),
    'across a word': (r, u) {
      final legs = 12 + r.nextInt(10);
      return one(r, u, scratch(r, legs: legs, length: _between(r, .7, 1.1), width: _between(r, 2.4, 3.2), angle: math.pi / 2 + _between(r, -.3, .3), bend: .03), _between(r, 5, 12), ink: _word(r, u));
    },
    'pen lifted': (r, u) {
      final ink = letter(r, u), a = way(r), length = _between(r, .4, .8), parts = <InkStroke>[];
      var t = 0;
      for (var i = 0; i < 2 + r.nextInt(2); i++) {
        final l = scratch(r, legs: 3 + r.nextInt(3), length: length, width: _between(r, .12, .25), angle: a + _between(r, -.2, .2), x: _between(r, -.08, .08), y: _between(r, -.08, .08));
        parts.add(penned(l, u, r, speed: _between(r, 3, 9), soft: .02, start: t));
        t = parts.last.upT + 120000 + r.nextInt(250000);
      }
      return (scratch: parts, ink: ink);
    },
    'flat pen': (r, u) {
      final l = scratch(r, legs: 7 + r.nextInt(6), length: _between(r, .4, .9), width: _between(r, .2, .5), angle: way(r));
      return (scratch: [penned(l, u, r, speed: _between(r, 3, 9), tilt: 1.2, tremor: .012)], ink: letter(r, u));
    },
    'coarse samples': (r, u) => one(r, u, scratch(r, legs: 7 + r.nextInt(6), length: _between(r, .4, .9), width: _between(r, .2, .5), angle: way(r)), _between(r, 4, 9), ms: 17),
  };
}();

/// Letters in one line that look like rubbing out, corners in letter heights
/// (x to the right, y up).
const lookAlikes = <String, Line>{
  'w': [(0, .5), (.15, 0), (.3, .5), (.45, 0), (.6, .5)],
  'm': [(0, 0), (0, .5), (0, 0), (0, .38), (.12, .5), (.22, .4), (.22, 0), (.22, .38), (.34, .5), (.44, .4), (.44, 0)],
  'M': [(0, 0), (.1, .72), (.35, 0), (.6, .72), (.7, 0)],
  'W': [(0, .72), (.2, 0), (.4, .72), (.6, 0), (.8, .72)],
  'z': [(0, .5), (.4, .5), (0, 0), (.4, 0)],
  'narrow w': [(0, .5), (.08, 0), (.16, .5), (.24, 0), (.32, .5)],
  'ш': [(0, .5), (0, 0), (.25, 0), (.25, .5), (.25, 0), (.5, 0), (.5, .5), (.5, 0)],
  'щ': [(0, .5), (0, 0), (.2, 0), (.2, .5), (.2, 0), (.4, 0), (.4, .5), (.4, 0), (.5, 0), (.5, -.15)],
  'ж': [(0, .5), (.2, .25), (0, 0), (.2, .25), (.28, .5), (.28, 0), (.3, .25), (.55, .5), (.32, .25), (.55, 0)],
  '~': [(0, .2), (.12, .32), (.25, .28), (.38, .18), (.5, .2), (.6, .32)],
  'س': [(.8, .2), (.75, 0), (.65, .18), (.6, 0), (.5, .18), (.45, 0), (.3, -.25), (.1, -.25), (0, 0)],
  'ش with its dots in one line': [(.8, .2), (.75, 0), (.65, .18), (.6, 0), (.5, .18), (.45, 0), (.5, .42), (.62, .42), (.55, .52), (.5, .42)],
  'a dash for two dots': [(0, .1), (.22, .1)],
  'a dash, back again': [(0, .1), (.22, .1), (.02, .09), (.2, .1)],
  'three dots as a caret': [(0, .1), (.09, .2), (.18, .1)],
  'ん': [(.35, .85), (.02, 0), (.12, .28), (.24, .34), (.3, .2), (.34, .03), (.48, .02), (.65, .3)],
  'ξ': [(.3, .8), (.05, .68), (.3, .6), (.08, .48), (.28, .38), (.02, .2), (.3, .02), (.25, -.2), (.1, -.18)],
  '3': [(0, .7), (.3, .65), (.1, .4), (.32, .2), (0, 0)],
  'lll': [(0, 0), (.16, .5), (.1, .72), (.04, .5), (.16, 0), (.38, .5), (.32, .72), (.26, .5), (.38, 0), (.6, .5), (.54, .72), (.48, .5), (.6, 0)],
  'eee': [(0, .15), (.2, .35), (.1, .48), (.02, .25), (.14, 0), (.28, .15), (.44, .35), (.34, .48), (.26, .25), (.38, 0), (.52, .15), (.68, .35), (.58, .48), (.5, .25), (.62, 0)],
  '@': [(.4, .4), (.25, .45), (.2, .2), (.35, .15), (.42, .42), (.45, .12), (.62, .2), (.6, .55), (.3, .7), (.02, .5), (.05, .05), (.35, -.1), (.6, 0)],
  '8 drawn twice': [(.3, .6), (.1, .62), (.12, .4), (.3, .25), (.15, 0), (0, .18), (.25, .45), (.3, .62), (.1, .64), (.12, .4), (.31, .24), (.15, .02), (0, .2), (.24, .44)],
  'o drawn twice': [(.2, .5), (0, .4), (0, .1), (.2, 0), (.4, .1), (.4, .4), (.2, .5), (.02, .4), (.01, .1), (.2, .02), (.39, .1), (.4, .4), (.25, .49)],
  '彡': [(.5, .8), (0, .6), (.55, .5), (0, .3), (.6, .2), (0, 0)],
};

/// [l] in a hand of its own, upright in the page's coordinates.
InkStroke handwritten(Line l, double u, math.Random r, {double speed = 3, double at = 0}) {
  final slant = _between(r, -.18, .42), wide = _between(r, .85, 1.25), tall = _between(r, .85, 1.15);
  double j() => _between(r, -.025, .025);
  return penned([for (final (x, y) in l) (at + x * wide + y * slant + j(), -y * tall + j())], u, r, speed: speed, soft: _between(r, 0, .04));
}
