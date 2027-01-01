/// Simulated hands writing whole words, for the word grader's tests.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/content/content.dart' hide Variant;
import 'package:escriba/grading/grading.dart';
import 'package:escriba/grading/word_cells.dart';
import 'package:escriba/grading/word_letters.dart' show withoutMarks;
import 'package:escriba/notebook/pages/practice_page.dart' show FitLine, arabicReach, slotFrame;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'variant_harness.dart';

/// A hand writing [ref] in [frame]: size, slant, tilt, uneven spacing, a
/// wandering baseline and a little tremor; one tap per dot.
List<GradingStroke> wordInk(WordReference ref, GradingFrame frame, int seed, {bool dots = true}) {
  final r = math.Random(seed * 7919 + 13);
  double u(double a) => (r.nextDouble() * 2 - 1) * a;
  final k = frame.unit / kWordEm;
  final sx = 0.92 + u(0.12), sy = 0.95 + u(0.12), sh = u(0.12), rot = u(0.03);
  final p1 = r.nextDouble() * 6.28, p2 = r.nextDouble() * 6.28, p3 = r.nextDouble() * 6.28;
  final a1 = 4 + u(2), a2 = 3 + u(1.5);
  var t = 0;
  GPoint w(P2 p) {
    var x = p.x - ref.centreX, y = p.y - ref.baselineY;
    x += a1 * math.sin(x / 34 + p1) + 0.8 * math.sin(y / 9 + p3);
    y += a2 * math.sin(x / 45 + p2) + 0.8 * math.sin(x / 8 + p3);
    x = x * sx - sh * y;
    y = y * sy + rot * x;
    return GPoint(frame.box.centerX + x * k, frame.baselineY + y * k, tMicros: t += 8000);
  }

  return [
    for (final l in ref.lines)
      if (pathLength(l) >= 4) GradingStroke([for (final p in l) w(p)]),
    if (dots)
      for (final d in ref.dots)
        for (var i = 0; i < d.count; i++)
          () {
            final off = d.count == 1 ? const P2(0, 0) : P2((i - (d.count - 1) / 2) * 7.0, d.count == 3 && i == 1 ? -5 : 0);
            final c = d.centre + off + P2(u(3), u(3));
            return GradingStroke([w(c), w(c + const P2(1.5, 1)), w(c + const P2(2.5, 2.5))]);
          }(),
  ];
}

/// [strokes] without lifting the pen where they touch (closer than [reach]):
/// the hand goes back over its ink to branch.
List<GradingStroke> joinUp(List<GradingStroke> strokes, double reach) {
  double left(GradingStroke s) => s.points.map((p) => p.x).reduce(math.min);
  final rest = [...strokes]..sort((a, b) => left(a).compareTo(left(b)));
  final out = <GradingStroke>[];
  while (rest.isNotEmpty) {
    final path = [...rest.removeAt(0).points];
    while (true) {
      (int, int, int)? touch;
      var near = reach * reach;
      for (final (i, s) in rest.indexed) {
        for (final (j, p) in s.points.indexed) {
          for (var k = path.length - 1; k >= 0; k--) {
            final dx = p.x - path[k].x, dy = p.y - path[k].y;
            if (dx * dx + dy * dy < near) {
              near = dx * dx + dy * dy;
              touch = (i, j, k);
            }
          }
        }
      }
      if (touch == null) break;
      final (i, j, k) = touch;
      final line = rest.removeAt(i).points;
      path.addAll(path.sublist(k).reversed.toList());
      if (line.length - 1 - j < j) {
        path
          ..addAll(line.sublist(j))
          ..addAll(line.reversed);
      } else {
        path
          ..addAll(line.sublist(0, j + 1).reversed)
          ..addAll(line);
      }
    }
    var t = 0;
    out.add(GradingStroke([for (final p in path) GPoint(p.x, p.y, tMicros: t += 8000)]));
  }
  return out;
}

/// The practice slot, model font and grader of a script's words.
class WordBench {
  WordBench(this.catalog, this.script, {this.family, this.hand});

  static Future<Catalog> loadCatalog() => Catalog.load((f) => File('assets/content/$f').readAsString());

  final Catalog catalog;
  final String script;

  /// Another hand of the script: its font and its style key.
  final String? family, hand;
  final renderer = ReferenceMaskRenderer();

