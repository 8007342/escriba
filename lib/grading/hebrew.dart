/// Hebrew block letters read by their strokes, where they stand on the line
/// (openspec change `r4-hebrew`): each letter is laid over the ink, and what
/// remains on either side says whether another letter stands there. Pure Dart;
/// no font is asked.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry/geometry.dart';
import 'input.dart';

/// How [HebrewReader] judges. Lengths are shares of a letter's height.
abstract final class HebrewConfig {
  /// Between two points of a line.
  static const step = 0.05;

  /// How far ink may be from a line to belong to it.
  static const reach = 0.16;

  /// What a line across the other counts as, in distance.
  static const turn = 0.1;

  /// A letter that leaves more than this may hold a part of its neighbour.
  static const joined = 0.5;

  /// Chosen with `tool/reading/hebrew_test.dart` (design D3): how much better
  /// another letter must fit to be the one written, and what a letter that is
  /// read may leave over, in all and of one stroke. By itself a letter has
  /// fewer neighbours to speak for it.
  static const doubt = 0.05, left = 1.6, leftAlone = 0.9, bare = 0.4;

  /// The same for one that is written well.
  static const goodLeft = 0.7, goodBare = 0.3;
}

typedef HebrewLines = List<List<P2>>;

/// One letter of a word.
class HebrewLetter {
  const HebrewLetter(this.letter, this.ink, this.cost, this.bare, this.rival, this.rivalCost);
  final String letter;

  /// The strokes, or pieces of them, that are this letter.
  final List<List<P2>> ink;

  /// The length of line left over, in the ink and in the letter.
  final double cost;

  /// How much of the stroke least written has no ink.
  final double bare;

  /// The other letter that fits best, and what it leaves over.
  final String rival;
  final double rivalCost;

  double get lead => rivalCost - cost;
  bool get _other => lead < -HebrewConfig.doubt;
}

/// What the ink says of the word asked for.
class HebrewReading {
  const HebrewReading(this.letters);
  final List<HebrewLetter> letters;

  double get _left => letters.length == 1 ? HebrewConfig.leftAlone : HebrewConfig.left;
  double get cost => letters.map((l) => l.cost).reduce(math.max);
  double get sum => letters.fold(0, (a, l) => a + l.cost);
  double get bare => letters.map((l) => l.bare).reduce(math.max);

  /// The place where clearly another letter stands, while the rest is as asked:
  /// what could be either is the asked one, and where much is left over the
  /// strokes may be shared out wrongly.
  int? get taken {
    final off = [for (final (i, l) in letters.indexed) if (l._other && l.rivalCost <= HebrewConfig.goodLeft) i];
    if (off.isEmpty || [for (final (i, l) in letters.indexed) if (!off.contains(i)) l.cost].any((c) => c > _left)) return null;
    return off.reduce((a, b) => letters[a].lead <= letters[b].lead ? a : b);
  }

  /// Another letter stands there and the rest is written well.
  bool get plainlyTaken => taken != null && letters.every((l) => math.min(l.cost, l.rivalCost) <= HebrewConfig.goodLeft);

  /// It can be read, however ugly.
  bool get reads => letters.every((l) => !l._other && l.cost <= _left && l.bare <= HebrewConfig.bare);

  /// It is written well, though perhaps not as the font has it.
  bool get good => letters.every((l) => l.lead >= 0 && l.cost <= HebrewConfig.goodLeft && l.bare <= HebrewConfig.goodBare);

  Map<String, Object> get measures {
    final l = letters.reduce((a, b) => a.lead <= b.lead ? a : b);
    return {'read.left': cost, 'read.bare': bare, 'read.lead': l.lead, 'nearest': l.rival, 'read.right': reads ? 1 : 0};
  }
}

abstract final class HebrewReader {
  /// Into how many strokes or pieces of them a letter may fall.
  static const _most = 7;

  /// Whether the letters of [style], a hand of [script], are the ones known here.
  static bool knows(String? script, String? style) => script == 'hebr' && style != 'hebr-cursive';

  /// [strokes] as one letter on its card in [frame].
  static HebrewReading? onCard(HebrewLines strokes, GradingFrame frame, String letter) =>
      read(strokes, letter, size: .51 * frame.unit, line: frame.baselineY - .045 * frame.unit);

