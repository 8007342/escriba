/// Hangul syllables read by their letters (openspec change `r4-hangul`): a
/// syllable is drawn from the strokes of its letters, each letter laid over the
/// ink by itself, and what remains on either side says whether another letter
/// stands there. Pure Dart; no font is asked.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry/geometry.dart';

const kHangulFirst = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
const kHangulMiddle = 'ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ';
const kHangulLast = ' ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ';

/// The letters of [char]: of a syllable first, middle and last ('' when it has
/// none), of a letter by itself the letter; null for anything else.
List<String>? hangulLetters(String char) {
  if (char.runes.length != 1) return null;
  final c = char.runes.single, i = c - 0xAC00;
  if (i >= 0 && i < 11172) {
    final last = i % 28;
    return [kHangulFirst[i ~/ 588], kHangulMiddle[i % 588 ~/ 28], last == 0 ? '' : kHangulLast[last]];
  }
  return c >= 0x3131 && c <= 0x3163 ? [char] : null;
}

/// The syllable of [letters], as [hangulLetters] gives them.
String hangulOf(List<String> letters) => letters.length == 1
    ? letters.single
    : String.fromCharCode(0xAC00 +
        (kHangulFirst.indexOf(letters[0]) * 21 + kHangulMiddle.indexOf(letters[1])) * 28 +
        (letters[2] == '' ? 0 : kHangulLast.indexOf(letters[2])));

/// How [HangulReader] judges. Lengths are shares of the syllable's size.
abstract final class HangulConfig {
  /// Between two points of a line.
  static const step = 0.04;

  /// How far ink may be from a line to belong to it.
  static const reach = 0.13;

  /// What a line across the other counts as, in distance.
  static const turn = 0.09;

  /// A letter smaller than this to one side, of the size it should have, is none.
  static const flat = 0.35;

  /// How near strokes of two letters lie on one another.
  static const near = 0.05;

  /// Chosen with `tool/reading/hangul_test.dart` (design D3): how much better
  /// another letter must fit to be the one written, and what a syllable that is
  /// read may leave over, in all and of one stroke.
  static const doubt = 0.05, tickDoubt = 0.02, left = 1.2, bare = 0.4;

  /// The same for one that is written well.
  static const goodLeft = 0.7, goodBare = 0.3;

  /// How many of the nearest others are looked at closely.
  static const again = 6;
}

typedef _Box = (double x0, double y0, double x1, double y1);
typedef _Lines = List<List<P2>>;

/// What the ink says of the syllable asked for.
class HangulReading {
  const HangulReading(this.cost, this.bare, this.rival, this.rivalCost, {this.tick = false});

  /// The length of line left over, in the ink and in the syllable, when the
  /// asked one is laid over it.
  final double cost;

  /// How much of the stroke least written has no ink, a share of 1.
  final double bare;

  /// The syllable one letter away that fits best, and what it leaves over.
  final String? rival;
  final double rivalCost;

  /// Only the short tick of ㅊ tells the two apart.
  final bool tick;

  double get lead => rivalCost - cost;

  Map<String, Object> get measures => {'read.left': cost, 'read.bare': bare, 'read.rival': rivalCost, 'nearest': ?rival};

  /// Another letter stands there, clearly: what could be either is the asked one.
  bool get taken => cost - rivalCost > (tick ? HangulConfig.tickDoubt : HangulConfig.doubt);

  /// It can be read, however ugly.
  bool get reads => !taken && cost <= HangulConfig.left && bare <= HangulConfig.bare;

  /// It is written well, though perhaps not as the font has it.
  bool get good => lead >= 0 && cost <= HangulConfig.goodLeft && bare <= HangulConfig.goodBare;
}

abstract final class HangulReader {
  /// [ink] against [asked] and every syllable with one other letter; null when
  /// it is no Hangul or there is no ink.
  static HangulReading? read(List<List<P2>> ink, String asked) => _steps(ink, asked).last;

