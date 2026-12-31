/// Trains the letter net of the word judge on the writers of the templates.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:escriba/grading/elastic.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/latin_judge.dart';
import 'package:escriba/grading/latin_marks.dart';
import 'package:escriba/grading/letter_net.dart';

import 'print_words.dart';
import 'uji.dart';

const netLetters = "abcdefghijklmnopqrstuvwxyz${LatinJudge.dotless}ABCDEFGHIJKLMNOPQRSTUVWXYZ'-đßœæ${LetterNet.marked}${LetterNet.junk}";

double _normal(math.Random r) => math.sqrt(-2 * math.log(1 - r.nextDouble())) * math.cos(2 * math.pi * r.nextDouble());

/// [ink] as the same hand might write it another time, or in a word: leaning,
/// stretched, bent a little, with a tail to the next letter, and now and then
/// in another order.
List<List<P2>> _again(List<List<P2>> ink, math.Random r) {
  final b = Bounds.of(ink.expand((s) => s))!, m = math.max(math.max(b.width, b.height), 1e-6);
  final lean = 0.12 * _normal(r), turn = 0.06 * _normal(r), wide = math.exp(0.1 * _normal(r));
  final a = 0.025 * _normal(r), c = 0.025 * _normal(r), p1 = r.nextDouble() * 6.3, p2 = r.nextDouble() * 6.3, f = 3 + 4 * r.nextDouble();
  var out = [
    for (final s in ink)
      () {
        final dx = ink.length > 1 ? 0.025 * _normal(r) : 0.0, dy = ink.length > 1 ? 0.025 * _normal(r) : 0.0;
        return [
          for (final p in s)
            () {
              var x = (p.x - b.centerX) / m * wide, y = (p.y - b.centerY) / m;
              x += a * math.sin(f * y + p1) + dx - lean * y;
              y += c * math.sin(f * x + p2) + dy;
              return P2(x, y).rotate(turn);
            }(),
        ];
      }(),
  ];
  // The pen comes from the letter before, or runs on to the next.
  if (r.nextDouble() < 0.15 && out.last.length > 2) {
    final p = out.last.last;
    out.last = [...out.last, for (var t = 1; t <= 4; t++) P2(p.x + 0.07 * t, p.y + (0.1 * _normal(r) - 0.04) * t)];
  }
  if (r.nextDouble() < 0.15 && out.first.length > 2) {
    final p = out.first.first;
    out.first = [for (var t = 4; t >= 1; t--) P2(p.x - 0.07 * t, p.y + (0.1 * _normal(r) + 0.04) * t), ...out.first];
  }
  if (out.length > 1 && r.nextDouble() < 0.15) out = [...out]..shuffle(r);
  if (r.nextDouble() < 0.12) {
    final k = r.nextInt(out.length);
    out[k] = out[k].reversed.toList();
  }
  return out;
}

/// No letter: two of them, or a part of one.
List<List<P2>> _junk(List<List<List<P2>>> letters, math.Random r) {
  final a = letters[r.nextInt(letters.length)];
  if (r.nextInt(3) > 0) {
    final z = letters[r.nextInt(letters.length)], b = Bounds.of(a.expand((s) => s))!, c = Bounds.of(z.expand((s) => s))!;
    final part = r.nextBool() ? z : [z.first.sublist(0, math.max(2, z.first.length ~/ 2).clamp(1, z.first.length))];
    return [...a, for (final s in part) [for (final p in s) P2(p.x - c.minX + b.maxX + 0.3 + r.nextDouble(), p.y)]];
  }
  final s = a.first, n = s.length ~/ 3 + r.nextInt(math.max(1, s.length ~/ 3));
  return [if (r.nextBool()) s.sublist(0, math.max(1, n)) else s.sublist(math.min(n, s.length - 1))];
}

