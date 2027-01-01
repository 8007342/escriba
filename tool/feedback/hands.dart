/// Ink of simulated hands for the measurement and the pictures of the
/// teacher's notes.
library;

import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/grading/word_cells.dart';
import 'package:flutter/painting.dart';

import '../../test/grading/variant_harness.dart';
import '../../test/grading/word_harness.dart';

List<List<P2>> pointsOf(List<GradingStroke> s) => [for (final l in s) [for (final p in l.points) P2(p.x, p.y)]];
List<GradingStroke> strokesOf(List<List<P2>> ink) {
  var t = 0;
  return [for (final l in ink) GradingStroke([for (final p in l) GPoint(p.x, p.y, tMicros: t += 8000)])];
}

/// A word from its [chars], letter by letter where they stand apart, each with
/// its own unevenness. [spoil] changes the ink of a letter in its own box;
/// [span] hears where each letter is along the line.
Future<List<GradingStroke>> letters(
  WordBench b,
  List<String> chars,
  int seed,
  bool joined, {
  List<List<P2>> Function(int, List<List<P2>>)? spoil,
  void Function(int, (double, double))? span,
}) async {
  final w = chars.join(), f = b.frameOf(w);
  final rtl = b.script == 'arab' || b.script == 'hebr';
  if (joined) {
    final ref = await b.renderer.renderWord(w, b.style);
    // Where the font puts each letter.
    final tp = TextPainter(text: TextSpan(text: w, style: b.style.copyWith(fontSize: 100)), textDirection: rtl ? TextDirection.rtl : TextDirection.ltr)..layout();
    for (var i = 0; i < chars.length; i++) {
      final boxes = tp.getBoxesForSelection(TextSelection(baseOffset: i, extentOffset: i + 1));
      if (boxes.isEmpty) continue;
      double x(double at) => f.box.centerX + (at - tp.width / 2) / 100 * f.unit * 0.92;
      span?.call(i, (x(boxes.first.left), x(boxes.first.right)));
    }
    return wordInk(ref, f, seed);
  }
  final r = math.Random(seed * 104729 + w.hashCode % 9973);
  double u(double a) => (r.nextDouble() * 2 - 1) * a;
  final out = <GradingStroke>[];
  var t = 0;
  if (b.info.cjk) {
    for (final (k, cell) in cellFrames(f, chars.length).indexed) {
      final ref = loadRef(chars[k], ScriptInfo.refSetsForGrading(b.script));
      final em = GradingFrame(box: GRect.fromLTWH(cell.box.centerX - f.unit / 2, f.baselineY - 0.88 * f.unit, f.unit, f.unit), baselineY: f.baselineY, unit: f.unit);
      final v = Variant('hand', natural(seed * 31 + k));
      final ink = ref != null
          ? strokesFromRef(ref, ref.isCellSpace ? cell : em, v)
          : strokesFromMask(await b.renderer.render(chars[k], b.style, cell), cell, v);
      if (ink.isEmpty) continue;
      for (final l in spoil?.call(k, pointsOf(ink)) ?? pointsOf(ink)) {
        out.add(GradingStroke([for (final p in l) GPoint(p.x, p.y, tMicros: t += 8000)]));
      }
    }
    return out;
  }
  final size = 0.95 + u(0.12), gap = (0.16 + r.nextDouble() * 0.18) * f.unit;
  var x = 0.0;
  for (final (k, c) in chars.indexed) {
    final box = harnessFrame();
    final ref = loadRef(c, b.info.refSets);
    final v = Variant('hand', natural(seed * 31 + k));
    var ink = pointsOf(ref != null ? strokesFromRef(ref, ref.isCellSpace ? box : emFrame(box), v) : strokesFromMask(await b.renderer.render(c, b.style, box), box, v));
    if (ink.isEmpty) continue;
    ink = spoil?.call(k, ink) ?? ink;
    final z = f.unit / box.unit * size * (1 + u(0.1));
    final all = Bounds.of(ink.expand((s) => s))!, width = all.width * z;
    final x0 = rtl ? x - width : x, lift = u(0.05) * f.unit;
    for (final s in ink) {
      out.add(GradingStroke([
        for (final p in s) GPoint(x0 + (p.x - all.minX) * z, f.baselineY + (p.y - box.baselineY) * z + lift, tMicros: t += 8000),
      ]));
    }
    final on = width + gap * (1 + u(0.35));
    x += rtl ? -on : on;
  }
  final all = Bounds.of([for (final s in out) for (final p in s.points) P2(p.x, p.y)])!;
  final dx = f.box.centerX - all.centerX;
  return [for (final s in out) GradingStroke([for (final p in s.points) GPoint(p.x + dx, p.y, tMicros: p.tMicros)])];
}