  /// [read], with [rest] awaited between its pieces.
  static Future<HangulReading?> readInPieces(List<List<P2>> ink, String asked, Future<void> Function() rest) async {
    HangulReading? out;
    for (final r in _steps(ink, asked)) {
      out = r;
      await rest();
    }
    return out;
  }

  /// What is left over when [asked] is laid over [ink], without a look at any
  /// other syllable.
  static double costOf(List<List<P2>> ink, String asked) {
    final letters = hangulLetters(asked), page = _Ink.of(ink);
    return letters == null || page == null ? double.infinity : _whole(page, letters).cost;
  }

  /// The answer comes last.
  static Iterable<HangulReading?> _steps(List<List<P2>> ink, String asked) sync* {
    final letters = hangulLetters(asked), page = _Ink.of(ink);
    if (letters == null || page == null) {
      yield null;
      return;
    }
    _Fit after(_Fit other, List<String> l) => _best([for (final m in _modelsOf(l)) _Fit.from(other, m)]);
    var own = _best([_whole(page, letters), _whole(page, letters, turns: false)]);
    final others = <(String, List<String>, _Fit)>[];
    for (final r in rivalsOf(asked)) {
      final l = hangulLetters(r)!;
      others.add((r, l, _whole(page, l)));
      yield null;
    }
    others.sort((a, b) => a.$3.cost.compareTo(b.$3.cost));
    final near = [
      for (final (r, l, f) in others.take(HangulConfig.again)) (r, l, _best([f, _whole(page, l, turns: false)])),
    ];
    // Each may show a better place for the letters they share.
    for (final (_, _, f) in near) {
      if (f.model.last == own.model.last) own = _best([own, after(f, letters)]);
      yield null;
    }
    String? rival;
    var least = double.infinity;
    for (final (r, l, f) in near) {
      final c = f.model.last == own.model.last ? math.min(f.cost, after(own, l).cost) : f.cost;
      if (c < least) {
        least = c;
        rival = r;
      }
      yield null;
    }
    final other = rival == null ? null : hangulLetters(rival);
    yield HangulReading(own.cost, own.bare, rival, least, tick: other != null && [
      for (final (i, l) in other.indexed) if (l != letters[i]) l + letters[i],
    ].every(const {'ㅈㅊ', 'ㅊㅈ'}.contains));
  }

  static _Fit _whole(_Ink page, List<String> l, {bool turns = true}) => _best([for (final m in _modelsOf(l)) _Fit(page, m, turns: turns)]);

  static _Fit _best(List<_Fit> l) => l.reduce((a, b) => b.cost < a.cost ? b : a);

  /// Every syllable that has one letter another than [char].
  static List<String> rivalsOf(String char) {
    final l = hangulLetters(char);
    if (l == null) return const [];
    if (l.length == 1) {
      final set = kHangulMiddle.contains(l.single) ? kHangulMiddle : kHangulFirst;
      return [for (final o in set.split('')) if (o != l.single) o];
    }
    return [
      for (final (at, set) in const [kHangulFirst, kHangulMiddle, kHangulLast].indexed)
        for (final o in set.split(''))
          if ((o == ' ' ? '' : o) case final v when v != l[at]) hangulOf([...l]..[at] = v),
    ];
  }

  static final _models = <String, List<_Model>>{};

  /// [letters] as strokes, in every way one of them is written.
  static List<_Model> _modelsOf(List<String> letters) {
    if (_models.length > 600) _models.clear();
    return _models[letters.join()] ??= () {
      if (letters.length == 1) {
        final l = letters.single, v = _middle[l]?.$2;
        return v != null ? [_Model(const [], _parse(v), _second[l] ?? 9)] : [for (final s in _shapesOf(l)) _Model(s, const [], 9)];
      }
      final [first, middle, last] = letters;
      final (box, lines) = _middle[middle]!;
      final l = last != '';
      // A last letter takes the lower part.
      final lies = _lying.contains(middle), deep = 'ㅝㅞ'.contains(middle);
      final down = !l ? 1.0 : deep ? .82 : 'ㅜㅠ'.contains(middle) ? .71 : lies ? .55 : .6, wide = l && !lies ? .95 : 1.0;
      P2 up(P2 p) => P2(p.x * wide, p.y * down);
      return [
        for (final f in _shapesOf(first, beside: !lies))
          for (final e in l ? _shapesOf(last) : const [<List<P2>>[]])
            _Model(
              [for (final s in _into(f, box)) [for (final p in s) up(p)]],
              [for (final s in _parse(lines)) [for (final p in s) up(p)]],
              _second[middle] ?? 9,
              l ? _into(e, lies ? const (.22, .69, .8, 1) : (.3, deep ? .81 : .67, .97, 1)) : const [],
            ),
      ];
    }();
  }