  /// [ink] as the letters of [word], each against all others; null when the
  /// strokes cannot be shared out or a letter is no plain Hebrew one. A letter
  /// by itself needs the [size] and the [line] it is written for.
  static HebrewReading? read(HebrewLines ink, String word, {double? size, double? line}) {
    final letters = word.split('');
    if (letters.any((l) => !_letters.containsKey(l))) return null;
    if (letters.length == 1) {
      // By itself a letter has the size of its box: nothing else tells י from ו.
      final at = [for (var i = 0; i < ink.length; i++) if (ink[i].isNotEmpty) i];
      return at.isEmpty || size == null || line == null ? null : HebrewReading([_letter(ink, at, size, line, letters.single)]);
    }
    var s = _share(ink, letters);
    if (s == null || s.worst > HebrewConfig.joined) {
      // Letters run together without lifting the pen: cut where it turns.
      final unit = s?.size ?? Bounds.of(ink.expand((l) => l))?.height ?? 0;
      final pieces = [for (final l in ink) ..._cut(l, unit)];
      final t = pieces.length == ink.length ? null : _share(pieces, letters);
      if (t != null && (s == null || t.sum < s.sum - .3)) {
        s = t;
        ink = pieces;
      }
    }
    if (s == null) return null;
    return HebrewReading([for (final (i, l) in letters.indexed) _letter(ink, s.split[i], s.size, s.line, l)]);
  }

  /// [line] in pieces, from one sharp turn to the next.
  static HebrewLines _cut(List<P2> line, double unit) {
    final length = pathLength(line), n = unit <= 0 ? 0 : (length / (.05 * unit)).round();
    if (n < 10) return [line];
    final r = resample(line, n), turns = List.filled(r.length, 0.0);
    for (var i = 2; i < r.length - 2; i++) {
      final u = r[i] - r[math.max(0, i - 3)], v = r[math.min(r.length - 1, i + 3)] - r[i];
      turns[i] = math.atan2((u.x * v.y - u.y * v.x).abs(), u.x * v.x + u.y * v.y);
    }
    final at = [
      for (var i = 3; i < r.length - 3; i++)
        if (turns[i] > .8 && [for (var k = -3; k <= 3; k++) turns[i + k]].every((t) => t <= turns[i])) i,
    ];
    final cuts = [0];
    for (final i in at) {
      if (i - cuts.last >= 3) cuts.add(i);
    }
    cuts.add(r.length - 1);
    return [for (var i = 1; i < cuts.length; i++) r.sublist(cuts[i - 1], cuts[i] + 1)];
  }

  static ({List<List<int>> split, double size, double line, double sum, double worst})? _share(HebrewLines ink, List<String> letters) {
    final n = letters.length;
    final boxes = [for (final s in ink) Bounds.of(s)];
    final order = [for (var i = 0; i < ink.length; i++) if (boxes[i] != null) i]
      ..sort((a, b) => boxes[b]!.centerX.compareTo(boxes[a]!.centerX));
    final m = order.length;
    if (m < n || m > n * _most) return null;
    final all = Bounds.of([for (final i in order) ...ink[i]])!;
    // A first guess of size and line from the height of all.
    var top = 0.0, foot = 0.0;
    for (final l in letters) {
      final b = _modelsOf(l).first.bounds;
      top = math.min(top, b.minY);
      foot = math.max(foot, b.maxY);
    }
    var size = math.max(all.height, 1e-6) / math.max(foot - top, .3), line = all.maxY - (foot - 1) * size;
    List<List<int>>? split;
    var sum = 0.0, worst = 0.0;
    for (var round = 0; round < 2; round++) {
      final fits = <(String, int, int), _Fit>{};
      _Fit fit(String l, int a, int b) => fits[(l, a, b)] ??= _best(_Ink([for (var k = a; k < b; k++) ink[order[k]]], size, line), l, quick: true);
      final best = List.generate(n + 1, (_) => List.filled(m + 1, double.infinity)), from = List.generate(n + 1, (_) => List.filled(m + 1, 0));
      best[0][0] = 0;
      for (var i = 1; i <= n; i++) {
        for (var j = i; j <= m - (n - i); j++) {
          for (var k = math.max(i - 1, j - _most); k < j; k++) {
            if (best[i - 1][k].isInfinite) continue;
            final c = best[i - 1][k] + fit(letters[i - 1], k, j).cost;
            if (c < best[i][j]) {
              best[i][j] = c;
              from[i][j] = k;
            }
          }
        }
      }
      if (best[n][m].isInfinite) return null;
      final cuts = List.filled(n + 1, m);
      for (var i = n; i > 0; i--) {
        cuts[i - 1] = from[i][cuts[i]];
      }
      split = [for (var i = 0; i < n; i++) [for (var k = cuts[i]; k < cuts[i + 1]; k++) order[k]]];
      // The size and the line most letters agree on.
      final f = [for (var i = 0; i < n; i++) fit(letters[i], cuts[i], cuts[i + 1])];
      sum = best[n][m];
      worst = [for (final x in f) x.cost].reduce(math.max);
      if (n > 1) {
        // (A י says little of either.)
        final say = [for (final (i, x) in f.indexed) if (letters[i] != 'י') x];
        final tall = _median([for (final x in say.isEmpty ? f : say) x.high]), low = _median([for (final x in say.isEmpty ? f : say) x.foot]);
        line += (low - 1) * size;
        size *= tall.clamp(.5, 2.0);
      }
    }
    return (split: split!, size: size, line: line, sum: sum, worst: worst);
  }

