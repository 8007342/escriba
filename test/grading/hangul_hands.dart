/// Simulated hands writing Hangul from their own drawings, not from the strokes
/// or the font the grader knows: letters of other proportions, written in fewer
/// strokes, standing where each hand puts them. Pure Dart.
library;

import 'dart:math' as math;

import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/hangul.dart';
import 'package:escriba/grading/input.dart';
import 'package:escriba/grading/word_cells.dart';

typedef Lines = List<List<P2>>;

Lines _p(String s) => [for (final l in s.split('/')) [for (final p in l.split(' ')) P2(double.parse(p.split(',')[0]), double.parse(p.split(',')[1]))]];

/// Each in its box of 1, as school and quick hands write it.
const _drawn = {
  'ㄱ': ['0,0 1,.02 .95,.5 .85,1', '0,.05 .9,0 .95,.35 .6,1'],
  'ㄴ': ['0,0 .03,.9 .2,1 1,.95', '.05,0 0,1 1,1'],
  'ㄷ': ['0,.02 1,0/.05,0 .03,.95 1,1', '0,0 .9,0/0,0 0,.8 .15,1 1,.95'],
  'ㄹ': ['0,0 1,0 .97,.45 .03,.5 0,1 1,.97', '0,0 .95,.02 1,.5/0,.5 1,.5/.02,.5 0,1 1,1'],
  'ㅁ': ['0,0 .03,1/0,.03 1,0 .97,1/.03,.97 1,1', '0,0 0,1 1,1/0,0 1,0 1,1'],
  'ㅂ': ['0,0 .03,1/1,0 .97,1/.02,.5 .98,.48/.03,1 .97,.98', '0,.05 0,1 1,1 1,0/0,.45 1,.5'],
  'ㅅ': ['.5,0 .35,.5 0,1/.42,.4 1,1', '.45,0 .4,.4 0,.95/.4,.35 .65,.7 1,1'],
  'ㅈ': ['0,0 1,0/.5,0 .35,.55 0,1/.42,.45 1,1', '0,.03 .9,0 .5,.55 0,1/.5,.5 1,1'],
  'ㅊ': ['.3,0 .65,.05/0,.25 1,.23/.5,.25 .35,.65 0,1/.42,.55 1,1', '.5,0 .52,.17/0,.28 .95,.25 .5,.65 0,1/.5,.6 1,1'],
  'ㅋ': ['0,0 1,.02 .95,.5 .85,1/0,.48 .97,.45', '0,.05 .9,0 .95,.35 .6,1/.05,.5 .9,.4'],
  'ㅌ': ['0,0 1,0/0,.48 .9,.47/.03,0 .02,1 1,.98', '0,0 1,0/.05,.3 1,.3/.05,.3 .03,1 1,1/.05,.65 .9,.63'],
  'ㅍ': ['0,0 1,0/.3,0 .33,1/.7,0 .67,1/0,1 1,1', '.03,.03 .97,0/.3,.05 .38,.95/.72,.03 .65,.97/0,1 1,.97'],
  'ㅡ': ['0,.5 1,.5', '0,.6 .5,.5 1,.45'],
  'ㅣ': ['.5,0 .5,1', '.45,0 .5,1'],
};
Lines _ring(double x, double y, double rx, double ry, double from) => [
  [for (var k = 0; k <= 22; k++) P2(x - rx * math.sin(from + 2 * math.pi * k / 21), y - ry * math.cos(from + 2 * math.pi * k / 21))],
];

Lines _into(Lines l, double x0, double y0, double x1, double y1) => [for (final s in l) [for (final p in s) P2(x0 + p.x * (x1 - x0), y0 + p.y * (y1 - y0))]];

/// Letters one stroke apart, or the same strokes turned.
const kHangulAlike = ['ㄱㅋ', 'ㄴㄷ', 'ㄷㅌ', 'ㄷㄹ', 'ㅁㅂ', 'ㅁㅇ', 'ㅂㅍ', 'ㅅㅈ', 'ㅈㅊ', 'ㅇㅎ', 'ㄱㄴ', 'ㄱㄲ', 'ㅅㅆ', 'ㅏㅑ', 'ㅓㅕ', 'ㅗㅛ', 'ㅜㅠ', 'ㅏㅓ', 'ㅗㅜ', 'ㅐㅔ', 'ㅏㅐ', 'ㅓㅔ', 'ㅣㅏ', 'ㅣㅓ', 'ㅡㅗ', 'ㅡㅜ'];