  /// From which stroke on a middle letter is its second part, which has a place of
  /// its own.
  static const _second = {'ㅘ': 2, 'ㅙ': 2, 'ㅚ': 2, 'ㅝ': 2, 'ㅞ': 2, 'ㅟ': 2, 'ㅢ': 1};

  static const _lying = 'ㅗㅛㅜㅠㅡ';

  /// Where the first letter stands beside each middle one, and the strokes of
  /// that, in a syllable without a last letter.
  static const Map<String, (_Box, String)> _middle = {
    'ㅏ': ((0, .13, .56, .75), '.78,0 .78,1/.78,.49 1,.49'),
    'ㅐ': ((0, .14, .54, .75), '.73,0 .73,.95/.73,.46 1,.46/1,0 1,1'),
    'ㅑ': ((0, .15, .54, .75), '.78,0 .78,1/.78,.34 1,.34/.78,.61 1,.61'),
    'ㅒ': ((0, .15, .54, .7), '.73,0 .73,.95/.73,.31 1,.31/.73,.56 1,.56/1,0 1,1'),
    'ㅓ': ((0, .15, .62, .78), '.69,.44 1,.44/1,0 1,1'),
    'ㅔ': ((0, .14, .51, .75), '.51,.43 .76,.43/.76,0 .76,.95/1,0 1,1'),
    'ㅕ': ((0, .15, .6, .78), '.69,.33 1,.33/.69,.59 1,.59/1,0 1,1'),
    'ㅖ': ((0, .15, .5, .75), '.5,.33 .76,.33/.5,.57 .76,.57/.76,0 .76,.95/1,0 1,1'),
    'ㅣ': ((0, .11, .72, .75), '1,0 1,1'),
    'ㅗ': ((.18, 0, .83, .58), '.5,.68 .5,1/0,1 1,1'),
    'ㅛ': ((.18, 0, .83, .58), '.33,.68 .33,1/.66,.68 .66,1/0,1 1,1'),
    'ㅜ': ((.19, 0, .8, .45), '0,.6 1,.6/.5,.6 .5,1'),
    'ㅠ': ((.2, 0, .8, .45), '0,.6 1,.6/.33,.6 .33,1/.68,.6 .68,1'),
    'ㅡ': ((.17, 0, .84, .65), '0,1 1,1'),
    'ㅘ': ((.08, .05, .57, .5), '.32,.53 .32,.75/0,.76 .66,.76/.79,0 .79,1/.79,.5 1,.5'),
    'ㅙ': ((.07, .07, .53, .46), '.3,.49 .3,.72/0,.72 .6,.72/.75,0 .75,.95/.75,.46 1,.46/1,0 1,1'),
    'ㅚ': ((.11, .05, .72, .48), '.41,.5 .41,.73/0,.73 .82,.73/1,0 1,1'),
    'ㅝ': ((.13, 0, .7, .43), '0,.5 .78,.5/.39,.5 .39,.9/.71,.64 1,.64/1,0 1,1'),
    'ㅞ': ((.08, .05, .56, .4), '0,.5 .6,.5/.31,.5 .3,.88/.54,.64 .78,.64/.78,.05 .78,.97/1,0 1,1'),
    'ㅟ': ((.15, .05, .73, .43), '0,.57 .83,.57/.41,.57 .41,.96/1,0 1,1'),
    'ㅢ': ((.08, .05, .7, .55), '0,.74 .84,.74/1,0 1,1'),
  };