  late final info = ScriptInfo.of(script);
  late final style = TextStyle(fontFamily: family ?? (script.startsWith('latn-') ? info.trackStyle : info.styles.first).fontFamily, height: 1.0);
  late final grader = WordGrader(renderer: renderer, references: (t, g) async => loadRef(g, ScriptInfo.refSetsForGrading(t)),
      lookalikes: LookalikeIndex(catalog).of,
      alphabet: LookalikeIndex(catalog).alphabetOf,
      neural: LocalNeuralRecognizer(
        readString: (p) => File(p).readAsString(),
        readBytes: (p) => File(p).readAsBytes(),
      ));
  late final words = [for (final w in wordEntriesFor(catalog, script, learningItemsFor(catalog, script))) w.text];
  late final letters = [
    for (final l in learningItemsFor(catalog, script))
      if (catalog.item(l.id)!.glyph.runes.length == 1 && (hand == null || catalog.item(l.id)!.glyph == catalog.item(l.id)!.glyph.toLowerCase())) catalog.item(l.id)!.glyph,
  ];

  /// The frame of the practice page at the desktop writing size.
  GradingFrame frameOf(String w) {
    final rtl = script == 'arab' || script == 'hebr';
    final ems = FitLine.widthOf(w, style.copyWith(fontSize: 100), rtl ? TextDirection.rtl : TextDirection.ltr) / 100;
    return gradingFrame(
      slotFrame(const Size(640, 200), square: info.cjk, reach: arabicReach(w), chars: w.runes.length, ems: ems, maxSide: 141.7),
    );
  }

  Future<List<GradingStroke>> write(String w, int seed, {bool dots = true}) async {
    final f = frameOf(w);
    if (!info.cjk) return wordInk(await renderer.renderWord(w, style), f, seed, dots: dots);
    final chars = [for (final r in w.runes) String.fromCharCode(r)];
    final out = <GradingStroke>[];
    for (final (k, cell) in cellFrames(f, chars.length).indexed) {
      final v = Variant('hand', natural(seed * 10 + k));
      final ref = loadRef(chars[k], ScriptInfo.refSetsForGrading(script));
      final em = GradingFrame(
        box: GRect.fromLTWH(cell.box.centerX - f.unit / 2, f.baselineY - 0.88 * f.unit, f.unit, f.unit),
        baselineY: f.baselineY,
        unit: f.unit,
      );
      out.addAll(ref != null
          ? strokesFromRef(ref, em, v)
          : strokesFromMask(await renderer.render(chars[k], style, cell), cell, v));
    }
    return out;
  }

  /// [w] as people really write letters that do not join: one at a time,
  /// each with its own size, height, slant and tremor, and gaps between them
  /// that owe nothing to the font. [spread] scales the unevenness.
  Future<List<GradingStroke>> writeApart(String w, int seed, {double spread = 1}) async {
    final f = frameOf(w);
    final r = math.Random(seed * 104729 + w.hashCode % 9973);
    double u(double a) => (r.nextDouble() * 2 - 1) * a * spread;
    final rtl = script == 'arab' || script == 'hebr';
    final chars = [for (final c in w.runes) String.fromCharCode(c)];
    // A letter's own box, as on its card, scaled to the word's letters.
    final size = 0.95 + u(0.12);
    final gap = (0.16 + r.nextDouble() * 0.18 * spread) * f.unit;
    var x = 0.0, t = 0;
    final out = <GradingStroke>[];
    for (final (k, c) in chars.indexed) {
      final box = harnessFrame();
      // With the pen strokes a person makes, where the app has them for this
      // hand: a traced macron falls apart into dots.
      final ref = hand == null && script.startsWith('latn') ? loadRef(c, info.refSets) : null;
      final v = Variant('hand', natural(seed * 31 + k));
      final ink = ref != null ? strokesFromRef(ref, emFrame(box), v) : strokesFromMask(await renderer.render(c, style, box), box, v);
      if (ink.isEmpty) continue;
      final z = f.unit / box.unit * size * (1 + u(0.1));
      final b = Bounds.of([for (final s in ink) for (final p in s.points) P2(p.x, p.y)])!;
      final width = b.width * z;
      final x0 = rtl ? x - width : x, lift = u(0.05) * f.unit;
      for (final s in ink) {
        out.add(GradingStroke([
          for (final p in s.points)
            GPoint(x0 + (p.x - b.minX) * z, f.baselineY + (p.y - box.baselineY) * z + lift, tMicros: t += 8000),
        ]));
      }
      final step = width + gap * (1 + u(0.35));
      x += rtl ? -step : step;
    }
    // Centred in the slot.
    final all = Bounds.of([for (final s in out) for (final p in s.points) P2(p.x, p.y)])!;
    final dx = f.box.centerX - all.centerX;
    return [
      for (final s in out) GradingStroke([for (final p in s.points) GPoint(p.x + dx, p.y, tMicros: p.tMicros)]),
    ];
  }