  static HebrewLetter _letter(HebrewLines ink, List<int> at, double size, double line, String l) {
    final page = _Ink([for (final k in at) ink[k]], size, line);
    var own = _best(page, l);
    final others = [for (final o in _letters.keys) if (o != l) (o, _best(page, o, quick: true))]..sort((a, b) => a.$2.cost.compareTo(b.$2.cost));
    for (var i = 0; i < 7; i++) {
      others[i] = (others[i].$1, _best(page, others[i].$1));
    }
    var rival = '', least = double.infinity;
    for (final (i, (o, f)) in others.indexed) {
      if (i < 4) own = _least([own, for (final m in _modelsOf(l)) _Fit.from(f, m)]);
      final c = i < 4 ? _least([f, for (final m in _modelsOf(o)) _Fit.from(own, m)]).cost : f.cost;
      if (c < least) {
        least = c;
        rival = o;
      }
    }
    return HebrewLetter(l, [for (final k in at) ink[k]], own.cost, own.bare, rival, least);
  }

  static _Fit _least(List<_Fit> l) => l.reduce((a, b) => b.cost < a.cost ? b : a);
  static _Fit _best(_Ink page, String l, {bool quick = false}) => _least([
    for (final m in _modelsOf(l)) ...[_Fit(page, m), if (!quick) _Fit(page, m, free: false)],
  ]);

  static double _median(List<double> v) {
    final l = [...v]..sort(), h = l.length ~/ 2;
    return l.length.isOdd ? l[h] : (l[h - 1] + l[h]) / 2;
  }

  static final _models = <String, List<_Model>>{};
  static List<_Model> _modelsOf(String l) => _models[l] ??= [
    for (final w in _letters[l]!)
      _Model([for (final s in w.split('/')) [for (final p in s.split(' ')) P2(double.parse(p.split(',')[0]), double.parse(p.split(',')[1]))]]),
  ];

