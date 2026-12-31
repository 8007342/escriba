import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/uji/uji.dart';
import '../helpers.dart';
import 'real_ink.dart';
import 'variant_harness.dart';

/// How Latin letters are judged, on real people's letters. The only place a
/// change to it may be judged by (openspec `nf-latin-letters` D2, D3).
void main() {
  final plain = 'abcdefghijklmnopqrstuvwxyz'.split('');
  final french = [...plain, ...'àâçéèêëîïôùûü'.split('')];
  final all = heldOut();
  final letters = [for (final s in all) if (plain.contains(s.char)) s];
  final judge = realJudge();

  testWidgets('held-out writers, a to z: before and now', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final frame = harnessFrame();
      final renderer = ReferenceMaskRenderer(maxEntries: 500);
      final masks = {for (final l in plain) l: await renderer.render(l, const TextStyle(fontFamily: 'NotoSans'), frame)};
      const pipeline = GradingPipeline();
      final before = InkRates('before: stage 0, Noto Sans'), now = InkRates('now: elastic, 40 other writers');
      final times = <int>[];
      for (final s in letters) {
        final ink = inFrame(s, frame);
        for (final (at, asked) in plain.indexed) {
          final near = [for (final l in plain) if (l != asked) l]
            ..sort((a, b) => (plain.indexOf(a) - at).abs().compareTo((plain.indexOf(b) - at).abs()));
          Assessment grade([LatinJudge? latin]) => pipeline.run(
            strokes: ink,
            frame: frame,
            target: masks[asked]!,
            competitors: [for (final l in near.take(24)) masks[l]!],
            profile: StyleProfile.defaultFor('latn'),
            latin: latin,
          );
          final old = grade();
          before.add(s.char, asked, old.legible);
          final clock = Stopwatch()..start();
          final verdict = judge.judge(s.strokes, asked, competitors: near)!;
          times.add(clock.elapsedMicroseconds);
          final right = verdict.right || GradingPipeline.copiesModel(old);
          now.add(s.char, asked, right);
          if (s.char == asked) expect(grade(judge).legible, right);
        }
      }
      times.sort();
      final median = times[times.length ~/ 2] / 1000, slow = times[times.length * 99 ~/ 100] / 1000;
      // ignore: avoid_print
      print('$before\n$now\nper verdict: median ${median.toStringAsFixed(1)} ms, 99% under ${slow.toStringAsFixed(1)} ms');
      expect(now.rejectedShare, lessThanOrEqualTo(0.06));
      expect(now.acceptedShare, lessThanOrEqualTo(0.01));
      for (final l in plain) {
        expect(now.shareOf(l), lessThanOrEqualTo(0.2), reason: l);
      }
      expect(median, lessThanOrEqualTo(20));
    });
  }, timeout: const Timeout(Duration(minutes: 10)));

  test('strokes in another order or direction are still the letter', () {
    final r = math.Random(7);
    final rates = InkRates('strokes shuffled and turned round');
    for (final s in letters) {
      final ink = [for (final l in s.strokes) r.nextBool() ? l.reversed.toList() : l]..shuffle(r);
      for (final asked in plain) {
        rates.add(s.char, asked, judge.judge(ink, asked)!.right);
      }
    }
    // ignore: avoid_print
    print(rates);
    expect(rates.rejectedShare, lessThanOrEqualTo(0.1));
    expect(rates.acceptedShare, lessThanOrEqualTo(0.015));
  });

  test('letters with a mark, among all the letters of French and Spanish', () {
    final track = {...french, ...'áíóúñ'.split('')};
    final real = InkRates('á é í ó ú ü ñ as written'), made = InkRates('à è â ê ç ... put together from their ink');
    final bare = InkRates('bare letters where marked ones exist');
    void run(InkRates rates, Iterable<UjiSample> samples, [Set<String>? ask]) {
      for (final s in samples) {
        if (!judge.knows(s.char)) continue;
        for (final asked in ask ?? track) {
          final v = judge.judge(s.strokes, asked, competitors: track);
          if (v != null) rates.add(s.char, asked, v.right);
        }
      }
    }

    run(real, all.where((s) => 'áéíóúüñ'.contains(s.char)));
    run(made, putTogether(all));
    for (final s in letters) {
      run(bare, [s], {s.char, ...track.where((l) => !plain.contains(l))});
    }
    // ignore: avoid_print
    print('$real\n$made\n$bare');
    expect(real.rejectedShare, lessThanOrEqualTo(0.12));
    expect(made.rejectedShare, lessThanOrEqualTo(0.12));
    expect(bare.rejectedShare, lessThanOrEqualTo(0.07));
    for (final r in [real, made, bare]) {
      // The bar of the letters a to z is 1%; two thirds of these marks are ours.
      expect(r.acceptedShare, lessThanOrEqualTo(0.015), reason: r.name);
    }
  });

  test('scribbles and unfinished letters', () {
    final r = math.Random(3);
    var scribbles = 0, taken = 0;
    for (var i = 0; i < 300; i++) {
      // A pen wandering about, then hatching.
      final ink = [
        for (var k = 0; k <= i % 3; k++)
          if (i.isEven)
            [for (var p = 0; p < 12; p++) P2(r.nextDouble() * 10, r.nextDouble() * 10)]
          else
            [for (var p = 0; p < 10; p++) P2(p.isEven ? 0 : 8 + r.nextDouble() * 2, p * 1.1 + r.nextDouble())],
      ];
      for (final l in plain) {
        scribbles++;
        if (judge.judge(ink, l)!.right) taken++;
      }
    }
    var parts = 0, passed = 0;
    final which = <String, int>{};
    for (final s in letters.where((s) => s.strokes.length > 1)) {
      parts++;
      if (judge.judge(s.strokes.sublist(0, s.strokes.length - 1), s.char)!.right) {
        passed++;
        which[s.char] = (which[s.char] ?? 0) + 1;
      }
    }
    // ignore: avoid_print
    print('scribbles accepted ${(100 * taken / scribbles).toStringAsFixed(2)}% (n=$scribbles); '
        'the last stroke missing, accepted $passed of $parts $which');
    expect(taken / scribbles, lessThanOrEqualTo(0.005));
  });
}
