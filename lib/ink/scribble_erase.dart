/// Rubbing ink out by scribbling over it: what counts as that, and which
/// strokes go (`openspec/changes/r2-card/design.md` D5, `r4-ink/design.md` D1).
library;

import 'dart:math' as math;

import 'model.dart';

/// One way of going back and forth that is no writing. Sizes are shares of
/// the letter height ([LessonFrame.unit]).
class ZigzagKind {
  const ZigzagKind({
    required this.legs,
    required this.leg,
    this.straight = 0.86,
    required this.step,
    required this.width,
    this.crossing = 0.25,
    this.spread = double.infinity,
  });

  /// How often the pen goes over, from one sharp turn to the next: at least.
  final int legs;

  /// The usual leg is at least this long.
  final double leg;

  /// How straight the legs are: from end to end ÷ along the ink.
  final double straight;

  /// How far the usual leg moves on from the one before ÷ its length, at
  /// most. Written letters step on by a quarter and more.
  final double step;

  /// The patch is this wide across the legs. Less is going over one line.
  final double width;

  /// The share of the legs that cross older ink.
  final double crossing;

  /// The patch is at most this many steps wide for its legs: a whole line of
  /// letters steps on evenly.
  final double spread;
}

class ScribbleEraseConfig {
  const ScribbleEraseConfig({
    this.kinds = const [
      // The usual one.
      ZigzagKind(legs: 6, leg: 0.20, step: 0.16, width: 0.12, spread: 1.2),
      // Few turns, one leg on the other.
      ZigzagKind(legs: 5, leg: 0.40, straight: 0.90, step: 0.12, width: 0.10, crossing: 0.6, spread: 0.85),
      // Small, over one little thing.
      ZigzagKind(legs: 6, leg: 0.13, step: 0.16, width: 0.06, crossing: 0.6, spread: 1.2),
      // Along a word: no letter has such long lines.
      ZigzagKind(legs: 4, leg: 1.5, step: 0.16, width: 0.10, crossing: 0.75),
      // Up and down across a word, taller than small letters.
      ZigzagKind(legs: 10, leg: 0.62, straight: 0.93, step: 0.32, width: 0.9, crossing: 0.6),
    ],
    this.minSpeed = 0.7,
    this.touch = 0.03,
    this.turns = 2.8,
    this.turnSize = 0.2,
    this.drift = 0.25,
    this.partLegs = 3,
    this.partStep = 0.20,
    this.pause = const Duration(milliseconds: 700),
  });

  final List<ZigzagKind> kinds;

  /// Letter heights in a second.
  final double minSpeed;

  /// Ink this near was touched.
  final double touch;

  /// Circles: how often round, how large at least, and how far one lies from
  /// the next, in their own size.
  final double turns, turnSize, drift;

  /// Several strokes that are one scratch: each has this many legs, as close
  /// as this, and the next begins within [pause].
  final int partLegs;
  final double partStep;
  final Duration pause;
}

typedef _P = ({double x, double y});

/// What a scratch rubs out.
class RubOut {
  const RubOut(this.ink, this.parts, {this.goesOn = false});

  /// The older strokes that go.
  final List<InkStroke> ink;

  /// Strokes just before that belong to the scratch itself: they were taken
  /// for ink until now.
  final List<InkStroke> parts;

  /// It goes on with the scratch before it.
  final bool goesOn;
}

/// Tells a scribble that rubs out from writing. In doubt it is writing.
class ScribbleErase {
  const ScribbleErase({this.config = const ScribbleEraseConfig()});

  final ScribbleEraseConfig config;

  /// The strokes of [ink] that [stroke] rubs out, or none when it is writing.
  List<InkStroke> rubbedOut(InkStroke stroke, List<InkStroke> ink, double unit) =>
      switch (judge(stroke, ink, unit)) {
        final r? => [...r.ink, ...r.parts],
        null => const [],
      };