LetterNet train(Iterable<UjiSample> samples, {int hidden = 112, int epochs = 100, int seed = 1}) {
  final r = math.Random(seed), names = netLetters;
  final all = <(int, List<List<P2>>)>[];
  for (final s in [...samples, ...putTogether(samples), ...composed(samples)]) {
    var k = s.char.length == 1 ? names.indexOf(s.char) : -1;
    // One in four letters with a mark over them is enough to know them by.
    final m = markedLetter(s.char)?.mark;
    if (m != null && m != LatinMark.cedilla && m != LatinMark.comma && r.nextInt(4) == 0) k = names.indexOf(LetterNet.marked);
    if (k < 0) continue;
    all.add((k, s.strokes));
    if (s.char == 'i') {
      final split = splitMark(s.strokes);
      if (split != null) all.add((names.indexOf(LatinJudge.dotless), split.body));
    }
  }
  const inputs = LetterNet.inputs;
  final outputs = names.length;
  final w1 = Float64List(hidden * (inputs + 1)), w2 = Float64List(outputs * (hidden + 1));
  for (var i = 0; i < w1.length; i++) {
    w1[i] = _normal(r) * math.sqrt(1.5 / inputs);
  }
  for (var i = 0; i < w2.length; i++) {
    w2[i] = _normal(r) * 0.5 / math.sqrt(hidden);
  }
  final net = LetterNet(names, hidden, w1, w2);
  final g1 = Float64List(w1.length), g2 = Float64List(w2.length);
  final m1 = Float64List(w1.length), v1 = Float64List(w1.length), m2 = Float64List(w2.length), v2 = Float64List(w2.length);
  final h = Float64List(hidden), back = Float64List(hidden);
  final inks = [for (final (_, s) in all) s];
  var step = 0;
  const batch = 32;
  final junk = all.length ~/ 8, steps = epochs * (all.length + junk) ~/ batch;
  for (var e = 0; e < epochs; e++) {
    final order = [for (var i = 0; i < all.length + junk; i++) i]..shuffle(r);
    for (var at = 0; at + batch <= order.length; at += batch) {
      g1.fillRange(0, g1.length, 0);
      g2.fillRange(0, g2.length, 0);
      for (final i in order.sublist(at, at + batch)) {
        final (want, ink) = i < all.length ? (all[i].$1, _again(all[i].$2, r)) : (outputs - 1, _again(_junk(inks, r), r));
        final p = prepareElastic(ink);
        if (p == null) continue;
        final x = LetterNet.look(p, ink), out = net.read(x, h);
        final top = out.reduce(math.max);
        var sum = 0.0;
        for (var k = 0; k < outputs; k++) {
          sum += out[k] = math.exp(out[k] - top);
        }
        back.fillRange(0, hidden, 0);
        for (var k = 0; k < outputs; k++) {
          final d = out[k] / sum - (k == want ? 0.95 : 0) - 0.05 / outputs, row = k * (hidden + 1);
          g2[row] += d;
          for (var j = 0; j < hidden; j++) {
            g2[row + 1 + j] += d * h[j];
            back[j] += d * w2[row + 1 + j];
          }
        }
        for (var j = 0; j < hidden; j++) {
          final d = back[j] * (h[j] > 0 ? 1 : 0.05), row = j * (inputs + 1);
          g1[row] += d;
          for (var q = 0; q < inputs; q++) {
            g1[row + 1 + q] += d * x[q];
          }
        }
      }
      step++;
      final rate = 0.003 * 0.5 * (1 + math.cos(math.pi * step / steps));
      for (final (w, g, m, v) in [(w1, g1, m1, v1), (w2, g2, m2, v2)]) {
        final a = 1 - math.pow(0.9, step), c = 1 - math.pow(0.999, step);
        for (var i = 0; i < w.length; i++) {
          final d = g[i] / batch;
          m[i] = 0.9 * m[i] + 0.1 * d;
          v[i] = 0.999 * v[i] + 0.001 * d * d;
          w[i] -= rate * (m[i] / a / (math.sqrt(v[i] / c) + 1e-8) + 0.01 * w[i]);
        }
      }
    }
  }
  return net;
}