  /// 0 is the top line, 1 the line they stand on. The first of each as in
  /// `assets/refs/hebr`, the others as they are written too.
  static const _letters = {
    'א': ['.04,-.04 .15,.03 .27,.19 .33,.30 .38,.34 .59,.59 .65,.70 .88,1.03/.89,.06 .83,.31 .77,.42 .68,.50 .56,.54/.31,.33 .16,.44 .10,.55 .06,.67 .00,1.00', '0,0 .85,1/.85,0 .78,.3 .5,.58/.3,.35 .03,.65 0,1'],
    'ב': ['.11,-.00 .42,.01 .53,.05 .58,.09 .61,.15 .64,.27 .64,.93/.79,1.01 .00,1.01', '.05,0 .48,0 .6,.06 .66,.2 .66,1/.76,1 0,1'],
    'ג': ['.12,-.02 .30,.03 .35,.08 .37,.14 .38,.70 .45,1.00/.29,.80 .16,.93 .00,1.00'],
    'ד': ['.00,-.00 .76,-.00/.59,.12 .56,.31 .56,1.01', '0,0 .68,0/.58,0 .58,1'],
    'ה': ['.00,-.00 .56,.00 .69,.05 .74,.09 .79,.27 .79,.95/.02,.50 .02,1.01', '0,0 .75,0 .75,1/.1,.4 .05,1'],
    'ו': ['.00,.01 .12,-.00 .18,.02 .19,1.01'],
    'ז': ['.00,-.00 .34,-.00/.16,.17 .11,.29 .09,.42 .14,1.00', '0,0 .4,0/.2,0 .2,1'],
    'ח': ['.00,-.00 .63,.00 .75,.03 .80,.08 .84,.13 .87,.25 .88,.95/.13,.15 .09,.40 .09,1.01', '0,0 .8,0 .8,1/.03,0 .03,1'],
    'ט': ['.45,-.00 .64,-.00 .75,.07 .83,.25 .85,.50 .82,.68 .75,.86 .61,.99 .43,1.03 .30,1.02 .19,.96 .10,.87 .04,.75 .00,.50 .00,.01'],
    'י': ['.00,.01 .12,-.00 .17,.03 .18,.49', '0,0 .13,.08 .2,.26'],
    'ך': ['.00,-.00 .45,.01 .51,.03 .61,.12 .65,.24 .67,.42 .67,1.37'],
    'כ': ['.04,-.00 .35,.01 .52,.10 .61,.26 .65,.51 .61,.76 .58,.83 .51,.92 .45,.96 .33,1.00 .00,1.01'],
    'ל': ['.00,-.31 .00,-.05 .04,-.01 .61,-.00 .66,.02 .63,.21 .38,.96 .33,1.03', '.03,-.38 .03,0 .62,0 .55,.5 .3,1'],
    'ם': ['.74,.08 .68,.04 .56,.00 .00,-.00 .04,.04 .01,.29 .01,.98 .06,1.01 .12,1.01 .75,1.01 .80,.98 .80,.29 .77,.14'],
    'מ': ['.41,1.02 .61,1.00 .73,.95 .78,.91 .85,.81 .91,.62 .90,.31 .84,.13 .74,.03 .69,.00 .57,-.02 .44,.00 .33,.07 .14,.32 .02,1.00/.00,.01 .12,.32 .13,.40'],
    'ן': ['.00,.01 .12,-.00 .17,.03 .18,1.37'],
    'נ': ['.06,-.02 .25,.03 .29,.08 .31,.14 .32,.95 .29,1.01 .00,1.01'],
    'ס': ['.00,-.00 .51,-.00 .70,.03 .79,.10 .87,.28 .88,.47 .87,.66 .84,.78 .77,.90 .68,.98 .56,1.02 .38,1.02 .25,.98 .20,.95 .12,.84 .07,.66 .07,.41 .16,.09', '.4,0 .15,.1 .02,.35 .05,.7 .25,.97 .5,1 .75,.85 .85,.5 .75,.12 .5,0 .4,0'],
    'ע': ['.07,.01 .26,.75 .28,.94 .30,.98/.81,.06 .80,.31 .76,.56 .72,.68 .62,.84 .46,.95 .00,1.07'],
    'ף': ['.21,.62 .06,.50 .01,.39 .00,.26 .02,.20 .08,.09 .19,.01 .37,-.02 .56,.02 .66,.09 .74,.20 .79,.39 .80,1.37', '.3,.5 .03,.45 .03,0 .7,0 .7,1.37'],
    'פ': ['.20,.58 .09,.54 .02,.43 .00,.31 .05,.13 .14,.04 .26,-.01 .38,-.02 .51,-.00 .62,.06 .67,.10 .76,.27 .79,.52 .78,.65 .73,.77 .61,.92 .49,.98 .30,1.01 .02,1.01', '.3,.5 .03,.45 .03,0 .72,0 .72,1 0,1'],
    'ץ': ['.63,.01 .56,.33 .51,.44 .41,.56/.00,.06 .26,.67 .44,1.38'],
    'צ': ['.74,.01 .68,.27 .64,.39 .56,.49 .46,.58/.08,.01 .38,.50 .47,.59 .49,.66 .61,.87 .63,1.00 .57,1.01 .00,1.01'],
    'ק': ['.07,.43 .06,1.37/.00,.01 .81,.01 .82,.07 .80,.19 .57,.92'],
    'ר': ['.00,.01 .31,-.00 .44,.01 .50,.04 .59,.14 .62,.39 .62,1.01'],
    'ש': ['1.00,.01 1.00,.51 .98,.64 .94,.76 .87,.87 .78,.95 .66,1.00 .53,1.02 .29,.98 .18,.91 .10,.82 .05,.70 .01,.51 .00,.01/.51,.01 .49,.26 .41,.44 .31,.52 .25,.55 .10,.57', '0,0 .05,.8 .25,1 .7,1 .9,.8 .95,0/.47,0 .42,.4 .1,.75'],
    'ת': ['.00,-.00 .63,-.00 .75,.02 .85,.10 .90,.28 .90,1.01/.18,.15 .17,.83 .12,.95 .07,.99 .00,1.00', '0,0 .8,0 .8,1/.17,0 .17,1 0,1'],
  };
}

