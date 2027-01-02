/// Whether a drawing is an axolotl, looked at as a person would: wherever and
/// however large it is, in any order (`r4-axolotl/design.md` D2). Pure.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'figure.dart' show AxolotlPart, boundsOf;

enum DrawingState {
  /// Parts are missing ([AxolotlLook.missing]).
  unfinished,

  /// Much ink and no figure.
  mess,

  /// It is one; more may come.
  enough,

  /// Everything is there.
  done,
}

/// What a stroke is in the drawing.
enum StrokeRole { head, eye, face, leftGills, rightGills, other }

class AxolotlLook {
  const AxolotlLook(this.state, {this.missing = const {}, this.head, this.roles = const []});

  final DrawingState state;
  final Set<AxolotlPart> missing;

  /// Around the head, where there is one.
  final Rect? head;

  /// One for each stroke.
  final List<StrokeRole> roles;

  bool get passes => state == DrawingState.enough || state == DrawingState.done;
}

/// Looks at [strokes], in any measure. [relaxed]: a head and any two marks
/// will do.
AxolotlLook lookAt(List<List<Offset>> strokes, {bool relaxed = false}) {
  final all = boundsOf(strokes.where((s) => s.isNotEmpty));
  final size = math.max(all.width, all.height);
  const everything = {...AxolotlPart.values};
  if (size <= 0) return const AxolotlLook(DrawingState.unfinished, missing: everything);
  final lines = [for (final s in strokes) _even(s, size / 150)];
  final ink = strokes.fold<double>(0, (l, s) => l + _length(s));

  final head = _headOf(lines);
  if (head == null) {
    final mess = ink > 3.4 * (all.width + all.height);
    return AxolotlLook(mess ? DrawingState.mess : DrawingState.unfinished, missing: everything);
  }
  final h = head.box, radius = (h.width + h.height) / 4;
  if (ink > 75 * radius) return AxolotlLook(DrawingState.mess, missing: everything, head: h);

  Offset within(Offset p) => Offset((p.dx - h.center.dx) / (h.width / 2), (p.dy - h.center.dy) / (h.height / 2));
  final roles = List.filled(strokes.length, StrokeRole.other);
  final marks = <({double x, double y, double width})>[];
  final out = [0.0, 0.0], tips = [0, 0];
  for (final (i, line) in lines.indexed) {
    if (line.isEmpty) continue;
    final at = [for (final p in line) within(p)];
    if (head.strokes.contains(i)) {
      roles[i] = StrokeRole.head;
    } else if (at.where((p) => p.distance < 0.95).length >= at.length * 0.75) {
      final b = boundsOf([at]);
      marks.add((x: b.center.dx, y: b.center.dy, width: b.width));
      roles[i] = b.longestSide < 0.45 && b.center.dy < 0.3 ? StrokeRole.eye : StrokeRole.face;
      continue;
    }
    // Ink out beside the head, and the tips in it, on either side. Ends that
    // overshoot the rim a little are none.
    final side = [0, 0];
    for (final (k, p) in at.indexed) {
      if (p.distance < 1.15) continue;
      final s = p.dx < 0 ? 0 : 1;
      side[s]++;
      if (k > 0) out[s] += (line[k] - line[k - 1]).distance / radius;
    }
    for (final s in const [0, 1]) {
      tips[s] += _tips([for (final p in at) (p.dx < 0) == (s == 0) ? p.distance : 0]);
    }
    if (!head.strokes.contains(i) && side[0] + side[1] > 0) {
      roles[i] = side[0] >= side[1] ? StrokeRole.leftGills : StrokeRole.rightGills;
    }
  }
  final left = out[0] > 0.3 && tips[0] > 0, right = out[1] > 0.3 && tips[1] > 0;
  final smile = marks.any((m) => m.y > 0.1 || m.width > 0.5);
  final missing = {
    if (marks.length < 3) ...[
      if (!marks.any((m) => m.x < 0 && m.y < 0.35 && m.width < 0.5)) AxolotlPart.leftEye,
      if (!marks.any((m) => m.x >= 0 && m.y < 0.35 && m.width < 0.5)) AxolotlPart.rightEye,
      if (!smile) AxolotlPart.smile,
    ],
    if (!left || tips[0] < 2) AxolotlPart.leftGills,
    if (!right || tips[1] < 2) AxolotlPart.rightGills,
  };
  final gills = tips[0] + tips[1];
  final state = marks.length >= 3 && left && right && tips[0] >= 3 && tips[1] >= 3
      ? DrawingState.done
      : marks.length >= 2 && left && right && gills >= 3 ||
            relaxed && marks.length + (left ? 1 : 0) + (right ? 1 : 0) >= 2
      ? DrawingState.enough
      : DrawingState.unfinished;
  return AxolotlLook(state, missing: missing, head: h, roles: roles);
}