  static final _shapes = <String, List<_Lines>>{};

  /// The ways [letter] is written, each filling a box of 1. [beside]: left of an
  /// upright vowel, where the foot of ㄱ turns to the left.
  static List<_Lines> _shapesOf(String letter, {bool beside = false}) => _shapes['$letter$beside'] ??= () {
    if (_parts[letter] case final parts?) {
      // (Both halves are written the same way.)
      final n = parts.map((p) => _shapesOf(p.$1, beside: beside).length).reduce(math.max);
      return [
        for (var k = 0; k < n; k++) [for (final (l, box) in parts) ..._into(_shapesOf(l, beside: beside)[math.min(k, _shapesOf(l, beside: beside).length - 1)], box)],
      ];
    }
    return [
      if (!beside || !_side.containsKey(letter)) _parse(_lines[letter]!),
      if (beside && _side[letter] != null) ...[_parse(_side[letter]!), _parse(_lines[letter]!)],
      for (final o in _other[letter] ?? const <String>[]) _parse(o),
    ];
  }();

  static _Lines _parse(String s) {
    final lines = [
      for (final l in s.split('/'))
        if (l.startsWith('o')) _ring(l.substring(1).split(' ').map(double.parse).toList()) else [for (final p in l.split(' ')) P2(double.parse(p.split(',')[0]), double.parse(p.split(',')[1]))],
    ];
    return lines;
  }

  static List<P2> _ring(List<double> c) => [
    for (var k = 0; k <= 20; k++) P2(c[0] - c[2] * math.sin(2 * math.pi * k / 20), c[1] - c[3] * math.cos(2 * math.pi * k / 20)),
  ];

  /// [lines] with their bounds on [box]; what has no width is centred.
  static _Lines _into(_Lines lines, _Box box) {
    final b = Bounds.of(lines.expand((l) => l))!;
    double on(double v, double b0, double b1, double t0, double t1) =>
        b1 - b0 < 1e-6 ? (t0 + t1) / 2 : t0 + (v - b0) / (b1 - b0) * (t1 - t0);
    return [for (final l in lines) [for (final p in l) P2(on(p.x, b.minX, b.maxX, box.$1, box.$3), on(p.y, b.minY, b.maxY, box.$2, box.$4))]];
  }

  // Strokes as in tool/refs/hangul.lua.
  static const _lines = {
    'ㄱ': '.1,.1 .9,.1 .9,.95',
    'ㄴ': '.1,.05 .1,.9 .95,.9',
    'ㄷ': '.1,.1 .9,.1/.1,.1 .1,.9 .95,.9',
    'ㄹ': '.1,.08 .88,.08 .88,.48/.12,.48 .88,.48/.12,.48 .12,.92 .95,.92',
    'ㅁ': '.1,.1 .1,.9/.1,.1 .9,.1 .9,.9/.1,.9 .9,.9',
    'ㅂ': '.12,.05 .12,.92/.88,.05 .88,.92/.12,.48 .88,.48/.12,.92 .88,.92',
    'ㅅ': '.52,.05 .4,.45 .08,.95/.47,.38 .68,.68 .95,.95',
    'ㅇ': 'o.5 .5 .5 .5',
    'ㅈ': '.1,.08 .85,.08 .5,.5 .08,.95/.5,.45 .7,.7 .95,.95',
    'ㅊ': '.47,0 .53,.15/.1,.28 .85,.28 .5,.62 .08,.98/.5,.58 .7,.78 .95,.98',
    'ㅋ': '.1,.08 .9,.08 .9,.95/.1,.5 .9,.5',
    'ㅌ': '.1,.08 .9,.08/.1,.48 .9,.48/.1,.08 .1,.92 .95,.92',
    'ㅍ': '.05,.08 .95,.08/.33,.08 .3,.92/.67,.08 .7,.92/.05,.92 .95,.92',
    'ㅎ': '.45,0 .55,.12/.1,.25 .9,.25/o.5 .66 .3 .3',
  };
  static const _side = {
    'ㄱ': '.05,.1 .92,.1 .82,.5 .55,.8 .2,.97',
    'ㅋ': '.05,.1 .92,.1 .82,.5 .55,.8 .2,.97/.1,.45 .8,.45',
  };

