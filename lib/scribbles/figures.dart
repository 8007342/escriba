/// Stick figures in ballpoint (`r3-doodles` D5): a skeleton, its poses, faces
/// and hats, and the places where it can hold, or be held by, something else.
///
/// A figure is 1 tall when it stands. It looks to the right, x grows that way
/// and y grows downward; its hips are the origin.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'mulberry.dart';
import 'spec.dart';

const _rad = math.pi / 180;

/// The lengths of a figure: the head's radius, the back, and half an arm and
/// half a leg.
const headRadius = 0.15, _back = 0.31, _arm = 0.18, _leg = 0.195;

/// The angles of a body, in degrees. Limbs hang at 0, 90 points ahead, 180 up
/// and -90 behind. [back] leans ahead, [head] nods further than the back.
/// A limb is its upper and its lower half; the first of two lies in front.
class Pose {
  const Pose(
    this.back, {
    this.head = 0,
    required this.arm,
    required this.arm2,
    required this.leg,
    required this.leg2,
    this.air = 0,
    this.face = Face.smile,
    this.shows = const {},
  });

  final double back, head;
  final (double, double) arm, arm2, leg, leg2;

  /// How far its lowest point is above the ground.
  final double air;

  /// The face that goes with it when the scene names none.
  final Face face;

  /// What a figure in this pose says: not drawn when that is the answer.
  final Set<String> shows;