  /// Whether [stroke], the newest, rubs out some of [ink], oldest first
  /// (null: it is writing). [unit]: the letter height, in the strokes' own
  /// measure.
  ///
  /// [gone]: what the scratch before it rubbed out. A zigzag that goes on over
  /// the same place belongs to it, though nothing lies there any more.
  RubOut? judge(InkStroke stroke, List<InkStroke> ink, double unit, {List<InkStroke> gone = const []}) {
    if (ink.isEmpty && gone.isEmpty || unit <= 0 || stroke.samples.length < 8 || !_quick(stroke, unit)) return null;
    final line = _lineOf(stroke, unit);
    final goesOn = gone.isNotEmpty && _follows(stroke, gone.last);
    // The strokes just before it that are scratches in small themselves.
    final parts = <InkStroke>[], lines = [line];
    for (var k = ink.length - 1, next = stroke; k >= 0 && parts.length < 3; k--) {
      final s = ink[k];
      if (!_follows(next, s) || s.samples.length < 8 || !_quick(s, unit)) break;
      final l = _lineOf(s, unit);
      if (!_isPart(l, unit)) break;
      parts.insert(0, s);
      lines.insert(0, l);
      next = s;
    }
    final found = _over([line], ink, unit);
    if (found != null) {
      return RubOut([
        for (final s in found)
          if (!parts.contains(s)) s,
      ], [
        for (final s in parts)
          if (found.contains(s)) s,
      ], goesOn: goesOn);
    }
    if (!_isPart(line, unit)) return null;
    if (goesOn) {
      final near = config.touch * unit;
      final old = [for (final s in gone) _lineOf(s, unit)];
      if (old.any((o) => _touch(line, 0, line.length - 1, o, _Bounds.of(o), near))) return const RubOut([], [], goesOn: true);
    }
    for (var k = parts.length - 1; k >= 0; k--) {
      final out = _over(lines.sublist(k), ink.sublist(0, ink.length - parts.length + k), unit);
      if (out != null) return RubOut(out, parts.sublist(k));
    }
    return null;
  }

  bool _follows(InkStroke s, InkStroke before) {
    final gap = s.downT - before.upT;
    return gap >= 0 && gap <= config.pause.inMicroseconds;
  }

  bool _quick(InkStroke s, double unit) {
    final seconds = s.durationMicros / 1e6;
    return seconds <= 0 || _length(_lineOf(s, unit)) / unit / seconds >= config.minSpeed;
  }

  List<_P> _lineOf(InkStroke s, double unit) {
    final p = [for (final s in s.samples) (x: s.x, y: s.y)];
    final b = _Bounds.of(p);
    // Small ones are looked at more closely.
    return _even(p, math.min(unit * 0.02, math.max(unit * 0.008, b.longest * 0.05)));
  }

  bool _isPart(List<_P> line, double unit) {
    final z = _Zigzag.of([line]);
    return z != null &&
        z.legs.length >= config.partLegs &&
        z.leg >= 0.2 * unit &&
        z.straight >= 0.88 &&
        z.step <= config.partStep * z.leg;
  }

  /// What the scratch made of [lines] rubs out of [ink] (null: it is none).
  List<InkStroke>? _over(List<List<_P>> lines, List<InkStroke> ink, double unit) {
    final near = config.touch * unit;
    final older = [for (final s in ink) (stroke: s, line: _even([for (final p in s.samples) (x: p.x, y: p.y)], unit * 0.05))];
    final boxes = [for (final o in older) _Bounds.of(o.line)];
    bool touches(List<_P> line, int from, int to, int k) => _touch(line, from, to, older[k].line, boxes[k], near);
    int crossing(Iterable<(List<_P>, int, int)> legs) {
      var n = 0;
      for (final (line, from, to) in legs) {
        for (var k = 0; k < older.length; k++) {
          if (!touches(line, from, to, k)) continue;
          n++;
          break;
        }
      }
      return n;
    }

    final hull = _hull([for (final l in lines) ...l]);
    bool covers(int k) => older[k].line.every((p) => _inside(hull, p));

    bool zigzag() {
      final z = _Zigzag.of(lines);
      if (z == null) return false;
      final may = [
        for (final k in config.kinds)
          if (z.legs.length >= k.legs &&
              z.leg >= k.leg * unit &&
              z.straight >= k.straight &&
              z.step <= k.step * z.leg &&
              z.width >= k.width * unit &&
              z.width <= z.legs.length * k.step * z.leg * k.spread)
            k,
      ];
      if (may.isEmpty) return false;
      final n = crossing(z.legs);
      if (n >= 3 && may.any((k) => n >= k.crossing * z.legs.length)) return true;
      // Few legs can cross a dot: it lies under them whole.
      return n >= 2 && Iterable<int>.generate(older.length).any((k) => boxes[k].longest < 0.6 * math.max(z.leg, z.width) && covers(k));
    }

    bool circles() {
      if (lines.length > 1) return false;
      final c = _circlesOf(lines.single, unit);
      return c != null && crossing([for (final (a, b) in c) (lines.single, a, b)]) >= 3;
    }

    if (!zigzag() && !circles()) return null;
    return [
      for (var k = 0; k < older.length; k++)
        if (lines.any((l) => touches(l, 0, l.length - 1, k)) || covers(k)) older[k].stroke,
    ];
  }