/// Points [HebrewConfig.step] apart along [lines], with their directions.
class _Dots {
  _Dots(HebrewLines lines) {
    for (final (k, l) in lines.indexed) {
      final n = math.max(2, (pathLength(l) / HebrewConfig.step).round() + 1), r = resample(l, n);
      for (var i = 0; i < r.length; i++) {
        final d = r[math.min(r.length - 1, i + 1)] - r[math.max(0, i - 1)], len = math.max(d.length, 1e-9);
        x.add(r[i].x);
        y.add(r[i].y);
        dx.add(d.x / len);
        dy.add(d.y / len);
        line.add(k);
      }
    }
  }
  final x = <double>[], y = <double>[], dx = <double>[], dy = <double>[], line = <int>[];
  int get length => x.length;
}

/// Strokes with the height of a letter 1 and the top line at 0.
class _Ink {
  _Ink(HebrewLines lines, double size, double line) : this._([for (final l in lines) [for (final p in l) P2(p.x / size, (p.y - line) / size + 1)]]);
  _Ink._(HebrewLines lines) : dots = _Dots(lines), bounds = Bounds.of(lines.expand((l) => l))!;
  final _Dots dots;
  final Bounds bounds;
}

class _Model {
  _Model(HebrewLines lines) : dots = _Dots(lines), bounds = Bounds.of(lines.expand((l) => l))!;
  final _Dots dots;
  final Bounds bounds;
}

/// One letter laid over the ink: x' = a x + b y + c, y' = d x + e y + f.
class _Fit {
  /// From its bounds on those of the ink, or not [free] in its own size on the line.
  _Fit(this.ink, this.model, {bool free = true}) {
    final i = ink.bounds, m = model.bounds;
    final ky = free && m.height > .15 ? (i.height / m.height).clamp(.6, 1.6) : 1.0;
    final kx = free && m.width > .25 ? (i.width / m.width).clamp(.6, 1.6) : ky;
    a = kx;
    e = ky;
    c = i.centerX - kx * m.centerX;
    f = free ? i.centerY - ky * m.centerY : 0;
    _settle(const [.35, .25, .2, .16]);
  }
  _Fit.from(_Fit o, this.model) : ink = o.ink, a = o.a, b = o.b, c = o.c, d = o.d, e = o.e, f = o.f {
    _settle(const [.25, .2, .16]);
  }

  final _Ink ink;
  final _Model model;
  double a = 1, b = 0, c = 0, d = 0, e = 1, f = 0;
  late final x = Float64List(model.dots.length), y = Float64List(model.dots.length), dx = Float64List(model.dots.length), dy = Float64List(model.dots.length);
  late final toInk = Int32List(model.dots.length), toModel = Int32List(ink.dots.length);
  late final far = Float64List(model.dots.length), away = Float64List(ink.dots.length);
  late final double cost, line;

  /// How high it is written and where its foot is, 1 and 1 as expected.
  double get high => e;
  double get foot => e + f + d * model.bounds.centerX;

  /// What a size, a place or a slant other than the line's counts.
  double get place {
    double over(double v, double free) => math.max(0, v.abs() - free);
    final ky = math.log(e.abs() + 1e-6), kx = math.log(a.abs() + 1e-6);
    return .6 * over(ky, .2) + .6 * over(foot - 1, .12) + .3 * over(f + d * model.bounds.centerX, .12) + .5 * over(kx - ky, .25) + .5 * over(b, .3) + 1 * over(d, .15);
  }

  /// The share without ink of the stroke that has least.
  double get bare {
    final sum = <int, double>{}, count = <int, int>{}, l = model.dots.line;
    for (var i = 0; i < far.length; i++) {
      sum[l[i]] = (sum[l[i]] ?? 0) + far[i];
      count[l[i]] = (count[l[i]] ?? 0) + 1;
    }
    return [for (final k in sum.keys) sum[k]! / count[k]!].reduce(math.max) / (HebrewConfig.reach * HebrewConfig.reach);
  }