  /// Other ways some are written: ㅈ as a bar over ㅅ, ㅌ as one over ㄷ, the tick of ㅊ and ㅎ
  /// lying.
  static const _other = {
    'ㅈ': ['.08,.08 .92,.08/.5,.08 .4,.5 .08,.95/.47,.45 .68,.7 .95,.95'],
    'ㅊ': [
      '.5,0 .5,.15/.08,.25 .92,.25/.5,.25 .4,.6 .08,.98/.47,.55 .68,.78 .95,.98',
      '.25,0 .7,0/.02,.3 .8,.28 .35,.7 0,1/.47,.57 1,.93',
      '.3,0 .7,0/.08,.22 .92,.22/.5,.22 .4,.58 .08,.98/.47,.53 .68,.76 .95,.98',
    ],
    'ㅌ': ['.05,.05 .95,.05/.1,.32 .9,.32/.1,.32 .1,.95 .95,.95/.1,.63 .9,.63'],
    'ㅎ': ['.3,0 .7,0/.1,.22 .9,.22/o.5 .66 .32 .3'],
  };
  static const Map<String, List<(String, _Box)>> _parts = {
    'ㄲ': [('ㄱ', (0, 0, .44, 1)), ('ㄱ', (.56, 0, 1, 1))],
    'ㄸ': [('ㄷ', (0, 0, .44, 1)), ('ㄷ', (.56, 0, 1, 1))],
    'ㅃ': [('ㅂ', (0, 0, .44, 1)), ('ㅂ', (.56, 0, 1, 1))],
    'ㅆ': [('ㅅ', (0, 0, .48, 1)), ('ㅅ', (.52, 0, 1, 1))],
    'ㅉ': [('ㅈ', (0, 0, .48, 1)), ('ㅈ', (.52, 0, 1, 1))],
    'ㄳ': [('ㄱ', (0, 0, .44, 1)), ('ㅅ', (.54, 0, 1, 1))],
    'ㄵ': [('ㄴ', (0, 0, .44, 1)), ('ㅈ', (.52, 0, 1, 1))],
    'ㄶ': [('ㄴ', (0, 0, .44, 1)), ('ㅎ', (.52, 0, 1, 1))],
    'ㄺ': [('ㄹ', (0, 0, .46, 1)), ('ㄱ', (.56, 0, 1, 1))],
    'ㄻ': [('ㄹ', (0, 0, .46, 1)), ('ㅁ', (.56, 0, 1, 1))],
    'ㄼ': [('ㄹ', (0, 0, .46, 1)), ('ㅂ', (.56, 0, 1, 1))],
    'ㄽ': [('ㄹ', (0, 0, .46, 1)), ('ㅅ', (.54, 0, 1, 1))],
    'ㄾ': [('ㄹ', (0, 0, .46, 1)), ('ㅌ', (.56, 0, 1, 1))],
    'ㄿ': [('ㄹ', (0, 0, .46, 1)), ('ㅍ', (.56, 0, 1, 1))],
    'ㅀ': [('ㄹ', (0, 0, .46, 1)), ('ㅎ', (.54, 0, 1, 1))],
    'ㅄ': [('ㅂ', (0, 0, .44, 1)), ('ㅅ', (.54, 0, 1, 1))],
  };
}

