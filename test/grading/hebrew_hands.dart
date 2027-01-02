/// Simulated hands writing Hebrew block letters from their own drawings, not
/// from the strokes or the font the grader knows. Pure Dart.
library;

import 'dart:math' as math;

import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/input.dart';


/// 0 is the top line and 1 the line the letters stand on, as school and quick
/// hands write them.
const _drawn = {
  'א': ['0,0 .8,1/.8,0 .75,.3 .5,.55/.25,.35 .05,.6 0,1', '.05,.05 .85,.97/.75,0 .7,.35 .48,.5/.3,.35 .1,.55 .08,1'],
  'ב': ['0,0 .6,0 .7,.12 .7,1/0,1 .9,1', '.05,0 .55,.03 .7,.2 .68,.97/.9,1 0,.97'],
  'ג': ['.05,0 .35,.03 .4,.6 .5,1/.41,.65 0,1', '.1,0 .35,.1 .42,.97/.38,.7 .2,.8 .03,1'],
  'ד': ['0,0 .85,0/.68,0 .68,1', '0,.03 .8,0/.65,.02 .62,.97'],
  'ה': ['0,0 .7,0 .75,.15 .75,1/.08,.4 .08,1', '0,.02 .68,0 .72,.97/.1,.42 .05,1'],
  'ו': ['0,0 .15,0 .2,.1 .2,1', '0,.06 .18,0 .17,.97'],
  'ז': ['0,0 .42,0/.2,0 .25,1', '0,.06 .42,0/.25,.03 .15,.5 .2,1'],
  'ח': ['0,0 .7,0 .75,.12 .75,1/.08,0 .08,1', '0,1 .03,.02 .7,0 .72,1'],
  'ט': ['.1,0 0,.2 .05,.85 .2,1 .6,1 .75,.8 .72,.2 .55,.02 .38,.2', '0,0 .02,.8 .2,1 .6,.97 .78,.7 .75,.15 .6,0 .4,.15'],
  'י': ['0,0 .15,0 .18,.08 .17,.42', '.02,0 .17,.05 .15,.4'],
  'ך': ['0,0 .6,0 .7,.1 .7,1.38', '0,.02 .65,0 .66,1.32'],
  'כ': ['0,0 .4,0 .65,.25 .65,.75 .4,1 0,1', '.05,0 .45,.05 .65,.4 .55,.85 .35,1 0,.97'],
  'ל': ['.05,-.4 .05,0 .6,0 .55,.5 .3,1', '0,-.38 .03,.02 .62,.05 .55,.45 .25,1'],
  'ם': ['0,0 .7,0 .7,1 0,1 0,0', '0,0 0,1 .72,1/0,0 .7,0 .72,1'],
  'מ': ['0,.05 .2,.25/.1,1 .2,.25 .45,0 .75,.2 .78,1 .4,1', '0,0 .18,.3/.05,.97 .2,.25 .5,.02 .75,.25 .75,.97 .35,1'],
  'ן': ['0,0 .15,0 .2,.1 .2,1.4', '0,.05 .18,0 .17,1.35'],
  'נ': ['.1,0 .35,.02 .42,.1 .42,1 0,1', '.12,0 .4,.08 .42,.97 .02,1'],
  'ס': ['.05,0 .6,0 .78,.35 .65,.85 .4,1 .12,.85 0,.4 .1,.02', '.3,0 .08,.2 .03,.6 .25,.98 .55,.97 .78,.55 .62,.08 .28,0'],
  'ע': ['0,0 .3,.85/.75,0 .7,.5 .5,.9 0,1.05', '.03,0 .32,.8/.78,.02 .7,.55 .4,.9 0,1'],
  'ף': ['.3,.52 .06,.45 .05,.1 .3,0 .6,.05 .72,.3 .72,1.4', '.28,.5 .03,.48 .05,.03 .6,0 .7,.15 .68,1.35'],
  'פ': ['.3,.55 .08,.45 .08,.1 .35,0 .65,.1 .75,.4 .7,.85 .45,1 0,1', '.3,.5 .05,.5 .05,.05 .6,0 .72,.2 .7,.9 .5,1 0,.98'],
  'ץ': ['.78,0 .72,.3 .42,.5/0,0 .42,.5 .42,1.4', '.7,0 .68,.3 .4,.48/.03,0 .4,.55 .38,1.35'],
  'צ': ['.75,0 .7,.3 .42,.5/.05,0 .75,.95 .7,1 0,1', '.72,.02 .68,.3 .4,.45/0,0 .72,.97 0,1'],
  'ק': ['0,0 .7,0 .75,.2 .5,.85/.06,.4 .06,1.35', '0,.02 .65,0 .72,.25 .5,.9/.08,.38 .04,1.3'],
  'ר': ['0,0 .5,0 .68,.2 .7,1', '0,.03 .45,0 .62,.18 .64,.97'],
  'ש': ['0,0 .02,.5 .2,.95 .5,1 .8,.85 .9,.4 .9,0/.45,0 .42,.4 .1,.8', '.02,0 .05,.9 .3,1 .7,.97 .88,.6 .9,0/.45,0 .4,.45 .08,.7'],
  'ת': ['0,0 .7,0 .8,.12 .8,1/.15,0 .15,.8 0,1', '.02,.02 .72,0 .78,.97/.18,.02 .17,.85 0,.97'],
};