  Future<Assessment> grade(List<GradingStroke> ink, String written, String target) => grader.grade(
      strokes: ink, frame: frameOf(written), word: target, style: style, styleKey: hand, script: info.gradingKey, track: script);

  Future<CompletionEstimate> estimate(List<GradingStroke> ink, String word) => grader.estimate(
      strokes: ink, frame: frameOf(word), word: word, style: style, styleKey: hand, script: info.gradingKey, track: script);
}

/// Correct words pass and wrong ones fail, over the app's own word list,
/// font and frames of [script]: at least [accept] of the words written by
/// natural hands, at most [wrong] of those one letter off. About [sample]
/// words of the list are written.
void testWords(String script, {required double accept, required double wrong, String? family, String? hand, int sample = 24}) {
  testWidgets('${hand ?? script} words: natural hands pass, a wrong letter fails', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final b = WordBench(catalog, script, family: family, hand: hand);
      final step = math.max(1, b.words.length ~/ sample);
      var ok = 0, n = 0, complete = 0, bad = 0, m = 0;
      final rejected = <String>[];
      for (var i = 0; i < b.words.length; i += step) {
        final w = b.words[i];
        for (var seed = 0; seed < 3; seed++) {
          final ink = await b.write(w, seed);
          n++;
          if ((await b.grade(ink, w, w)).legible) {
            ok++;
          } else {
            rejected.add(w);
          }
          if ((await b.estimate(ink, w)).completeness == Completeness.complete) complete++;
        }
        final ink = await b.write(w, 0);
        final r = math.Random(i);
        for (var q = 0; q < 4; q++) {
          final cs = [for (final c in w.runes) String.fromCharCode(c)];
          final at = r.nextInt(cs.length);
          q == 0 && cs.length > 1 ? cs.removeAt(at) : cs[at] = b.letters[r.nextInt(b.letters.length)];
          final other = cs.join();
          if (other == w) continue;
          m++;
          if ((await b.grade(ink, w, other)).legible) bad++;
        }
      }
      // ignore: avoid_print
      print('${hand ?? script}: $rejected correct accepted $ok/$n, complete $complete/$n, one letter off accepted $bad/$m');
      expect(ok / n, greaterThanOrEqualTo(accept), reason: 'rejected $rejected');
      expect(bad / m, lessThanOrEqualTo(wrong), reason: 'words one letter off accepted');
      if (script != 'deva') expect(complete / n, greaterThanOrEqualTo(0.9), reason: 'seen as complete');
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}


/// Words written one letter at a time by uneven hands ([WordBench.writeApart]):
/// the way real words are written in scripts whose letters do not join. About
/// [sample] words of the list are written.
void testWordsApart(String script, {required double accept, required double wrong, String? family, String? hand, int sample = 30}) {
  testWidgets('${hand ?? script} words: letters of uneven size and spacing pass', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final b = WordBench(await WordBench.loadCatalog(), script, family: family, hand: hand);
      final letters = [for (final l in b.letters) if (withoutMarks(l) == l) l];
      final step = math.max(1, b.words.length ~/ sample);
      var ok = 0, n = 0, bad = 0, m = 0;
      final never = <String>[];
      for (var i = 0; i < b.words.length; i += step) {
        final w = b.words[i];
        var won = 0;
        for (var seed = 0; seed < 3; seed++) {
          if ((await b.grade(await b.writeApart(w, seed), w, w)).legible) won++;
        }
        n += 3;
        ok += won;
        // A learner who writes it right again and again must get through.
        if (won == 0) never.add(w);
        final r = math.Random(i);
        final ink = await b.writeApart(w, 0);
        for (var q = 0; q < 3; q++) {
          final cs = [for (final c in w.runes) String.fromCharCode(c)];
          final at = r.nextInt(cs.length);
          q == 0 && cs.length > 1 ? cs.removeAt(at) : cs[at] = letters[r.nextInt(letters.length)];
          if (withoutMarks(cs.join()) == withoutMarks(w)) continue;
          m++;
          if ((await b.grade(ink, w, cs.join())).legible) bad++;
        }
      }
      // ignore: avoid_print
      print('${hand ?? script} apart: accepted $ok/$n, one letter off accepted $bad/$m, never $never');
      expect(never, isEmpty);
      expect(ok / n, greaterThanOrEqualTo(accept));
      expect(bad / m, lessThanOrEqualTo(wrong));
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