/// Points [HangulConfig.step] apart along [lines], with their directions.
class _Dots {
  _Dots(this.x, this.y, this.dx, this.dy, this.group, this.line);
  factory _Dots.along(List<(int, List<P2>)> lines) {
    final x = <double>[], y = <double>[], dx = <double>[], dy = <double>[], g = <int>[], line = <int>[];
    for (final (k, (group, l)) in lines.indexed) {
      final n = math.max(2, (pathLength(l) / HangulConfig.step).round() + 1), r = resample(l, n);
      for (var i = 0; i < r.length; i++) {
        final d = r[math.min(r.length - 1, i + 1)] - r[math.max(0, i - 1)], len = math.max(d.length, 1e-9);
        x.add(r[i].x);
        y.add(r[i].y);
        dx.add(d.x / len);
        dy.add(d.y / len);
        g.add(group);
        line.add(k);
      }
    }
    return _Dots(Float64List.fromList(x), Float64List.fromList(y), Float64List.fromList(dx), Float64List.fromList(dy), g, line);
  }
  final Float64List x, y, dx, dy;

  /// The letter and the stroke each belongs to.
  final List<int> group, line;
  int get length => x.length;
}

class _Ink {
  _Ink(this.dots, this.bounds);

  /// [lines] with the larger side 1.
  static _Ink? of(List<List<P2>> lines) {
    final b = Bounds.of(lines.expand((l) => l));
    if (b == null) return null;
    final size = math.max(b.width, b.height);
    if (size <= 1e-9) return null;
    final to = [for (final l in lines) if (l.isNotEmpty) (0, [for (final p in l) P2((p.x - b.minX) / size, (p.y - b.minY) / size)])];
    return _Ink(_Dots.along(to), Bounds(0, 0, b.width / size, b.height / size));
  }

  final _Dots dots;
  final Bounds bounds;
}

class _Model {
  /// The strokes of each letter; the middle one is in two parts from stroke
  /// [second] on.
  _Model(_Lines first, _Lines middle, int second, [_Lines end = const []])
    : this._([for (final s in first) (0, s), for (final (i, s) in middle.indexed) (i < second ? 1 : 2, s), for (final s in end) (3, s)], end.isNotEmpty);
  _Model._(List<(int, List<P2>)> lines, this.last) : dots = _Dots.along(lines), bounds = Bounds.of(lines.expand((l) => l.$2))!;

  /// How many parts have a place: first, middle, the rest of the middle, last.
  static const parts = 4;
  final _Dots dots;
  final Bounds bounds;
  final bool last;
}

/// Where a letter was laid: x' = a x + b y + c, y' = d x + e y + f.
typedef _Place = (double a, double b, double c, double d, double e, double f);

/// One syllable laid over the ink: first all of it, then each letter.
class _Fit {
  _Fit._(this.ink, this.model)
    : x = Float64List(model.dots.length),
      y = Float64List(model.dots.length),
      dx = Float64List(model.dots.length),
      dy = Float64List(model.dots.length),
      toInk = Int32List(model.dots.length),
      toModel = Int32List(ink.dots.length),
      far = Float64List(model.dots.length),
      away = Float64List(ink.dots.length);

  /// From its bounds on those of the ink; then it [turns] and leans as a whole.
  factory _Fit(_Ink ink, _Model model, {bool turns = true}) {
    final f = _Fit._(ink, model), a = ink.bounds, b = model.bounds;
    final both = math.max(a.width, a.height) / math.max(b.width, b.height);
    double side(double to, double from) => from < .15 ? both : (to / from).clamp(both * .6, both * 1.67);
    final kx = side(a.width, b.width), ky = side(a.height, b.height);
    f.places = List.filled(_Model.parts, (kx, 0, a.centerX - kx * b.centerX, 0, ky, a.centerY - ky * b.centerY));
    f._lay();
    for (final r in turns ? const [.35, .25, .18] : const <double>[]) {
      f
        .._pair(r, 2)
        .._whole();
    }
    return f.._settle(const [.25, .2, .16]);
  }

  /// From where the letters of [other], a syllable one letter away, were laid.
  factory _Fit.from(_Fit other, _Model model) {
    final had = other.model.dots.group.toSet(), at = other.places;
    final f = _Fit._(other.ink, model)..places = [for (final (i, p) in at.indexed) i == 2 && !had.contains(2) ? at[1] : i == 1 && !had.contains(1) ? at[2] : p];
    f._lay();
    return f.._settle(const [.2, .16]);
  }