/// [word] with one letter changed into one it is easily taken for, and which
/// into which.
List<(String, String)> hangulSlips(String word) {
  final chars = word.split(''), out = <(String, String)>[];
  for (final (n, c) in chars.indexed) {
    final l = hangulLetters(c);
    if (l == null) continue;
    for (final (at, was) in l.indexed) {
      final set = l.length == 1 ? (kHangulMiddle.contains(was) ? kHangulMiddle : kHangulFirst) : const [kHangulFirst, kHangulMiddle, kHangulLast][at];
      for (final pair in kHangulAlike) {
        final k = was == '' ? -1 : pair.indexOf(was);
        if (k < 0 || !set.contains(pair[1 - k])) continue;
        out.add((([...chars]..[n] = hangulOf([...l]..[at] = pair[1 - k])).join(), '$was${pair[1 - k]}'));
      }
    }
  }
  return out;
}

/// [word] in [frame] by the hand [seed], each syllable in its cell.
List<GradingStroke> hangulWord(String word, GradingFrame frame, int seed, {double wild = .5}) {
  final chars = word.split(''), out = <GradingStroke>[];
  var t = 0;
  for (final (k, cell) in cellFrames(frame, chars.length).indexed) {
    final r = math.Random(seed * 31 + k), u = frame.unit;
    double v(double a) => (r.nextDouble() * 2 - 1) * a;
    final sx = .84 * (1 + v(.12)), sy = .84 * (1 + v(.12)), lean = v(.1), turn = v(.05), a = r.nextDouble() * 6.28, b = r.nextDouble() * 6.28;
    final x0 = cell.box.centerX + v(.04) * u, y0 = cell.baselineY - .38 * u + v(.04) * u;
    for (final l in hangulBy(chars[k], seed * 31 + k, wild: wild)) {
      out.add(GradingStroke([
        for (final p in resample(l, math.max(3, (pathLength(l) / .03).round())))
          () {
            final x = (p.x - .5) * sx, y = (p.y - .5) * sy;
            return GPoint(x0 + (x - lean * y - turn * y + .012 * math.sin(p.y * 13 + a)) * u, y0 + (y + turn * x + .012 * math.sin(p.x * 13 + b)) * u, tMicros: t += 8000);
          }(),
      ]));
    }
  }
  return out;
}