/// Letters easily taken for one another, each way.
const kHebrewAlike = ['דר', 'הח', 'חת', 'הת', 'וז', 'ון', 'וי', 'זן', 'בכ', 'םס', 'גנ', 'רך', 'דך', 'טמ', 'עצ', 'כפ', 'בפ'];

/// [word] by the hand of [seed]; [wild] is how far its letters wander.
List<GradingStroke> hebrewWord(String word, GradingFrame f, int seed, {double wild = .35}) {
  final r = math.Random(seed * 7919 + 17), h = .56 * f.unit;
  double u(double a) => (r.nextDouble() * 2 - 1) * a * wild;
  final pick = r.nextInt(1 << 20), gap = .16 + .1 * r.nextDouble(), lines = <List<P2>>[];
  var x = 0.0;
  for (final c in word.runes.map(String.fromCharCode)) {
    final ways = _drawn[c];
    if (ways == null) {
      x -= .5;
      continue;
    }
    final l = [for (final s in ways[(pick >> (c.runes.single % 16)) & 1].split('/')) [for (final p in s.split(' ')) P2(double.parse(p.split(',')[0]), double.parse(p.split(',')[1]))]];
    final b = Bounds.of(l.expand((s) => s))!, kx = math.exp(u(.2)), ky = math.exp(u(.14)), lean = u(.12), dy = u(.08);
    x -= b.maxX * kx;
    for (final s in l) {
      // The ends of a stroke wander a little by themselves.
      final e0 = P2(u(.05), u(.05)), e1 = P2(u(.05), u(.05)), fine = resample(s, 24);
      lines.add([for (final (i, p) in fine.indexed) P2(x + p.x * kx + lean * (1 - p.y), 1 - (1 - p.y) * ky + dy) + e0 * (1 - i / 23) + e1 * (i / 23)]);
    }
    x -= gap * math.exp(u(.5));
  }
  final b = Bounds.of(lines.expand((l) => l))!;
  var t = 0;
  return [
    for (final l in lines)
      GradingStroke([for (final p in l) GPoint(f.box.centerX + (p.x - b.centerX) * h, f.baselineY + (p.y - 1) * h, tMicros: t += 8000)]),
  ];
}

/// [word] with one letter changed into one it is easily taken for, and which
/// into which. Each letter only where it may stand: a final one at the end.
List<(String, String)> hebrewSlips(String word) {
  final chars = word.split('');
  return [
    for (final (n, c) in chars.indexed)
      for (final pair in kHebrewAlike)
        if (pair.indexOf(c) case final k when k >= 0) (([...chars]..[n] = pair[1 - k]).join(), '$c${pair[1 - k]}'),
  ];
}