  final _Ink ink;
  final _Model model;
  final Float64List x, y, dx, dy, far, away;
  final Int32List toInk, toModel;

  /// Of each letter.
  late List<_Place> places;

  /// The length of line left over on both sides.
  late final double cost;

  /// One for each letter pressed flat: it lies on a line that is not it.
  double _crushed() {
    final a = ink.bounds, b = model.bounds, size = math.max(a.width, a.height) / math.max(b.width, b.height);
    var n = 0.0;
    for (final k in model.dots.group.toSet()) {
      final (a, b, _, d, e, _) = places[k];
      if (math.min(a * a + d * d, b * b + e * e) < HangulConfig.flat * HangulConfig.flat * size * size) n++;
    }
    return n;
  }

  /// How many points lie along a stroke of another letter: no ink is written
  /// twice.
  double _twice() {
    final g = model.dots.group;
    var n = 0;
    for (var i = 0; i < x.length; i++) {
      for (var j = 0; j < i; j++) {
        if (g[i] == g[j]) continue;
        final ex = x[i] - x[j], ey = y[i] - y[j];
        if (ex * ex + ey * ey < HangulConfig.near * HangulConfig.near && (dx[i] * dy[j] - dy[i] * dx[j]).abs() < .4) {
          n++;
          break;
        }
      }
    }
    return n * .5;
  }

  /// The share without ink of the stroke that has least.
  double get bare {
    final sum = <int, double>{}, count = <int, int>{}, line = model.dots.line;
    for (var i = 0; i < far.length; i++) {
      sum[line[i]] = (sum[line[i]] ?? 0) + far[i];
      count[line[i]] = (count[line[i]] ?? 0) + 1;
    }
    return [for (final k in sum.keys) sum[k]! / count[k]!].reduce(math.max) / (HangulConfig.reach * HangulConfig.reach);
  }

  void _settle(List<double> reaches) {
    for (final r in reaches) {
      _pair(r, 2);
      _letters();
    }
    _pair(HangulConfig.reach);
    _letters();
    _pair(HangulConfig.reach);
    var s = 0.0;
    for (final v in far) {
      s += v;
    }
    for (final v in away) {
      s += v;
    }
    s += _twice() * HangulConfig.reach * HangulConfig.reach;
    cost = s / (HangulConfig.reach * HangulConfig.reach) * HangulConfig.step + _crushed();
  }

  void _lay() {
    final m = model.dots;
    for (var i = 0; i < x.length; i++) {
      final (a, b, c, d, e, f) = places[m.group[i]];
      x[i] = a * m.x[i] + b * m.y[i] + c;
      y[i] = d * m.x[i] + e * m.y[i] + f;
      final u = a * m.dx[i] + b * m.dy[i], v = d * m.dx[i] + e * m.dy[i], l = math.max(1e-9, math.sqrt(u * u + v * v));
      dx[i] = u / l;
      dy[i] = v / l;
    }
  }

  /// The nearest point of the other side for each, both ways.
  void _pair(double reach, [int every = 1]) {
    final most = reach * reach;
    const turn = HangulConfig.turn * HangulConfig.turn;
    final k = ink.dots;
    far.fillRange(0, far.length, most);
    away.fillRange(0, away.length, most);
    toInk.fillRange(0, toInk.length, -1);
    toModel.fillRange(0, toModel.length, -1);
    for (var i = 0; i < x.length; i += every) {
      for (var j = 0; j < k.length; j += every) {
        final ex = x[i] - k.x[j], e2 = ex * ex;
        if (e2 >= most) continue;
        final ey = y[i] - k.y[j];
        var d = e2 + ey * ey;
        if (d >= most) continue;
        final c = dx[i] * k.dy[j] - dy[i] * k.dx[j];
        d += turn * c * c;
        if (d < far[i]) {
          far[i] = d;
          toInk[i] = j;
        }
        if (d < away[j]) {
          away[j] = d;
          toModel[j] = i;
        }
      }
    }
  }