  void _settle(List<double> reaches) {
    _lay();
    for (final r in reaches) {
      _pair(r);
      _move();
    }
    _pair(HebrewConfig.reach);
    var s = 0.0;
    for (final v in far) {
      s += v;
    }
    for (final v in away) {
      s += v;
    }
    line = s / (HebrewConfig.reach * HebrewConfig.reach) * HebrewConfig.step;
    cost = line + place;
  }

  void _lay() {
    final m = model.dots;
    for (var i = 0; i < x.length; i++) {
      x[i] = a * m.x[i] + b * m.y[i] + c;
      y[i] = d * m.x[i] + e * m.y[i] + f;
      final u = a * m.dx[i] + b * m.dy[i], v = d * m.dx[i] + e * m.dy[i], l = math.max(1e-9, math.sqrt(u * u + v * v));
      dx[i] = u / l;
      dy[i] = v / l;
    }
  }

  void _pair(double reach) {
    final most = reach * reach, k = ink.dots;
    const turn = HebrewConfig.turn * HebrewConfig.turn;
    far.fillRange(0, far.length, most);
    away.fillRange(0, away.length, most);
    toInk.fillRange(0, toInk.length, -1);
    toModel.fillRange(0, toModel.length, -1);
    for (var i = 0; i < x.length; i++) {
      for (var j = 0; j < k.length; j++) {
        final ex = x[i] - k.x[j], e2 = ex * ex;
        if (e2 >= most) continue;
        final ey = y[i] - k.y[j];
        var v = e2 + ey * ey;
        if (v >= most) continue;
        final t = dx[i] * k.dy[j] - dy[i] * k.dx[j];
        v += turn * t * t;
        if (v < far[i]) {
          far[i] = v;
          toInk[i] = j;
        }
        if (v < away[j]) {
          away[j] = v;
          toModel[j] = i;
        }
      }
    }
  }

  void _move() {
    final cx = ink.bounds.centerX, cy = ink.bounds.centerY;
    final s = Float64List(6), u = Float64List(3), v = Float64List(3);
    void add(int i, int j) {
      final px = x[i] - cx, py = y[i] - cy, ex = ink.dots.x[j] - x[i], ey = ink.dots.y[j] - y[i];
      s[0] += px * px;
      s[1] += px * py;
      s[2] += px;
      s[3] += py * py;
      s[4] += py;
      s[5] += 1;
      u[0] += px * ex;
      u[1] += py * ex;
      u[2] += ex;
      v[0] += px * ey;
      v[1] += py * ey;
      v[2] += ey;
    }

    for (var i = 0; i < x.length; i++) {
      if (toInk[i] >= 0) add(i, toInk[i]);
    }
    for (var j = 0; j < toModel.length; j++) {
      if (toModel[j] >= 0) add(toModel[j], j);
    }
    final p = _solve(s, u), q = _solve(s, v);
    final ox = p[2] - p[0] * cx - p[1] * cy, oy = q[2] - q[0] * cx - q[1] * cy;
    final (a0, b0, c0, d0, e0, f0) = (a, b, c, d, e, f);
    a = a0 + p[0] * a0 + p[1] * d0;
    b = b0 + p[0] * b0 + p[1] * e0;
    c = c0 + p[0] * c0 + p[1] * f0 + ox;
    d = d0 + q[0] * a0 + q[1] * d0;
    e = e0 + q[0] * b0 + q[1] * e0;
    f = f0 + q[0] * c0 + q[1] * f0 + oy;
    _lay();
  }

  static List<double> _solve(Float64List s, Float64List r) {
    const hold = .5;
    final a = s[0] + hold, b = s[1], c = s[2], d = s[3] + hold, e = s[4], f = s[5] + hold;
    final det = a * (d * f - e * e) - b * (b * f - e * c) + c * (b * e - d * c);
    if (det.abs() < 1e-12) return const [0, 0, 0];
    return [
      (r[0] * (d * f - e * e) - b * (r[1] * f - e * r[2]) + c * (r[1] * e - d * r[2])) / det,
      (a * (r[1] * f - e * r[2]) - r[0] * (b * f - e * c) + c * (b * r[2] - r[1] * c)) / det,
      (a * (d * r[2] - r[1] * e) - b * (b * r[2] - r[1] * c) + r[0] * (b * e - d * c)) / det,
    ];
  }
}
