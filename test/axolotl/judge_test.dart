import 'dart:math' as math;

import 'package:escriba/axolotl/figure.dart';
import 'package:escriba/axolotl/judge.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/axolotl/versions.dart' show versions;

typedef Drawing = List<List<Offset>>;

/// The figure by an unsteady hand: [shake] of the box, each part moved,
/// turned and scaled a little by itself.
Drawing shaky(Drawing d, int seed, double shake) {
  final r = math.Random(seed);
  double some(double by) => (r.nextDouble() * 2 - 1) * by;
  return [
    for (final s in d)
      () {
        final c = boundsOf([s]).center, move = Offset(some(shake), some(shake));
        final turn = some(shake * 3), kx = 1 + some(shake * 2.5), ky = 1 + some(shake * 2.5);
        var w = Offset.zero;
        return [
          for (final p in s)
            () {
              w = w * 0.85 + Offset(some(shake * 0.25), some(shake * 0.25));
              final q = Offset((p.dx - c.dx) * kx, (p.dy - c.dy) * ky);
              return c + move + w + Offset(q.dx * math.cos(turn) - q.dy * math.sin(turn), q.dx * math.sin(turn) + q.dy * math.cos(turn));
            }(),
        ];
      }(),
  ];
}

List<Offset> zigzag(int legs, {double w = 0.8, double h = 0.7}) => [
  for (var i = 0; i <= legs; i++) Offset(0.1 + (i.isEven ? 0 : w), 0.1 + h * i / legs),
];

void main() {
  test('the figure itself is done', () {
    final l = lookAt(axolotlStrokes);
    expect(l.state, DrawingState.done);
    expect(l.missing, isEmpty);
    expect(l.roles, [StrokeRole.head, StrokeRole.eye, StrokeRole.eye, StrokeRole.face, StrokeRole.leftGills, StrokeRole.rightGills]);
  });

  test('every way to draw it passes, in any size, place, order and direction', () {
    for (final MapEntry(key: name, value: d) in versions.entries) {
      expect(lookAt(d).passes, isTrue, reason: name);
      final other = [for (final s in d.reversed) [for (final p in s.reversed) p * 40 + const Offset(900, -20)]];
      expect(lookAt(other).passes, isTrue, reason: '$name, other way round');
    }
  });

  test('unsteady hands pass', () {
    for (final (shake, least) in const [(0.03, 1.0), (0.06, 0.97), (0.09, 0.85)]) {
      var passed = 0, all = 0;
      for (final d in [axolotlStrokes, versions.values.first, versions.values.elementAt(1)]) {
        for (var seed = 0; seed < 200; seed++) {
          all++;
          if (lookAt(shaky(d, seed, shake)).passes) passed++;
        }
      }
      // ignore: avoid_print
      print('shake $shake: ${(100 * passed / all).toStringAsFixed(1)} % pass');
      expect(passed / all, greaterThanOrEqualTo(least), reason: 'shake $shake');
    }
  });

  test('a head in two strokes and straight whiskers pass', () {
    final head = axolotlStrokes.first, n = head.length ~/ 2;
    expect(lookAt([head.sublist(0, n), head.sublist(n), ...axolotlStrokes.skip(1)]).passes, isTrue);
  });

  test('scribbles, dots and lines do not', () {
    final r = math.Random(4);
    final wrong = <String, Drawing>{
      'nothing': [],
      'a dot': [const [Offset(0.5, 0.5)]],
      'a tap': [const [Offset(0.5, 0.5), Offset(0.505, 0.51)]],
      'a line': [const [Offset(0.1, 0.5), Offset(0.9, 0.5)]],
      'a zigzag': [zigzag(24)],
      'two zigzags': [zigzag(20), [for (final p in zigzag(20)) Offset(p.dy, p.dx)]],
      'round and round': [
        [for (var i = 0; i < 400; i++) const Offset(0.5, 0.5) + Offset.fromDirection(i / 9, 0.05 + 0.3 * ((i * 7) % 100) / 100)],
      ],
      'a spiral': [
        [for (var i = 0; i < 400; i++) const Offset(0.5, 0.5) + Offset.fromDirection(i / 8, 0.4 * i / 400)],
      ],
      'only a circle': [axolotlStrokes.first],
      'only a face': axolotlStrokes.take(4).toList(),
      'dots': [
        for (var i = 0; i < 12; i++) [Offset(r.nextDouble(), r.nextDouble()), Offset(r.nextDouble(), r.nextDouble()) * 0.001],
      ]..removeWhere((s) => s.length < 2),
    };
    for (final MapEntry(key: name, value: d) in wrong.entries) {
      expect(lookAt(d).passes, isFalse, reason: name);
    }
    for (final name in const ['a dot', 'a line', 'a zigzag', 'two zigzags', 'round and round', 'a spiral', 'only a circle']) {
      expect(lookAt(wrong[name]!, relaxed: true).passes, isFalse, reason: '$name, relaxed');
    }
    expect(lookAt([zigzag(24)]).state, DrawingState.mess);
  });

  test('it names what is missing', () {
    expect(lookAt(axolotlStrokes.take(4).toList()).missing, {AxolotlPart.leftGills, AxolotlPart.rightGills});
    expect(lookAt(axolotlStrokes.take(5).toList()).missing, {AxolotlPart.rightGills});
    expect(lookAt([axolotlStrokes.first]).missing, {...AxolotlPart.values}..remove(AxolotlPart.head));
    expect(lookAt([axolotlStrokes[1]]).missing, {...AxolotlPart.values});
  });

  test('after some help less will do', () {
    final d = [axolotlStrokes[0], axolotlStrokes[1], axolotlStrokes[2]];
    expect(lookAt(d).passes, isFalse);
    expect(lookAt(d, relaxed: true).passes, isTrue);
  });
}
