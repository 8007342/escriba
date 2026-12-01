// Hangul: the authored stroke references (assets/refs/hangul) drive stroke
// order, stroke-matched completion and grading against the Gowun Dodum model.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

RefGlyph loadRef(String glyph) {
  final cp = glyph.runes.first.toRadixString(16).padLeft(4, '0');
  return RefGlyph.fromJson(jsonDecode(File('assets/refs/hangul/$cp.json').readAsStringSync()) as Map<String, dynamic>);
}

/// A square practice slot as the app lays it out (slotFrame, square: the
/// glyph em is 0.8 of the side; the reference box is the whole slot).
const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 20 + 160 * 0.88, unit: 160);

/// Writes the reference strokes into the slot in [order], with a small
/// deterministic tremor, optionally reversing some strokes.
List<GradingStroke> write(RefGlyph ref, {List<int>? order, Set<int> reversed = const {}, int seed = 1}) {
  final rnd = math.Random(seed);
  var t = 0;
  return [
    for (final j in order ?? List.generate(ref.strokes.length, (i) => i))
      GradingStroke([
        for (final p in (reversed.contains(j) ? ref.strokes[j].median.reversed : ref.strokes[j].median))
          GPoint(
            p.x * 200 + (rnd.nextDouble() - 0.5) * 2,
            p.y * 200 + (rnd.nextDouble() - 0.5) * 2,
            tMicros: t += 12000,
          ),
      ]),
  ];
}

const gowun = 'GowunDodum';
bool _loaded = false;
Future<void> loadGowun() async {
  if (_loaded) return;
  final bytes = File('assets/fonts/script/GowunDodum-Regular.ttf').readAsBytesSync();
  await (FontLoader(gowun)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  _loaded = true;
}

void main() {
  const matcher = StrokeOrderMatcher();
  final giyeok = loadRef('ㄱ'), a = loadRef('ㅏ'), ga = loadRef('가');

  group('references', () {
    test('ㄱ is one stroke, ㅏ two, 가 three (ㄱ then ㅏ)', () {
      expect(giyeok.strokes, hasLength(1));
      expect(a.strokes, hasLength(2));
      expect(ga.strokes, hasLength(3));
      // ㄱ: across, then down.
      final g = giyeok.strokes.single;
      expect(g.median.last.y, greaterThan(g.median.first.y + 0.2));
      expect(g.median.last.x, greaterThan(g.median.first.x + 0.2));
      // 가: the consonant sits left of the vowel; ㅏ's long stroke goes down first.
      expect(ga.strokes[0].start.x, lessThan(ga.strokes[1].start.x));
      expect(ga.strokes[1].end.y, greaterThan(ga.strokes[1].start.y + 0.4));
      expect(ga.strokes[2].end.x, greaterThan(ga.strokes[2].start.x));
    });

    test('ㅌ accepts the ㄷ-first order', () {
      final tieut = loadRef('ㅌ');
      expect(tieut.acceptedOrders, [
        [0, 2, 1],
      ]);
      final r = matcher.match(write(tieut, order: [0, 2, 1]), frame, tieut);
      expect(r.orderErrors, isEmpty);
    });
  });

  group('stroke order', () {
    for (final g in ['ㄱ', 'ㅏ', '가', 'ㅎ', '한', '과', '빠', '토']) {
      test('$g written in order matches every stroke', () {
        final ref = loadRef(g);
        final r = matcher.match(write(ref, seed: g.runes.first), frame, ref);
        expect(r.countOk, isTrue, reason: g);
        expect(r.orderErrors, isEmpty, reason: g);
        expect(r.directionErrors, isEmpty, reason: g);
        expect(r.strokeMatches.every((m) => m!.isMatch), isTrue, reason: g);
      });
    }

    test('가 with the vowel first is an order error', () {
      final r = matcher.match(write(ga, order: [1, 2, 0]), frame, ga);
      expect(r.orderErrors, isNotEmpty);
      expect(StrokeOrderMatcher.feedbackFor(r), contains('grading.order.sequence'));
    });

    test('ㅏ with its long stroke drawn upwards is a direction error', () {
      final r = matcher.match(write(a, reversed: {0}), frame, a);
      expect(r.directionErrors, [0]);
    });
  });

  group('stroke-matched completion', () {
    test('가 completes on its third stroke, not before', () {
      final all = write(ga);
      final e1 = CompletionEstimator.fromStrokes(all.sublist(0, 1), frame, ga);
      final e2 = CompletionEstimator.fromStrokes(all.sublist(0, 2), frame, ga);
      final e3 = CompletionEstimator.fromStrokes(all, frame, ga);
      expect(e1.completeness, Completeness.incomplete);
      expect(e1.expectedNextStroke, 1);
      expect(e2.completeness, Completeness.incomplete);
      expect(e3.completeness, Completeness.complete);
    });

    test('ㄱ and ㅏ complete when written whole', () {
      for (final ref in [giyeok, a]) {
        expect(CompletionEstimator.fromStrokes(write(ref), frame, ref).completeness, Completeness.complete,
            reason: ref.glyph);
      }
      expect(CompletionEstimator.fromStrokes(write(a).sublist(0, 1), frame, a).completeness, Completeness.incomplete);
    });
  });

  group('grading against Gowun Dodum', () {
    for (final g in ['ㄱ', 'ㅏ', '가']) {
      testWidgets('a correctly written $g is legible, in order, and complete', (tester) async {
        await tester.runAsync(() async {
          await loadGowun();
          final grader = HandwritingGrader();
          const style = TextStyle(fontFamily: gowun);
          final ref = loadRef(g);
          final strokes = write(ref, seed: 7);
          final result = await grader.grade(
            strokes: strokes,
            frame: frame,
            glyph: g,
            style: style,
            profile: StyleProfile.defaultFor('hang'),
            reference: ref,
          );
          expect(result.legible, isTrue, reason: '$g: ${result.scores}');
          expect(result.order, isNotNull);
          expect(result.order!.orderErrors, isEmpty);
          final estimate = await grader.estimate(
            strokes: strokes,
            frame: frame,
            glyph: g,
            style: style,
            script: 'hang',
            reference: ref,
          );
          expect(estimate.completeness, Completeness.complete);
        });
      });
    }

    testWidgets('ㅓ written for ㅏ is not legible', (tester) async {
      await tester.runAsync(() async {
        await loadGowun();
        final grader = HandwritingGrader();
        const style = TextStyle(fontFamily: gowun);
        final result = await grader.grade(
          strokes: write(loadRef('ㅓ')),
          frame: frame,
          glyph: 'ㅏ',
          style: style,
          confusables: const ['ㅓ', 'ㅑ'],
          profile: StyleProfile.defaultFor('hang'),
        );
        expect(result.legible, isFalse);
      });
    });
  });
}