/// How often [r] goes out past the head and comes back.
int _tips(List<double> r) {
  if (r.isEmpty) return 0;
  // A line may begin out there and come in.
  var n = 0, up = r.first > 1.15;
  var high = r.first, low = r.first;
  for (final v in r) {
    if (up) {
      high = math.max(high, v);
      if (v < high - 0.22) {
        if (high > 1.25) n++;
        up = false;
        low = v;
      }
    } else {
      low = math.min(low, v);
      if (v > low + 0.22 && v > 1.15) {
        up = true;
        high = v;
      }
    }
  }
  return up && high > 1.25 ? n + 1 : n;
}

/// The largest line that goes round, or two that do together.
({Rect box, Set<int> strokes})? _headOf(List<List<Offset>> lines) {
  ({Rect box, Set<int> strokes})? best;
  void consider(Set<int> of) {
    final points = [for (final i in of) ...lines[i]];
    final box = boundsOf([points]);
    if (best != null && best!.box.longestSide >= box.longestSide) return;
    if (_goesRound(points, box)) best = (box: box, strokes: of);
  }

  for (var i = 0; i < lines.length; i++) {
    consider({i});
  }
  // Two halves that meet at both ends may be larger than a gill that goes
  // round by itself.
  for (var i = 0; i < lines.length; i++) {
    for (var j = i + 1; j < lines.length; j++) {
      final a = lines[i], b = lines[j];
      if (a.length < 12 || b.length < 12) continue;
      final near = boundsOf([a, b]).longestSide * 0.2;
      bool meet(Offset p, Offset q) => (p - q).distance < near;
      if (meet(a.first, b.first) && meet(a.last, b.last) || meet(a.first, b.last) && meet(a.last, b.first)) consider({i, j});
    }
  }
  return best;
}

/// [points] lie evenly along the ink.
bool _goesRound(List<Offset> points, Rect box) {
  if (points.length < 24 || box.shortestSide < box.longestSide * 0.35) return false;
  const sectors = 24;
  final seen = List.filled(sectors, false);
  var near = 0;
  for (final p in points) {
    final v = Offset((p.dx - box.center.dx) / (box.width / 2), (p.dy - box.center.dy) / (box.height / 2));
    final r = v.distance;
    if (r < 0.6 || r > 1.4) continue;
    near++;
    seen[((v.direction + math.pi) / (2 * math.pi) * sectors).floor() % sectors] = true;
  }
  if (near < points.length * 0.78 || seen.where((s) => s).length < sectors * 0.72) return false;
  var ink = 0.0;
  for (var i = 1; i < points.length; i++) {
    ink += math.min((points[i] - points[i - 1]).distance, box.longestSide / 10);
  }
  // Round twice is still a head; round and round is a scribble.
  return ink < 2.4 * math.pi * (box.width + box.height) / 2;
}

double _length(List<Offset> s) {
  var l = 0.0;
  for (var i = 1; i < s.length; i++) {
    l += (s[i] - s[i - 1]).distance;
  }
  return l;
}

List<Offset> _even(List<Offset> s, double step) {
  if (s.length < 2) return s;
  final out = [s.first];
  var left = step;
  for (var i = 1; i < s.length; i++) {
    final d = (s[i] - s[i - 1]).distance;
    var at = left;
    while (at <= d) {
      out.add(Offset.lerp(s[i - 1], s[i], at / d)!);
      at += step;
    }
    left = at - d;
  }
  return out;
}