  static const stand = Pose(0, arm: (14, 24), arm2: (-16, -10), leg: (9, 6), leg2: (-9, -6));
  static const walk = Pose(4, arm: (-32, -8), arm2: (34, 62), leg: (34, 12), leg2: (-18, -42), shows: {'walk', 'go', 'run'});
  static const run = Pose(16, arm: (-62, 28), arm2: (58, 128), leg: (76, 8), leg2: (-36, -92), air: 0.06, face: Face.grin, shows: {'run', 'walk', 'go', 'sport', 'jump'});
  static const sit = Pose(-6, arm: (24, 58), arm2: (-34, -12), leg: (88, 6), leg2: (82, -8), shows: {'sit', 'chair'});
  static const sitFloor = Pose(-14, arm: (-38, -24), arm2: (30, 62), leg: (122, 42), leg2: (100, 78), shows: {'sit'});
  static const lie = Pose(-88, head: 4, arm: (-90, -60), arm2: (-150, -40), leg: (92, 88), leg2: (128, 48), face: Face.asleep, shows: {'sleep', 'dream', 'tired', 'rest', 'bed', 'night'});
  static const sleep = Pose(-90, head: 10, arm: (-215, -120), arm2: (80, 96), leg: (90, 90), leg2: (118, 62), face: Face.asleep, shows: {'sleep', 'dream', 'tired', 'rest', 'bed', 'night'});
  static const jump = Pose(0, arm: (112, 158), arm2: (-112, -158), leg: (52, -28), leg2: (-52, -86), air: 0.2, face: Face.grin, shows: {'jump', 'dance', 'happy', 'joy'});
  static const climb = Pose(10, arm: (112, 166), arm2: (88, 140), leg: (86, 8), leg2: (22, -14), face: Face.strain, shows: {'climb'});
  static const push = Pose(34, arm: (92, 86), arm2: (78, 96), leg: (40, -24), leg2: (-34, -46), face: Face.strain, shows: {'push', 'work'});
  static const pull = Pose(-32, head: -4, arm: (82, 90), arm2: (70, 84), leg: (52, 30), leg2: (26, 4), face: Face.strain, shows: {'pull', 'work'});
  static const carry = Pose(-7, arm: (38, 108), arm2: (28, 100), leg: (20, 6), leg2: (-14, -24), shows: {'carry', 'bring', 'work'});
  static const lift = Pose(0, arm: (112, 176), arm2: (-112, -176), leg: (24, -6), leg2: (-24, 6), face: Face.strain, shows: {'lift', 'strong'});
  static const hang = Pose(0, arm: (116, 180), arm2: (-116, -180), leg: (16, -10), leg2: (-10, -34), air: 0.1, face: Face.worry, shows: {'hang', 'climb'});
  static const fall = Pose(-118, head: 10, arm: (150, 110), arm2: (210, 250), leg: (20, 70), leg2: (74, 20), air: 0.25, face: Face.oh, shows: {'fall'});
  static const slip = Pose(-46, head: 12, arm: (118, 150), arm2: (-120, -96), leg: (106, 84), leg2: (54, 92), air: 0.06, face: Face.oh, shows: {'fall', 'ice'});
  static const dance = Pose(-8, head: 8, arm: (104, 172), arm2: (-62, -140), leg: (26, -50), leg2: (-10, 4), face: Face.sing, shows: {'dance', 'party', 'happy', 'joy'});
  static const wave = Pose(0, head: -4, arm: (100, 164), arm2: (-18, -8), leg: (9, 6), leg2: (-9, -6), face: Face.grin, shows: {'wave', 'hello', 'goodbye'});
  static const think = Pose(-2, head: 10, arm: (40, 150), arm2: (4, 84), leg: (9, 6), leg2: (-9, -6), face: Face.flat, shows: {'think', 'idea', 'question'});
  static const read = Pose(-10, head: 18, arm: (36, 104), arm2: (30, 98), leg: (116, 40), leg2: (102, 84), shows: {'read', 'book', 'books', 'sit'});
  static const fish = Pose(-4, arm: (52, 100), arm2: (38, 92), leg: (88, 8), leg2: (80, -6), shows: {'fish', 'fishing', 'sit'});
  static const paint = Pose(4, arm: (92, 112), arm2: (-20, 34), leg: (12, 4), leg2: (-12, -8), face: Face.smirk, shows: {'paint', 'painting', 'draw', 'write', 'art'});
  static const fence = Pose(12, head: -6, arm: (84, 92), arm2: (-104, -168), leg: (72, 4), leg2: (-36, -44), face: Face.cross, shows: {'fight', 'angry', 'war'});
  static const hide = Pose(28, head: 2, arm: (38, 142), arm2: (28, 136), leg: (104, -34), leg2: (92, -40), face: Face.worry, shows: {'hide', 'afraid', 'fear'});
  static const peek = Pose(22, head: -6, arm: (118, 72), arm2: (100, 60), leg: (14, 0), leg2: (-12, -20), face: Face.oh, shows: {'look', 'see', 'hide'});
  static const cheer = Pose(0, arm: (110, 156), arm2: (-110, -156), leg: (16, 10), leg2: (-16, -10), face: Face.grin, shows: {'win', 'winner', 'happy', 'joy', 'victory'});
  static const squashed = Pose(-90, head: 6, arm: (-64, -86), arm2: (-132, -84), leg: (74, 98), leg2: (104, 82), face: Face.dizzy, shows: {'fall', 'heavy'});
  static const kneel = Pose(8, arm: (54, 78), arm2: (36, 62), leg: (86, 2), leg2: (4, -84), shows: {'kneel', 'garden'});
  static const crawl = Pose(74, head: -52, arm: (6, 12), arm2: (-14, -4), leg: (12, -84), leg2: (-22, -88), shows: {'crawl', 'baby'});
  static const kick = Pose(-14, arm: (-52, -84), arm2: (64, 92), leg: (78, 88), leg2: (-10, -6), face: Face.grin, shows: {'kick', 'football', 'ball', 'sport'});
  static const throwing = Pose(-12, arm: (-100, -176), arm2: (74, 86), leg: (34, 14), leg2: (-24, -34), face: Face.grin, shows: {'throw', 'ball', 'sport'});
  static const tiptoe = Pose(10, head: -6, arm: (62, 118), arm2: (48, 104), leg: (54, -18), leg2: (-6, -24), face: Face.smirk, shows: {'walk', 'quiet', 'thief', 'steal'});
  static const reach = Pose(4, head: -12, arm: (106, 172), arm2: (-24, -40), leg: (6, 4), leg2: (-14, -34), shows: {'reach'});
  static const lean = Pose(-16, arm: (-70, -84), arm2: (24, 60), leg: (22, 8), leg2: (44, -2), face: Face.smirk, shows: {'lean', 'rest', 'wait'});
  static const handstand = Pose(180, arm: (64, 4), arm2: (-64, -4), leg: (162, 190), leg2: (-162, -150), face: Face.grin, shows: {'sport', 'strong'});
  static const meditate = Pose(0, arm: (38, 62), arm2: (-38, -62), leg: (82, -96), leg2: (-82, 96), face: Face.calm, shows: {'calm', 'peace', 'yoga', 'sit'});
  static const bow = Pose(64, arm: (30, 8), arm2: (-60, -84), leg: (8, 6), leg2: (-4, -2), face: Face.calm, shows: {'bow', 'thanks', 'thank you', 'hello'});
  static const ride = Pose(6, arm: (58, 82), arm2: (48, 74), leg: (54, -8), leg2: (40, -18), face: Face.grin, shows: {'ride', 'horse'});