  /// The rounds of [line] as pairs of places in it, when it goes round and
  /// round in one place.
  List<(int, int)>? _circlesOf(List<_P> line, double unit) {
    final box = _Bounds.of(line);
    if (box.longest < config.turnSize * unit) return null;
    final coarse = _even(line, box.longest * 0.12);
    if (coarse.length < 16) return null;
    var turned = 0.0, all = 0.0;
    final rounds = <int>[0];
    double? last;
    for (var i = 1; i < coarse.length; i++) {
      final a = math.atan2(coarse[i].y - coarse[i - 1].y, coarse[i].x - coarse[i - 1].x);
      if (last != null) {
        var d = a - last;
        d -= 2 * math.pi * (d / (2 * math.pi)).round();
        turned += d;
        all += d.abs();
        if (turned.abs() >= 2 * math.pi * rounds.length) rounds.add(i);
      }
      last = a;
    }
    if (turned.abs() < config.turns * 2 * math.pi || turned.abs() < 0.85 * all || rounds.length < 3) return null;
    final centres = <_P>[], sizes = <double>[];
    for (var i = 1; i < rounds.length; i++) {
      final b = _Bounds.of(coarse.sublist(rounds[i - 1], rounds[i] + 1));
      centres.add((x: (b.l + b.r) / 2, y: (b.t + b.b) / 2));
      sizes.add(b.longest);
    }
    sizes.sort();
    final size = sizes[sizes.length ~/ 2];
    final drifts = [for (var i = 1; i < centres.length; i++) _distance(centres[i - 1], centres[i])]..sort();
    if (drifts[drifts.length ~/ 2] > config.drift * size || size < config.turnSize * unit) return null;
    // Half rounds, in the places of [line].
    final n = 2 * (rounds.length - 1);
    return [for (var i = 0; i < n; i++) ((line.length - 1) * i ~/ n, (line.length - 1) * (i + 1) ~/ n)];
  }

  static double _distance(_P a, _P b) {
    final dx = a.x - b.x, dy = a.y - b.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  static double _length(List<_P> p, [int from = 0, int? to]) {
    var l = 0.0;
    for (var i = from + 1; i <= (to ?? p.length - 1); i++) {
      l += _distance(p[i - 1], p[i]);
    }
    return l;
  }

  /// [p] with places [step] apart, so that neither a slow pen nor a quick one
  /// counts more.
  static List<_P> _even(List<_P> p, double step) {
    if (p.length < 2 || step <= 0) return p;
    final out = [p.first];
    var left = step;
    for (var i = 1; i < p.length; i++) {
      final d = _distance(p[i - 1], p[i]);
      var at = left;
      while (at <= d) {
        final t = at / d;
        out.add((x: p[i - 1].x + (p[i].x - p[i - 1].x) * t, y: p[i - 1].y + (p[i].y - p[i - 1].y) * t));
        at += step;
      }
      left = at - d;
    }
    if (out.length == 1 || _distance(out.last, p.last) > step * 0.1) out.add(p.last);
    return out;
  }

  /// Whether the places [from] to [to] of [line], which lie close together,
  /// come [near] the line through [ink], which lies in [box].
  static bool _touch(List<_P> line, int from, int to, List<_P> ink, _Bounds box, double near) {
    for (var i = from; i <= to; i++) {
      final p = line[i];
      if (p.x < box.l - near || p.x > box.r + near || p.y < box.t - near || p.y > box.b + near) continue;
      for (var k = ink.length == 1 ? 0 : 1; k < ink.length; k++) {
        if (_toSegment(p, ink[math.max(0, k - 1)], ink[k]) <= near) return true;
      }
    }
    return false;
  }

  static double _toSegment(_P p, _P a, _P b) {
    final dx = b.x - a.x, dy = b.y - a.y, d2 = dx * dx + dy * dy;
    final t = d2 == 0 ? 0.0 : (((p.x - a.x) * dx + (p.y - a.y) * dy) / d2).clamp(0.0, 1.0);
    return _distance(p, (x: a.x + dx * t, y: a.y + dy * t));
  }

  static double _side(_P a, _P b, _P p) => (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);

  /// The tightest line round [p].
  static List<_P> _hull(List<_P> p) {
    final s = [...p]..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    List<_P> half(Iterable<_P> of) {
      final out = <_P>[];
      for (final q in of) {
        while (out.length > 1 && _side(out[out.length - 2], out.last, q) <= 0) {
          out.removeLast();
        }
        out.add(q);
      }
      return out..removeLast();
    }

    return [...half(s), ...half(s.reversed)];
  }

  static bool _inside(List<_P> hull, _P p) {
    for (var i = 0; i < hull.length; i++) {
      if (_side(hull[i], hull[(i + 1) % hull.length], p) < 0) return false;
    }
    return hull.length > 2;
  }
}

class _Bounds {
  const _Bounds(this.l, this.t, this.r, this.b);

