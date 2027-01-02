/// Simulated hands for Arabic dots (`r4-marks`): the app's own pen strokes of
/// a letter or a word, its dots written the way people write them.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/grading/arabic_dots.dart' show kArabicDots;
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/handwriting_grader.dart' show RefGlyphLoader;
import 'package:escriba/grading/input.dart';
import 'package:escriba/grading/ref_strokes.dart';


/// One letter's dots: where they are, in letter sizes.
typedef DotGroup = ({List<P2> dots, bool above});

/// A way to write the dots of one letter.
enum DotHand {
  /// One sample, a pen that only touches the glass.
  touch,

  /// Two samples a hair apart.
  tap,

  /// Short strokes, as the model shows them.
  ticks,

  /// Small circles that touch each other.
  blobs,

  /// Two dots as one dash, three as a caret.
  dash, longDash, shortDash, vee, bend,

  /// Three dots as a closed triangle or as a dash with a dot; two as [dash].
  triangle, dashAndDot,
  large, close, farOff, drifted, oneUnderOther,
}

/// The hands that write two dots in one stroke.
const joinedDots = {DotHand.dash, DotHand.longDash, DotHand.shortDash, DotHand.vee, DotHand.bend};

class ArabicInk {
  ArabicInk._(this.text, this.body, this.groups, this.late);

  /// The pen strokes of [text] (null: the app has none), in letter sizes from
  /// the middle of the text and its baseline.
  static ArabicInk? of(String text) {
    final ref = loadWordRef(text);
    if (ref == null) return null;
    final counts = [for (final c in text.split('')) ?kArabicDots[c]];
    final hamzas = text.split('').where('أإؤئ'.contains).length, n = counts.fold(0, (a, d) => a + d.$1);
    final lines = [for (final s in ref) [for (final p in s) P2(p.x - 0.5, p.y - 0.88)]];
    final at = lines.length - n - hamzas;
    if (at < 1) return null;
    var i = at;
    final groups = <DotGroup>[];
    for (final (k, above) in counts) {
      groups.add((dots: [for (var j = 0; j < k; j++) centroid(lines[i++])], above: above));
    }
    return ArabicInk._(text, lines.sublist(0, at), groups, lines.sublist(at + n));
  }

  static List<List<P2>>? loadWordRef(String text) {
    final f = File(RefGlyphLoader.assetPath('arab', text));
    if (!f.existsSync()) return null;
    return [for (final s in RefGlyph.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>).strokes) s.median];
  }

  final String text;
  final List<List<P2>> body, late;
  final List<DotGroup> groups;

  /// Written in [frame] by the hand [seed]; [hand] writes the dots, [mixed]
  /// any hand for each letter. [groups]: other dots than its own.
  List<GradingStroke> write(GradingFrame frame, int seed, DotHand hand, {bool mixed = false, List<DotGroup>? groups, List<List<P2>>? body}) {
    final r = math.Random(seed * 7919 + 13);
    double u(double a) => (r.nextDouble() * 2 - 1) * a;
    final sx = 0.95 + u(0.12), sy = 0.95 + u(0.12), lean = u(0.12), turn = u(0.04);
    final p1 = r.nextDouble() * 6.28, p2 = r.nextDouble() * 6.28, p3 = r.nextDouble() * 6.28;
    final a1 = 0.05 + u(0.03), a2 = 0.04 + u(0.02);
    P2 move(P2 p) {
      final x = p.x + a1 * math.sin(p.x / 0.53 + p1) + 0.012 * math.sin(p.y / 0.14 + p3);
      final y = p.y + a2 * math.sin(p.x / 0.7 + p2) + 0.012 * math.sin(p.x / 0.13 + p3);
      return P2(x * sx - lean * y, y * sy + turn * x);
    }

    final marks = [
      for (final g in groups ?? this.groups) ...dotsBy(mixed ? DotHand.values[r.nextInt(DotHand.values.length)] : hand, g, r),
      ...late,
    ]..shuffle(r);
    var t = 0;
    GPoint at(P2 p) => GPoint(frame.box.centerX + p.x * frame.unit, frame.baselineY + p.y * frame.unit, tMicros: t += 8000);
    return [for (final s in [...body ?? this.body, ...marks]) GradingStroke([for (final p in s) at(move(p))])];
  }
}