  static const all = <String, Pose>{
    'stand': stand, 'walk': walk, 'run': run, 'sit': sit, 'sitFloor': sitFloor, 'lie': lie, 'sleep': sleep, 'jump': jump, 'climb': climb, //
    'push': push, 'pull': pull, 'carry': carry, 'lift': lift, 'hang': hang, 'fall': fall, 'slip': slip, 'dance': dance, 'wave': wave,
    'think': think, 'read': read, 'fish': fish, 'paint': paint, 'fence': fence, 'hide': hide, 'peek': peek, 'cheer': cheer,
    'squashed': squashed, 'kneel': kneel, 'crawl': crawl, 'kick': kick, 'throwing': throwing, 'tiptoe': tiptoe, 'reach': reach,
    'lean': lean, 'handstand': handstand, 'meditate': meditate, 'bow': bow, 'ride': ride,
  };
}

enum Face { smile, grin, sing, smirk, flat, calm, oh, worry, strain, cross, asleep, dizzy, sad, tongue }

enum Hat { none, tuft, curls, long, pigtails, bun, cap, top, party, crown, chef, beret, bow, bandana }

/// The joints of a figure in a pose.
class Figure {
  Figure._(this.hip, this.neck, this.head, this.tilt, this.arms, this.legs);

  factory Figure(Pose p, {Offset? hand, Offset? hand2}) {
    Offset ray(Offset from, double deg, double l) => from + Offset(math.sin(deg * _rad), math.cos(deg * _rad)) * l;
    const hip = Offset.zero;
    final neck = ray(hip, 180 - p.back, _back);
    final tilt = (p.back + p.head) * _rad;
    final head = neck + Offset(math.sin(tilt), -math.cos(tilt)) * (headRadius * 1.02);
    final shoulder = Offset.lerp(hip, neck, 0.84)!;
    List<Offset> limb(Offset from, (double, double) a, double l, {Offset? to, double bend = 1}) {
      if (to != null) return reachFor(from, to, l, bend: bend);
      final mid = ray(from, a.$1, l);
      return [from, mid, ray(mid, a.$2, l)];
    }

    return Figure._(
      hip,
      neck,
      head,
      tilt,
      [limb(shoulder, p.arm, _arm, to: hand), limb(shoulder, p.arm2, _arm, to: hand2, bend: 1)],
      [limb(hip, p.leg, _leg), limb(hip, p.leg2, _leg)],
    );
  }

  final Offset hip, neck, head;

  /// Of the head, in radians.
  final double tilt;

  /// Shoulder, elbow, hand and hip, knee, foot; the front ones first.
  final List<List<Offset>> arms, legs;

  Offset get hand => arms[0][2];
  Offset get hand2 => arms[1][2];
  Offset get crown => head + Offset(math.sin(tilt), -math.cos(tilt)) * headRadius;

  /// Its lowest point.
  double get ground => [
    hip.dy,
    head.dy + headRadius,
    for (final l in [...arms, ...legs]) ...[l[1].dy, l[2].dy],
  ].reduce(math.max);

  /// The places others can be joined to.
  Offset at(String name) => switch (name) {
    'hand' => hand,
    'hand2' => hand2,
    'hands' => (hand + hand2) / 2,
    'head' => head,
    'crown' => crown,
    'neck' => neck,
    'seat' => hip + const Offset(0, 0.015),
    'back' => (hip + neck) / 2,
    'foot' => legs[0][2],
    'foot2' => legs[1][2],
    'feet' => Offset((legs[0][2].dx + legs[1][2].dx) / 2, math.max(legs[0][2].dy, legs[1][2].dy)),
    'ground' => Offset(hip.dx, ground),
    _ => throw ArgumentError('a figure has no $name'),
  };
}