  factory _Bounds.of(Iterable<_P> points) {
    var l = double.infinity, r = -l, t = l, b = -l;
    for (final p in points) {
      l = math.min(l, p.x);
      r = math.max(r, p.x);
      t = math.min(t, p.y);
      b = math.max(b, p.y);
    }
    return _Bounds(l, t, r, b);
  }

  final double l, t, r, b;
  double get longest => math.max(r - l, b - t);
}

/// Back and forth along one direction, in one or more strokes.
class _Zigzag {
  const _Zigzag(this.legs, this.leg, this.straight, this.step, this.width);

  /// Each leg: its stroke, and where in it it begins and ends.
  final List<(List<_P>, int, int)> legs;

  /// The length of the usual leg, how straight most are, how far one lies
  /// from the next, and the width of it all across the legs.
  final double leg, straight, step, width;

  /// What [lines] have of one (null: nothing).
  static _Zigzag? of(List<List<_P>> lines) {
    // Along the legs: the direction most of the ink runs in, whichever way.
    var c = 0.0, s = 0.0;
    for (final line in lines) {
      if (line.length < 8) return null;
      for (var i = 2; i < line.length; i += 2) {
        final dx = line[i].x - line[i - 2].x, dy = line[i].y - line[i - 2].y;
        final a = 2 * math.atan2(dy, dx), d = math.sqrt(dx * dx + dy * dy);
        c += d * math.cos(a);
        s += d * math.sin(a);
      }
    }
    final angle = math.atan2(s, c) / 2, ux = math.cos(angle), uy = math.sin(angle);
    double along(_P p) => p.x * ux + p.y * uy;
    double across(_P p) => p.y * ux - p.x * uy;

    final legs = <(List<_P>, int, int)>[];
    final steps = <double>[];
    var inner = 0, tiny = 0;
    final lengths = <double>[];
    double chord((List<_P>, int, int) l) => ScribbleErase._distance(l.$1[l.$2], l.$1[l.$3]);
    final own = <List<(List<_P>, int, int)>>[];
    for (final line in lines) {
      final a = [for (final p in line) along(p)];
      // Turning points: the way back is a good part of the patch.
      final back = 0.28 * (a.reduce(math.max) - a.reduce(math.min));
      final turns = <int>[0];
      var far = 0, way = 0;
      for (var i = 1; i < line.length; i++) {
        final d = a[i] - a[far];
        if (way == 0) {
          if (d.abs() >= back) {
            way = d.sign.toInt();
            far = i;
          }
        } else if (d * way >= 0) {
          far = i;
        } else if (-d * way >= back) {
          turns.add(far);
          way = -way;
          far = i;
        }
      }
      if (far > turns.last) turns.add(far);
      final l = [for (var i = 1; i < turns.length; i++) (line, turns[i - 1], turns[i])];
      if (l.length < 2) return null;
      own.add(l);
      legs.addAll(l);
      // From the middle of each leg to the one after the next: in "mmm" every
      // second leg goes back over the one before.
      final middles = [for (final k in l) (across(line[k.$2]) + across(line[k.$3])) / 2];
      for (var i = 2; i < middles.length; i++) {
        steps.add((middles[i] - middles[i - 2]).abs() / 2);
      }
    }
    lengths
      ..addAll(legs.map(chord))
      ..sort();
    final leg = lengths[lengths.length ~/ 2];
    // Every leg but the first and the last of a stroke is a real one.
    for (final l in own) {
      for (var i = 1; i < l.length - 1; i++) {
        inner++;
        if (chord(l[i]) < leg * 0.4) tiny++;
      }
    }
    if (steps.isEmpty || tiny > (inner + 2) ~/ 5) return null;
    steps.sort();
    final straight = [
      for (final l in legs)
        if (l.$3 > l.$2) chord(l) / math.max(1e-6, ScribbleErase._length(l.$1, l.$2, l.$3)),
    ]..sort();
    final sides = [for (final l in lines) for (final p in l) across(p)];
    return _Zigzag(
      legs,
      leg,
      straight[straight.length ~/ 3],
      steps[steps.length ~/ 2],
      sides.reduce(math.max) - sides.reduce(math.min),
    );
  }
}