  void _pairs(void Function(int i, int j) f) {
    for (var i = 0; i < x.length; i++) {
      if (toInk[i] >= 0) f(i, toInk[i]);
    }
    for (var j = 0; j < toModel.length; j++) {
      if (toModel[j] >= 0) f(toModel[j], j);
    }
  }

  /// Moves, sizes, leans and turns all of it, no further than the ink asks.
  void _whole() {
    const hold = 6.0;
    // Around the middle: x' = x + a x + b y + c, each axis by itself.
    final cx = ink.bounds.centerX, cy = ink.bounds.centerY;
    final s = Float64List(6), u = Float64List(3), v = Float64List(3);
    _pairs((i, j) {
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
    });
    final p = _solve(s, u, hold * .1), q = _solve(s, v, hold * .1);
    // After where each was: x' = x + p0 (x - cx) + p1 (y - cy) + p2.
    final ox = p[2] - p[0] * cx - p[1] * cy, oy = q[2] - q[0] * cx - q[1] * cy;
    places = [
      for (final (a, b, c, d, e, f) in places)
        (
          a + p[0] * a + p[1] * d, b + p[0] * b + p[1] * e, c + p[0] * c + p[1] * f + ox,
          d + q[0] * a + q[1] * d, e + q[0] * b + q[1] * e, f + q[0] * c + q[1] * f + oy,
        ),
    ];
    _lay();
  }

  static List<double> _solve(Float64List s, Float64List r, double hold) {
    final a = s[0] + hold, b = s[1], c = s[2], d = s[3] + hold, e = s[4], f = s[5] + hold;
    final det = a * (d * f - e * e) - b * (b * f - e * c) + c * (b * e - d * c);
    if (det.abs() < 1e-12) return const [0, 0, 0];
    return [
      (r[0] * (d * f - e * e) - b * (r[1] * f - e * r[2]) + c * (r[1] * e - d * r[2])) / det,
      (a * (r[1] * f - e * r[2]) - r[0] * (b * f - e * c) + c * (b * r[2] - r[1] * c)) / det,
      (a * (d * r[2] - r[1] * e) - b * (b * r[2] - r[1] * c) + r[0] * (b * e - d * c)) / det,
    ];
  }

  /// Moves and sizes each letter.
  void _letters() {
    final g = model.dots.group;
    const n = _Model.parts;
    final c = List.generate(n, (_) => Float64List(3));
    for (var i = 0; i < x.length; i++) {
      c[g[i]][0] += x[i];
      c[g[i]][1] += y[i];
      c[g[i]][2] += 1;
    }
    for (final k in c) {
      if (k[2] == 0) k[2] = 1;
    }
    final sx = List.generate(n, (_) => Float64List(5)), sy = List.generate(n, (_) => Float64List(5));
    _pairs((i, j) {
      final k = g[i], px = x[i] - c[k][0] / c[k][2], py = y[i] - c[k][1] / c[k][2];
      final ex = ink.dots.x[j] - x[i], ey = ink.dots.y[j] - y[i];
      for (final (s, p, e) in [(sx[k], px, ex), (sy[k], py, ey)]) {
        s[0] += p * p;
        s[1] += p;
        s[2] += 1;
        s[3] += p * e;
        s[4] += e;
      }
    });
    (double, double) solve(Float64List s) {
      final a = s[0] + .15, b = s[1], d = s[2] + 2, det = a * d - b * b;
      return det.abs() < 1e-12 ? (0, 0) : ((s[3] * d - b * s[4]) / det, (a * s[4] - b * s[3]) / det);
    }

    final kx = [for (final s in sx) solve(s)], ky = [for (final s in sy) solve(s)];
    places = [
      for (final (k, (a, b, c_, d, e, f)) in places.indexed)
        () {
          final ax = 1 + kx[k].$1, ay = 1 + ky[k].$1;
          return (a * ax, b * ax, c_ * ax - kx[k].$1 * c[k][0] / c[k][2] + kx[k].$2, d * ay, e * ay, f * ay - ky[k].$1 * c[k][1] / c[k][2] + ky[k].$2);
        }(),
    ];
    _lay();
  }
}