/// Two halves of length [l] from [from] to [to]; what is too far is reached
/// for with a stretched arm, as far as a drawn arm stretches. [bend]: the side
/// of the elbow.
List<Offset> reachFor(Offset from, Offset to, double l, {double bend = 1}) {
  const stretch = 1.35;
  var d = to - from, far = d.distance;
  if (far < 1e-6) {
    d = const Offset(0, 1e-3);
    far = 1e-3;
  }
  if (far >= 2 * l) {
    final end = far <= 2 * l * stretch ? to : from + d / far * (2 * l * stretch);
    return [from, Offset.lerp(from, end, 0.5)! + Offset(0, l * 0.08), end];
  }
  final h = math.sqrt(math.max(0, l * l - far * far / 4)), n = Offset(-d.dy, d.dx) / far;
  final a = from + d / 2 + n * h, b = from + d / 2 - n * h;
  // Elbows hang: the lower of the two.
  return [from, (a.dy >= b.dy) == (bend > 0) ? a : b, to];
}

/// The lines of [f], with a little of the hand that drew it.
List<PenLine> drawFigure(Figure f, {required Mulberry32 r, Face face = Face.smile, Hat hat = Hat.none, bool moustache = false}) {
  Offset j(double a) => Offset(r.between(-a, a), r.between(-a, a));
  final out = <PenLine>[];

  PenLine limb(List<Offset> l) => PenLine([
    l[0],
    Offset.lerp(l[0], l[1], 0.72)! + j(0.006),
    l[1],
    Offset.lerp(l[1], l[2], 0.28)! + j(0.006),
    l[2] + j(0.006),
  ]);
  PenLine leg(List<Offset> l) {
    // A little foot, ahead of the shin.
    final d = l[2] - l[1], u = d / math.max(d.distance, 1e-6);
    final toe = Offset(u.dy, -u.dx) * 0.062;
    final base = limb(l).points;
    return PenLine([...base.take(4), l[2], l[2], l[2] + toe * 0.55 + j(0.004), l[2] + toe]);
  }

  out
    ..add(limb(f.arms[1]))
    ..add(leg(f.legs[1]));
  final side = Offset(f.neck.dy - f.hip.dy, f.hip.dx - f.neck.dx);
  out
    ..add(PenLine([f.neck, Offset.lerp(f.neck, f.hip, 0.5)! + side * r.between(-0.05, 0.05), f.hip]))
    ..add(leg(f.legs[0]));

  Offset on(double x, double y) {
    final c = math.cos(f.tilt), s = math.sin(f.tilt);
    return f.head + Offset(x * c - y * s, x * s + y * c) * headRadius;
  }

  PenLine curve(List<(double, double)> p, {double width = 1, bool cover = false, bool fill = false, bool soft = true}) =>
      PenLine([for (final (x, y) in p) on(x, y)], width: width, cover: cover, fill: fill, soft: soft);
  void add(List<(double, double)> p, {double width = 1, bool cover = false, bool fill = false, bool soft = true}) =>
      out.add(curve(p, width: width, cover: cover, fill: fill, soft: soft));

  if (hat == Hat.long) add([(-0.2, -1), (-1.15, -0.7), (-1.1, 0.4), (-1.35, 1.25)]);
  if (hat == Hat.pigtails) {
    add([(-0.85, -0.5), (-1.5, -0.7), (-1.6, 0.1), (-1.25, 0.5)]);
    add([(0.75, -0.65), (1.3, -1.0), (1.55, -0.4), (1.4, 0.1)]);
  }
  // The head closes a little beyond its start.
  final from = r.between(-2.2, -1.2), lean = r.between(-0.05, 0.05);
  out.add(
    PenLine([
      for (var i = 0; i <= 17; i++)
        on(math.cos(from + i / 16 * 2 * math.pi) * (1 + lean * i / 17), math.sin(from + i / 16 * 2 * math.pi) * (1 + lean * i / 17)),
    ], cover: true),
  );

  // Eyes and mouth look ahead.
  const x = 0.2, ex = 0.33, ey = -0.12;
  void dots() {
    for (final e in [x - ex, x + ex]) {
      add([(e, ey - 0.05), (e, ey + 0.06)], width: 1.35);
    }
  }

  void lids(double bow) {
    for (final e in [x - ex, x + ex]) {
      add([(e - 0.17, ey), (e, ey + bow), (e + 0.17, ey)], width: 0.85);
    }
  }

  switch (face) {
    case Face.smile:
      dots();
      add([(x - 0.3, 0.32), (x, 0.58), (x + 0.3, 0.3)], width: 0.9);
    case Face.grin:
      dots();
      add([(x - 0.36, 0.22), (x + 0.36, 0.2), (x + 0.28, 0.6), (x - 0.2, 0.66), (x - 0.36, 0.22)], width: 0.85);
    case Face.sing:
      lids(-0.2);
      add([for (var i = 0; i <= 8; i++) (x + 0.15 * math.cos(i * math.pi / 4), 0.42 + 0.18 * math.sin(i * math.pi / 4))], width: 0.85);
    case Face.smirk:
      dots();
      add([(x - 0.22, 0.44), (x + 0.12, 0.5), (x + 0.36, 0.24)], width: 0.9);
    case Face.flat:
      dots();
      add([(x - 0.24, 0.42), (x + 0.26, 0.38)], width: 0.9);
    case Face.calm:
      lids(0.18);
      add([(x - 0.24, 0.34), (x, 0.52), (x + 0.24, 0.32)], width: 0.9);
    case Face.oh:
      dots();
      add([for (var i = 0; i <= 8; i++) (x + 0.13 * math.cos(i * math.pi / 4), 0.46 + 0.17 * math.sin(i * math.pi / 4))], width: 0.85);
    case Face.worry:
      dots();
      add([(x - ex - 0.16, ey - 0.26), (x - ex + 0.14, ey - 0.38)], width: 0.8);
      add([(x + ex - 0.14, ey - 0.38), (x + ex + 0.16, ey - 0.26)], width: 0.8);
      add([(x - 0.26, 0.48), (x - 0.08, 0.36), (x + 0.08, 0.5), (x + 0.28, 0.38)], width: 0.85);
    case Face.strain:
      for (final (e, d) in [(x - ex, 1.0), (x + ex, -1.0)]) {
        add([(e - 0.13 * d, ey - 0.13), (e + 0.12 * d, ey), (e - 0.13 * d, ey + 0.13)], width: 0.85, soft: false);
      }
      add([(x - 0.26, 0.42), (x + 0.28, 0.4)], width: 0.9);
    case Face.cross:
      dots();
      add([(x - ex - 0.16, ey - 0.36), (x - ex + 0.18, ey - 0.2)], width: 0.9);
      add([(x + ex - 0.18, ey - 0.2), (x + ex + 0.16, ey - 0.36)], width: 0.9);
      add([(x - 0.24, 0.5), (x, 0.36), (x + 0.26, 0.48)], width: 0.9);
    case Face.asleep:
      lids(0.18);
      add([(x - 0.1, 0.42), (x + 0.12, 0.42)], width: 0.9);
    case Face.dizzy:
      for (final e in [x - ex, x + ex]) {
        add([(e - 0.13, ey - 0.13), (e + 0.13, ey + 0.13)], width: 0.85);
        add([(e + 0.13, ey - 0.13), (e - 0.13, ey + 0.13)], width: 0.85);
      }
      add([(x - 0.28, 0.46), (x - 0.1, 0.36), (x + 0.1, 0.5), (x + 0.28, 0.4)], width: 0.85);
    case Face.sad:
      dots();
      add([(x - 0.26, 0.56), (x, 0.34), (x + 0.26, 0.54)], width: 0.9);
    case Face.tongue:
      dots();
      add([(x - 0.32, 0.3), (x, 0.44), (x + 0.32, 0.28)], width: 0.9);
      add([(x - 0.08, 0.42), (x - 0.06, 0.76), (x + 0.16, 0.74), (x + 0.16, 0.4)], width: 0.85);
  }
  if (moustache) out.addAll([for (final l in moustacheOn(on(x, 0.2), headRadius * 0.95, f.tilt)) l]);

  switch (hat) {
    case Hat.none || Hat.long:
      break;
    case Hat.pigtails:
      add([(-0.5, -0.85), (0.1, -0.6), (0.62, -0.78)], width: 0.9);
    case Hat.tuft:
      for (final (a, b) in [(-0.25, -0.5), (0.0, -0.1), (0.22, 0.35)]) {
        add([(a * 0.7, -0.97), (a, -1.2), (b, -1.48)], width: 0.9);
      }
    case Hat.curls:
      add([
        for (var i = 0; i <= 40; i++)
          (
            -math.cos(0.15 + i / 40 * (math.pi - 0.5)) * 1.0 - 0.16 * math.sin(i / 40 * 2 * math.pi * 6),
            -math.sin(0.15 + i / 40 * (math.pi - 0.5)) * 1.0 - 0.14 * math.cos(i / 40 * 2 * math.pi * 6),
          ),
      ], width: 0.85);
    case Hat.bun:
      add([for (var i = 0; i <= 9; i++) (-0.35 + 0.34 * math.cos(i * math.pi / 4 + 1), -1.25 + 0.3 * math.sin(i * math.pi / 4 + 1))], width: 0.9);
      add([(-0.9, -0.42), (-0.1, -0.5), (0.5, -0.86)], width: 0.9);
    case Hat.cap:
      add([(-0.95, -0.42), (-0.85, -1.25), (0.2, -1.5), (0.82, -1.0), (0.84, -0.55)], cover: true);
      add([(-0.95, -0.42), (0.3, -0.58), (1.5, -0.46)]);
    case Hat.top:
      add([(-0.62, -0.84), (-0.68, -1.95), (0.56, -2.0), (0.62, -0.88), (-0.62, -0.84)], cover: true, soft: false);
      add([(-1.05, -0.78), (0.0, -0.86), (1.08, -0.84)], width: 1.2);
      add([(-0.62, -1.1), (0.6, -1.14)], width: 0.9);
    case Hat.party:
      add([(-0.66, -0.78), (0.12, -2.0), (0.68, -0.8), (-0.66, -0.78)], cover: true, soft: false);
      add([(-0.34, -1.28), (0.46, -1.24)], width: 0.85);
      add([(0.12, -2.0), (0.02, -2.2)], width: 0.85);
      add([(0.12, -2.0), (0.26, -2.18)], width: 0.85);
    case Hat.crown:
      add([(-0.7, -0.74), (-0.84, -1.5), (-0.38, -1.12), (0.0, -1.64), (0.38, -1.14), (0.84, -1.54), (0.72, -0.76), (-0.7, -0.74)], cover: true, soft: false);
    case Hat.chef:
      add([(-0.62, -0.8), (-0.64, -1.24), (-1.12, -1.4), (-0.95, -2.0), (-0.35, -1.95), (0.05, -2.3), (0.5, -1.95), (1.08, -1.9), (1.0, -1.35), (0.6, -1.24), (0.62, -0.82), (-0.62, -0.8)], cover: true);
      add([(-0.62, -1.08), (0.62, -1.1)], width: 0.85);
    case Hat.beret:
      add([(-0.9, -0.6), (-1.35, -1.05), (-0.4, -1.45), (0.7, -1.3), (0.8, -0.78), (-0.9, -0.6)], cover: true);
      add([(-0.3, -1.38), (-0.24, -1.62)]);
    case Hat.bow:
      for (final d in [-1.0, 1.0]) {
        add([(0, -1.14), (0.55 * d, -1.6), (0.62 * d, -0.95), (0, -1.14)], soft: false);
      }
    case Hat.bandana:
      add([(-0.98, -0.34), (-0.7, -1.2), (0.3, -1.2), (0.98, -0.42), (0.0, -0.5), (-0.98, -0.34)], cover: true);
      add([(-0.96, -0.36), (-1.5, -0.3), (-1.7, 0.1)]);
      add([(-0.96, -0.36), (-1.35, -0.62), (-1.75, -0.52)]);
  }
  // The front arm last: what it holds is before the body.
  out.add(limb(f.arms[0]));
  return out;
}

/// A curly moustache [wide] across, under a nose at [at].
List<PenLine> moustacheOn(Offset at, double wide, [double turn = 0]) {
  final c = math.cos(turn), s = math.sin(turn);
  Offset on(double x, double y) => at + Offset(x * c - y * s, x * s + y * c) * wide;
  return [
    for (final d in [-1.0, 1.0])
      PenLine([
        on(0, 0), on(0.14 * d, -0.08), on(0.3 * d, 0.06), on(0.46 * d, 0.06), on(0.56 * d, -0.1), on(0.47 * d, -0.19), on(0.4 * d, -0.1), //
        on(0.47 * d, -0.19), on(0.62 * d, -0.08), on(0.5 * d, 0.16), on(0.28 * d, 0.2), on(0.1 * d, 0.13), on(0, 0.04),
      ], fill: true, width: 0.8),
  ];
}
