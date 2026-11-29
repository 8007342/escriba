import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/input.dart';
import 'package:escriba/grading/ref_strokes.dart';
import 'package:escriba/grading/stroke_order.dart';
import 'package:flutter_test/flutter_test.dart';

const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 176, unit: 200);

RefGlyph loadRef(String set, String glyph) {
  final cp = glyph.runes.first.toRadixString(16).padLeft(4, '0');
  return RefGlyph.fromJson(jsonDecode(File('assets/refs/$set/$cp.json').readAsStringSync()) as Map<String, dynamic>);
}

/// Writes reference strokes into the frame, in [order], optionally reversing
/// some, with deterministic jitter.
List<GradingStroke> write(RefGlyph ref, {List<int>? order, Set<int> reversed = const {}, int seed = 1}) {
  final rnd = math.Random(seed);
  var t = 0;
  return [
    for (final j in order ?? List.generate(ref.strokes.length, (i) => i))
      GradingStroke([
        for (final p in (reversed.contains(j) ? ref.strokes[j].median.reversed : ref.strokes[j].median))
          GPoint(
            10 + p.x * 180 + (rnd.nextDouble() - 0.5) * 3,
            10 + p.y * 180 + (rnd.nextDouble() - 0.5) * 3,
            tMicros: t += 10000,
          ),
      ]),
  ];
}

void main() {
  const matcher = StrokeOrderMatcher();
  final shi = loadRef('han', '十');

  test('十 in the correct order passes', () {
    final r = matcher.match(write(shi), frame, shi);
    expect(r.countOk, isTrue);
    expect(r.orderErrors, isEmpty);
    expect(r.directionErrors, isEmpty);
    expect(r.assignment, [0, 1]);
    expect(r.strokeMatches.every((m) => m!.isMatch), isTrue);
    expect(r.orderScore, 1);
  });

  test('十 written vertical-first gives an order error on stroke 1', () {
    final r = matcher.match(write(shi, order: [1, 0]), frame, shi);
    expect(r.assignment, [1, 0]);
    expect(r.orderErrors.first, 0);
    expect(r.inversions, 1);
    expect(StrokeOrderMatcher.feedbackFor(r), ['grading.order.sequence']);
  });

  test('a reversed stroke gives a direction error', () {
    final r = matcher.match(write(shi, reversed: {0}), frame, shi);
    expect(r.orderErrors, isEmpty);
    expect(r.directionErrors, [0]);
    expect(r.strokeMatches[0]!.isMatch, isFalse);
    expect(r.strokeMatches[1]!.isMatch, isTrue);
  });

  test('an accepted alternative order is not an error', () {
    final alt = RefGlyph(
      glyph: '十',
      strokes: shi.strokes,
      acceptedOrders: const [
        [1, 0],
      ],
    );
    final r = matcher.match(write(alt, order: [1, 0]), frame, alt);
    expect(r.orderErrors, isEmpty);
    expect(r.matchedOrder, 1);
  });

  test('missing strokes are a count error unless the reference may merge them', () {
    final r = matcher.match(write(shi).sublist(0, 1), frame, shi);
    expect(r.countOk, isFalse);
    final merge = RefGlyph(glyph: '十', strokes: [RefStroke(shi.strokes[0].median, mayMerge: true), shi.strokes[1]]);
    expect(matcher.match(write(shi).sublist(0, 1), frame, merge).countOk, isTrue);
  });

  test('multi-stroke characters in order pass; kana from KanjiVG pass', () {
    for (final (set, g) in [('han', '国'), ('han', '學'), ('kanji', '語'), ('kana', 'あ'), ('kana', 'ソ')]) {
      final ref = loadRef(set, g);
      final r = matcher.match(write(ref, seed: g.runes.first), frame, ref);
      expect(r.orderErrors, isEmpty, reason: g);
      expect(r.directionErrors, isEmpty, reason: g);
      final ok = r.strokeMatches.where((m) => m!.isMatch).length;
      expect(ok, r.actualCount, reason: '$g strokes matched');
    }
  });

  test('swapping two strokes of 国 is detected', () {
    final ref = loadRef('han', '国');
    final order = List.generate(ref.strokes.length, (i) => i);
    final last = order.removeLast(); // the closing bottom stroke written first
    order.insert(0, last);
    final r = matcher.match(write(ref, order: order), frame, ref);
    expect(r.orderErrors, isNotEmpty);
    expect(r.assignment.first, ref.strokes.length - 1);
  });

  test('round-trips JSON', () {
    final again = RefGlyph.fromJson(jsonDecode(jsonEncode(shi.toJson())) as Map<String, dynamic>);
    expect(again.strokes.length, 2);
    expect(again.strokes[1].median.first, shi.strokes[1].median.first);
    expect(pathLength(again.strokes[0].median), closeTo(shi.strokes[0].length, 1e-9));
  });
}