/// [char] by a hand of its own ([seed]), in a box of 1; [wild] 0 to 1 is how far
/// it goes from the book.
Lines hangulBy(String char, int seed, {double wild = .5}) {
  final r = math.Random(seed * 6151 + 7), way = r.nextInt(2);
  double u(double a) => (r.nextDouble() * 2 - 1) * a * wild * 2;
  Lines consonant(String c) {
    const two = {'ㄲ': 'ㄱㄱ', 'ㄸ': 'ㄷㄷ', 'ㅃ': 'ㅂㅂ', 'ㅆ': 'ㅅㅅ', 'ㅉ': 'ㅈㅈ', 'ㄳ': 'ㄱㅅ', 'ㄵ': 'ㄴㅈ', 'ㄶ': 'ㄴㅎ', 'ㄺ': 'ㄹㄱ', 'ㄻ': 'ㄹㅁ', 'ㄼ': 'ㄹㅂ', 'ㄽ': 'ㄹㅅ', 'ㄾ': 'ㄹㅌ', 'ㄿ': 'ㄹㅍ', 'ㅀ': 'ㄹㅎ', 'ㅄ': 'ㅂㅅ'};
    if (two[c] case final t?) return [..._into(consonant(t[0]), 0, 0, .44 + u(.03), 1), ..._into(consonant(t[1]), .56 + u(.03), 0, 1, 1)];
    if (c == 'ㅇ') return _ring(.5, .5, .5, .5, u(.5));
    if (c == 'ㅎ') return [..._p(way == 0 ? '.32,0 .68,.04' : '.48,0 .52,.13'), ..._p('0,.25 1,.22'), ..._ring(.5, .68, .36 + u(.06), .32, u(.5))];
    return _p(_drawn[c]![way]);
  }

  // A tick: where it leaves its bar, and how long it is.
  double at() => .48 + u(.07);
  double long() => .3 * (1 + u(.3));
  Lines upright(String v, double x0, double x1) {
    final bars = switch (v) { 'ㅐ' || 'ㅔ' || 'ㅒ' || 'ㅖ' => 2, _ => 1 }, w = x1 - x0, lean = u(.015);
    final a = at(), gap = .17 + u(.03), l = math.min(long(), bars == 2 ? .22 : .32);
    List<P2> bar(double x, [double top = 0]) => [P2(x, top), P2(x + lean, 1)];
    List<P2> tick(double x, double y, double d) => [P2(x, y), P2(x + d, y + u(.02))];
    final two = 'ㅑㅒㅕㅖ'.contains(v), ys = two ? [a - gap / 1.3, a + gap / 1.3] : [a];
    if (v == 'ㅣ') return [bar(x0 + w * .7)];
    if ('ㅏㅑ'.contains(v)) return [bar(x0 + w * .25), for (final y in ys) tick(x0 + w * .25, y, l)];
    if ('ㅓㅕ'.contains(v)) return [for (final y in ys) tick(x1 - l, y, l), bar(x1)];
    if ('ㅐㅒ'.contains(v)) return [bar(x0, .05), for (final y in ys) tick(x0, y, w * .9), bar(x0 + w * .9)];
    return [for (final y in ys) tick(x0 + w * .55 - l, y, l), bar(x0 + w * .55, .05), bar(x1)];
  }

  Lines flat(String v, double y0, double y1, double x0, double x1) {
    final w = x1 - x0, h = y1 - y0, mid = x0 + w * (.5 + u(.06)), g = w * (.17 + u(.03)), t = u(.02);
    final xs = 'ㅛㅠ'.contains(v) ? [mid - g, mid + g] : [mid], up = 'ㅗㅛ'.contains(v), y = up ? y1 : y0;
    final bar = [P2(x0, y + t), P2(x1, y - t)];
    if (v == 'ㅡ') return [[P2(x0, (y0 + y1) / 2 + t), P2(x1, (y0 + y1) / 2 - t)]];
    final ticks = [for (final x in xs) up ? [P2(x, y0 + h * .05), P2(x + u(.02), y)] : [P2(x, y), P2(x + u(.03), y1)]];
    return up ? [...ticks, bar] : [bar, ...ticks];
  }

  final l = hangulLetters(char)!;
  if (l.length == 1) {
    final c = l.single;
    if (kHangulMiddle.contains(c)) return _vowel(c, upright, flat, 0, 1, 'ㅗㅛㅜㅠㅡ'.contains(c) ? .1 : .5, .9, u);
    return consonant(c);
  }
  final [first, middle, last] = l;
  final foot = last == '' ? 1.0 : .6 + u(.04);
  final stands = 'ㅏㅐㅑㅒㅓㅔㅕㅖㅣ'.contains(middle), lies = 'ㅗㅛㅜㅠㅡ'.contains(middle);
  final out = <List<P2>>[];
  final (fx0, fy0, fx1, fy1) = stands ? (0.0, .1, .5, .8) : lies ? (.2, 0.0, .8, .48) : (.03, 0.0, .6, .46);
  out.addAll(_into(consonant(first), fx0 + u(.04), (fy0 + u(.04)) * foot, fx1 + u(.05), (fy1 + u(.06)) * foot));
  final v = _vowel(middle, upright, flat, lies || stands ? .6 : 0, 1, .56, lies && middle == 'ㅡ' ? 1 : .96, u);
  out.addAll([for (final s in v) [for (final p in s) P2(p.x, p.y * foot)]]);
  if (last != '') out.addAll(_into(consonant(last), .15 + u(.06), .7 + u(.03), .88 + u(.06), 1 + u(.04)));
  return out;
}

Lines _vowel(String v, Lines Function(String, double, double) upright, Lines Function(String, double, double, double, double) flat, double x0, double x1, double y0, double y1, double Function(double) u) {
  const both = {'ㅘ': 'ㅗㅏ', 'ㅙ': 'ㅗㅐ', 'ㅚ': 'ㅗㅣ', 'ㅝ': 'ㅜㅓ', 'ㅞ': 'ㅜㅔ', 'ㅟ': 'ㅜㅣ', 'ㅢ': 'ㅡㅣ'};
  if (both[v] case final b?) return [...flat(b[0], y0 + .02, .84, 0, .62), ...upright(b[1], .7, 1)];
  return 'ㅗㅛㅜㅠㅡ'.contains(v) ? flat(v, y0 + u(.03), y1, 0, 1) : upright(v, x0, x1);
}
