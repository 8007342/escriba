/// Rubbing ink out by scribbling over it: what counts as that, and which
/// strokes go (`openspec/changes/r2-card/design.md` D5).
library;

import 'dart:math' as math;

import 'model.dart';

/// Sizes are shares of the letter height ([LessonFrame.unit]).
class ScribbleEraseConfig {
  const ScribbleEraseConfig({
    this.minLegs = 6,
    this.minLeg = 0.20,
    this.minStraight = 0.86,
    this.maxStep = 0.16,
    this.minWidth = 0.12,
    this.minSpeed = 2.5,
    this.minCrossing = 0.25,
    this.touch = 0.03,
  });

  /// How often the pen goes over: from one sharp turn to the next.
  final int minLegs;

  /// The usual leg is at least this long.
  final double minLeg;

  /// How straight the legs are: from end to end ÷ along the ink.
  final double minStraight;

  /// How far the usual leg moves on from the one before ÷ its length. Written
  /// letters step on by a quarter and more.
  final double maxStep;

  /// The patch is this wide across the legs. Less is going over one line.
  final double minWidth;

  /// Letter heights in a second.
  final double minSpeed;

  /// The share of the legs that cross older ink.
  final double minCrossing;

  /// Ink this near was touched.
  final double touch;
}

typedef _P = ({double x, double y});

/// Tells a zigzag that rubs out from writing. In doubt it is writing.
class ScribbleErase {
  const ScribbleErase({this.config = const ScribbleEraseConfig()});

  final ScribbleEraseConfig config;

  /// The strokes of [ink] that [stroke] rubs out, or none when it is writing.
  /// [unit]: the letter height, in the strokes' own measure.
  List<InkStroke> rubbedOut(InkStroke stroke, List<InkStroke> ink, double unit) {
    if (ink.isEmpty || unit <= 0 || stroke.samples.length < 2 * config.minLegs) return const [];
    final line = _even([for (final s in stroke.samples) (x: s.x, y: s.y)], unit * 0.02);
    final legs = _legsOf(line, unit);
    if (legs == null) return const [];
    final seconds = stroke.durationMicros / 1e6;
    if (seconds > 0 && _length(line) / unit / seconds < config.minSpeed) return const [];

    final near = config.touch * unit;
    final older = [for (final s in ink) (s, _even([for (final p in s.samples) (x: p.x, y: p.y)], unit * 0.05))];
    var crossing = 0;
    for (final (from, to) in legs) {
      if (older.any((o) => _touch(line, from, to, o.$2, near))) crossing++;
    }
    if (crossing < 3 || crossing < config.minCrossing * legs.length) return const [];
    return [
      for (final (s, points) in older)
        if (_touch(line, 0, line.length - 1, points, near)) s,
    ];
  }

  /// The legs of the zigzag [line] as pairs of places in it, or null when it
  /// is none.
  List<(int, int)>? _legsOf(List<_P> line, double unit) {
    if (line.length < 8) return null;
    // Along the legs: the direction most of the ink runs in, whichever way.
    var c = 0.0, s = 0.0;
    for (var i = 2; i < line.length; i += 2) {
      final dx = line[i].x - line[i - 2].x, dy = line[i].y - line[i - 2].y;
      final a = 2 * math.atan2(dy, dx), d = math.sqrt(dx * dx + dy * dy);
      c += d * math.cos(a);
      s += d * math.sin(a);
    }
    final angle = math.atan2(s, c) / 2;
    final ux = math.cos(angle), uy = math.sin(angle);
    double along(_P p) => p.x * ux + p.y * uy;
    double across(_P p) => p.y * ux - p.x * uy;

    // Turning points: the way back is at least half a leg.
    final back = config.minLeg * unit * 0.5;
    final turns = <int>[0];
    var far = 0;
    var way = 0;
    for (var i = 1; i < line.length; i++) {
      final d = along(line[i]) - along(line[far]);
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
    final legs = [for (var i = 1; i < turns.length; i++) (turns[i - 1], turns[i])];
    if (legs.length < config.minLegs) return null;

    double chord((int, int) l) => _distance(line[l.$1], line[l.$2]);
    final lengths = [for (final l in legs) chord(l)]..sort();
    final leg = lengths[lengths.length ~/ 2];
    if (leg < config.minLeg * unit) return null;
    // Every leg but the first and the last is a real one.
    if (legs.sublist(1, legs.length - 1).where((l) => chord(l) < leg * 0.4).length > legs.length ~/ 5) return null;

    final straight = [
      for (final l in legs)
        if (l.$2 > l.$1) chord(l) / math.max(1e-6, _length(line.sublist(l.$1, l.$2 + 1))),
    ]..sort();
    if (straight[straight.length ~/ 3] < config.minStraight) return null;

    // From the middle of each leg to the one after the next: in "mmm" every
    // second leg goes back over the one before.
    final middles = [for (final l in legs) (across(line[l.$1]) + across(line[l.$2])) / 2];
    final steps = [for (var i = 2; i < middles.length; i++) (middles[i] - middles[i - 2]).abs() / 2]..sort();
    if (steps[steps.length ~/ 2] > config.maxStep * leg) return null;

    final sides = [for (final p in line) across(p)];
    final width = sides.reduce(math.max) - sides.reduce(math.min);
    // Stepping on evenly, a whole line of letters is no patch.
    if (width < config.minWidth * unit || width > legs.length * config.maxStep * leg * 1.2) return null;
    return legs;
  }

  static double _distance(_P a, _P b) {
    final dx = a.x - b.x, dy = a.y - b.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  static double _length(List<_P> p) {
    var l = 0.0;
    for (var i = 1; i < p.length; i++) {
      l += _distance(p[i - 1], p[i]);
    }
    return l;
  }

  /// [p] with places [step] apart, so that neither a slow pen nor a quick one
  /// counts more.
  static List<_P> _even(List<_P> p, double step) {
    if (p.length < 2) return p;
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
  /// come [near] the line through [ink].
  static bool _touch(List<_P> line, int from, int to, List<_P> ink, double near) {
    if (ink.isEmpty) return false;
    var l = double.infinity, r = -l, t = l, b = -l;
    for (final p in ink) {
      l = math.min(l, p.x);
      r = math.max(r, p.x);
      t = math.min(t, p.y);
      b = math.max(b, p.y);
    }
    for (var i = from; i <= to; i++) {
      final p = line[i];
      if (p.x < l - near || p.x > r + near || p.y < t - near || p.y > b + near) continue;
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
}