List<List<P2>> dotsBy(DotHand hand, DotGroup g, math.Random r) {
  double u(double a) => (r.nextDouble() * 2 - 1) * a;
  final n = g.dots.length, up = g.above ? -1.0 : 1.0;
  var c = centroid(g.dots) + P2(u(0.03), u(0.03));
  if (hand == DotHand.farOff) c += P2(u(0.05), up * (0.12 + r.nextDouble() * 0.1));
  // Towards the letter before, as a quick hand puts them, or the next.
  if (hand == DotHand.drifted) c += P2((r.nextInt(3) == 0 ? 1 : -1) * (0.1 + r.nextDouble() * 0.1), u(0.03));
  final gap = switch (hand) {
    DotHand.large => 0.2 + u(0.03),
    DotHand.close || DotHand.blobs => 0.065 + u(0.01),
    _ => 0.13 + u(0.03),
  };
  final tilt = u(0.35);
  P2 turned(P2 p) => c + P2(p.x * math.cos(tilt) - p.y * math.sin(tilt), p.x * math.sin(tilt) + p.y * math.cos(tilt));
  P2 place(int i) {
    if (n == 1) return turned(const P2(0, 0));
    if (hand == DotHand.oneUnderOther && n == 2) return turned(P2(u(0.02), (i - 0.5) * gap));
    if (n == 3) return turned(P2((i - 1) * -0.5 * gap, i == 1 ? -0.5 * gap : 0.3 * gap));
    return turned(P2((0.5 - i) * gap, 0));
  }

  List<P2> line(List<P2> p) => resample([for (final q in p) turned(q)], 10);
  List<P2> tick(P2 p, double l) => [p + P2(l / 2, -l / 2), p, p + P2(-l / 2, l / 2)];
  List<P2> ring(P2 p, double d) => [for (var i = 0; i <= 8; i++) p + P2(d / 2 * math.cos(i * 0.8), d / 2 * math.sin(i * 0.8))];

  if (n == 2 && (joinedDots.contains(hand) || hand == DotHand.triangle || hand == DotHand.dashAndDot)) {
    final l = switch (hand) {
      DotHand.longDash => 0.24 + u(0.04),
      DotHand.shortDash => 0.105 + u(0.01),
      _ => 0.16 + u(0.03),
    };
    return [
      switch (hand) {
        DotHand.vee => line([P2(l / 2, -0.3 * l), P2(0, 0.25 * l), P2(-l / 2, -0.3 * l)]),
        DotHand.bend => line([P2(l / 2, -0.25 * l), P2(0.05 * l, -0.05 * l), P2(0, 0.15 * l), P2(-l / 2, 0.1 * l)]),
        _ => line([P2(l / 2, 0), P2(-l / 2, 0.1 * l)]),
      },
    ];
  }
  if (n == 3 && hand == DotHand.dashAndDot) {
    final l = 0.16 + u(0.02);
    return [line([P2(l / 2, 0.03), P2(-l / 2, 0.04)]), tick(turned(const P2(0, -0.08)), 0.03)];
  }
  if (n == 3 && (joinedDots.contains(hand) || hand == DotHand.triangle)) {
    final l = hand == DotHand.longDash ? 0.24 : 0.17 + u(0.03);
    return [
      line([P2(l / 2, 0.3 * l), P2(0, -0.4 * l), P2(-l / 2, 0.3 * l), if (hand == DotHand.triangle) P2(l / 2, 0.3 * l)]),
    ];
  }
  return [
    for (var i = 0; i < n; i++)
      switch (hand) {
        DotHand.touch => [place(i)],
        DotHand.tap => [place(i), place(i) + P2(u(0.01), u(0.01))],
        DotHand.blobs => ring(place(i), 0.045),
        DotHand.large => ring(place(i), 0.08),
        // One dot is a dot, however quick.
        _ => tick(place(i), 0.02 + r.nextDouble() * 0.03),
      },
  ];
}

/// The round ة of a hand that prints: the o of ö, standing where [like] does.
List<P2> ring([List<P2>? like]) {
  final b = like == null ? null : Bounds.of(like);
  final foot = b?.maxY ?? 0.0, x = b?.centerX ?? 0.0;
  return [for (var i = 0; i <= 16; i++) P2(x + 0.15 * math.sin(i * math.pi / 8), foot - 0.15 - 0.15 * math.cos(i * math.pi / 8))];
}

/// Letters that differ in their dots alone, or nearly.
const dotFamilies = ['بتث', 'تن', 'بن', 'جحخ', 'دذ', 'رز', 'سش', 'صض', 'طظ', 'عغ', 'هة', 'يى', 'قف', 'فو', 'قو'];
