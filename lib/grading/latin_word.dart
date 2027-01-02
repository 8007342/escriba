/// The judge of Latin words in separate letters (openspec change
/// `r2-latin-words`): the ink is shared out over the letters of the word
/// asked, each piece compared with real people's letters, and the word decided
/// as a whole against every word one letter away. Pure Dart.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'elastic.dart';
import 'geometry/geometry.dart';
import 'latin_judge.dart';
import 'latin_marks.dart';
import 'latin_word_config.dart';
import 'letter_case.dart';
import 'letter_net.dart';

enum WordAnswer { right, wrong, unsure }

/// What was read where one letter of the asked word belongs.
class LetterReading {
  const LetterReading(this.letter, this.ink, {required this.right, required this.closeness, this.looksLike});

  final String letter;

  /// The learner's ink of this letter (none: it is missing).
  final List<List<P2>> ink;

  final bool right;

  /// What the ink is instead: another letter, or [notThere].
  final String? looksLike;
  static const notThere = '';

  /// How near it is to somebody's letter, 1 to 0.
  final double closeness;
}

class WordVerdict {
  const WordVerdict(this.answer, this.letters, {this.nearest, this.cost = 0, this.worst = 0, this.margin = 0, this.otherCase = const [], this.read});

  final WordAnswer answer;

  /// One for each letter of the word asked, in reading order.
  final List<LetterReading> letters;

  /// The word one letter away that the ink is nearest to.
  final String? nearest;

  /// The mean and the largest cost of a letter, and how much more the word
  /// costs than [nearest] (negative: less).
  final double cost, worst, margin;

  /// The letters that surely were written big where a small one was asked, or
  /// the other way round (`r4-capitals`).
  final List<int> otherCase;

  /// The word with its letters big and small as they were read (null: as
  /// asked).
  final String? read;
}

/// Letters prepared for quick comparison.
class _Letters {
  _Letters(Map<String, Float64List> inks) : names = inks.keys.toList() {
    var n = 0;
    for (final l in names) {
      first.add(n);
      n += inks[l]!.length ~/ _size;
    }
    first.add(n);
    points = Float64List(n * _size);
    coarse = Float64List(n * _few * 2);
    var at = 0;
    for (final l in names) {
      points.setAll(at, inks[l]!);
      at += inks[l]!.length;
    }
    for (var t = 0; t < n; t++) {
      for (var i = 0; i < _few; i++) {
        final p = t * _size + (i * _step + _step ~/ 2) * 4;
        coarse[(t * _few + i) * 2] = points[p];
        coarse[(t * _few + i) * 2 + 1] = points[p + 1];
      }
    }
    index = {for (final (i, l) in names.indexed) l: i};
  }

  static const _size = ElasticConfig.points * 4, _step = 4, _few = ElasticConfig.points ~/ _step;

  final List<String> names;
  late final Map<String, int> index;
  final List<int> first = [];
  late final Float64List points, coarse;

  static const _keep = WordConfig.looks;
  final _best = Float64List(_keep);
  final _at = Int32List(_keep);

  double distance(ElasticInk ink, int letter) {
    _best.fillRange(0, _keep, double.infinity);
    _at.fillRange(0, _keep, -1);
    for (var t = first[letter]; t < first[letter + 1]; t++) {
      var d = 0.0;
      var q = t * _few * 2;
      final worst = _best[_keep - 1];
      for (var p = (_step ~/ 2) * 4; p < _size; p += _step * 4, q += 2) {
        final dx = ink[p] - coarse[q], dy = ink[p + 1] - coarse[q + 1];
        d += dx * dx + dy * dy;
        if (d >= worst) break;
      }
      if (d >= worst) continue;
      var k = _keep - 1;
      while (k > 0 && _best[k - 1] > d) {
        _best[k] = _best[k - 1];
        _at[k] = _at[k - 1];
        k--;
      }
      _best[k] = d;
      _at[k] = t;
    }
    // The mean of the two nearest: one odd ink among a letter's says little.
    var least = WordConfig.farthest, second = WordConfig.farthest;
    for (final t in _at) {
      if (t < 0) break;
      final d = elasticDistance(ink, points, at: t * _size, limit: second);
      if (d < least) {
        second = least;
        least = d;
      } else if (d < second) {
        second = d;
      }
    }
    return first[letter + 1] - first[letter] < 2 ? least : (least + second) / 2;
  }
}

/// A piece of a stroke: all of it, or the part between two cuts.
class _Piece {
  _Piece(this.stroke, this.from, this.points, {this.link = false, this.first = true, this.last = true}) : box = Bounds.of(points)!;
  final int stroke, from;
  final List<P2> points;

  /// The way from one letter to the next, or part of one.
  final bool link;

  /// Whether the stroke begins and ends with it.
  final bool first, last;
  final Bounds box;
}

/// One way to share the pieces: each letter's first piece and the one after
/// its last.
typedef _Shares = List<(int, int)>;

/// The line of the word: how tall an x is, where the letters stand and how
/// they climb.
class _Line {
  const _Line(this.x, this.y, this.climb, this.cx);
  final double x, y, climb, cx;
  double at(double px) => y + climb * (px - cx);
}

class LatinWordJudge {
  LatinWordJudge(LatinJudge letters, LatinJudge more, this.net) : _letters = _Letters({...letters.inks, ...more.inks});

  final LetterNet net;
  final _Letters _letters;

  /// Whether every letter of [word] is known.
  bool knows(String word) => lettersIn(word).every((c) => _formOf(c) != null);

  static List<String> lettersIn(String word) => [
    for (final r in word.runes)
      if (r != 0x20) r == 0x2019 ? "'" : String.fromCharCode(r),
  ];

  /// How a letter is read: the shape of its body, and the mark on it.
  ({int body, LatinMark? mark, bool dotted, String place})? _formOf(String letter) => _forms.putIfAbsent(letter, () {
    final own = _letters.index[letter];
    if (letter == 'i') return (body: _letters.index[LatinJudge.dotless]!, mark: null, dotted: true, place: LatinJudge.dotless);
    if (own != null) return (body: own, mark: null, dotted: false, place: letter);
    final m = markedLetter(letter) ?? _markedCapital(letter);
    if (m == null) return null;
    final base = m.base == 'i' ? LatinJudge.dotless : m.base, body = _letters.index[base];
    return body == null ? null : (body: body, mark: m.mark, dotted: false, place: base);
  });
  final Map<String, ({int body, LatinMark? mark, bool dotted, String place})?> _forms = {};

  List<int> _seen(List<String> letters) => {
    for (final l in letters) ...[_letters.names[_formOf(l)!.body], if (l == 'i') l],
    LetterNet.marked,
    LetterNet.junk,
  }.map(net.names.indexOf).toList();

  static ({String base, LatinMark mark})? _markedCapital(String letter) {
    final m = markedLetter(letter.toLowerCase());
    return m == null || letter == letter.toLowerCase() ? null : (base: m.base.toUpperCase(), mark: m.mark);
  }

  /// Judges [strokes] (y down) as [word], among the letters of [alphabet].
  /// Null: no ink, or a letter nobody wrote for us.
  WordVerdict? judge(List<List<P2>> strokes, String word, {Iterable<String> alphabet = WordConfig.plain}) {
    final ink = [for (final s in strokes) if (s.isNotEmpty) s];
    WordVerdict? best;
    for (final w in _ways(ink, word, alphabet)) {
      final first = _Reading(this, ink, w, cut: false);
      var v = first.verdict();
      if (v?.answer != WordAnswer.right) {
        final second = _Reading(this, ink, w, cut: true);
        if (second.pieces.length > first.pieces.length) v = _better(v, second.verdict(), by: 0);
      }
      best = _better(best, v, by: WordConfig.caseCost);
      if (best?.answer == WordAnswer.right) return best;
    }
    return best ?? _none(ink, word);
  }

  /// [judge] in pieces, with [rest] between them.
  Future<WordVerdict?> judgeInPieces(List<List<P2>> strokes, String word, Future<void> Function() rest, {Iterable<String> alphabet = WordConfig.plain}) async {
    final ink = [for (final s in strokes) if (s.isNotEmpty) s];
    Future<WordVerdict?> read(_Reading r) async {
      await r.prepare(rest);
      final v = r.verdict();
      await rest();
      return v;
    }

    WordVerdict? best;
    for (final w in _ways(ink, word, alphabet)) {
      final first = _Reading(this, ink, w, cut: false);
      var v = await read(first);
      if (v?.answer != WordAnswer.right) {
        final second = _Reading(this, ink, w, cut: true);
        if (second.pieces.length > first.pieces.length) v = _better(v, await read(second), by: 0);
      }
      best = _better(best, v, by: WordConfig.caseCost);
      if (best?.answer == WordAnswer.right) return best;
    }
    return best ?? _none(ink, word);
  }

  /// The verdict that stands: [b] when it is right, or nearer to the ink by
  /// more than [by] a letter.
  static WordVerdict? _better(WordVerdict? a, WordVerdict? b, {required double by}) =>
      b != null && (a == null || b.answer == WordAnswer.right || b.cost < a.cost - by) ? b : a;

  WordVerdict? _none(List<List<P2>> ink, String word) => ink.isEmpty || word.trim().isEmpty || !knows(word)
      ? null
      : WordVerdict(WordAnswer.wrong, [for (final l in lettersIn(word)) LetterReading(l, const [], right: false, closeness: 0)], cost: double.infinity);

  /// As it is asked; then with every letter big or small; then all big.
  Iterable<_Way> _ways(List<List<P2>> ink, String word, Iterable<String> alphabet) sync* {
    final asked = lettersIn(word);
    if (ink.isEmpty || asked.isEmpty || !knows(word)) return;
    String? turned(String l) => switch (turnedCase(l)) {
      final o? when _formOf(o) != null => o,
      _ => null,
    };
    final others = [for (final l in alphabet) if (_formOf(l) != null) l];
    yield _Way(asked, asked, const [], {...asked, ...others}.toList());
    final either = [for (final l in asked) turned(l)];
    if (either.every((l) => l == null)) return;
    yield _Way(asked, asked, either, {...asked, ...either.nonNulls, ...others, ...others.map(turned).nonNulls}.toList());
    String big(String l) => isBig(l) ? l : turned(l) ?? l;
    final all = [for (final l in asked) big(l)];
    if (all.length > 1) yield _Way(asked, all, const [], {...all, ...others.map(big)}.toList());
  }
}

/// How a word is read: the letters as they are [spelt], as they are looked for
/// ([asked]), and each in its other case where that will do too ([either]);
/// [others]: what may stand in their place.
class _Way {
  const _Way(this.spelt, this.asked, this.either, this.others);
  final List<String> spelt, asked, others;
  final List<String?> either;
}

/// One reading of one ink.
class _Reading {
  _Reading(this.judge, List<List<P2>> ink, this.way, {required bool cut}) {
    final heights = [for (final s in ink) Bounds.of(s)!.height]..sort();
    // About as tall as an x: most strokes are.
    size = math.max(heights[heights.length ~/ 2], heights.last * 0.35);
    if (size <= 0) size = 1;
    final order = <(double, _Piece)>[];
    for (final (k, s) in ink.indexed) {
      // The pieces of a stroke stay in the order written.
      var x = double.negativeInfinity;
      for (final p in cut ? _cut(ink, k, size) : [_Piece(k, 0, s)]) {
        x = math.max(x, p.box.centerX);
        order.add((x, p));
      }
    }
    order.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.stroke != b.$2.stroke ? a.$2.stroke - b.$2.stroke : a.$2.from - b.$2.from);
    pieces = [for (final (_, p) in order) p];
  }

  /// Works out ahead what [verdict] will ask for.
  Future<void> prepare(Future<void> Function() rest) async {
    for (var i = 0; i < pieces.length; i++) {
      for (var j = i + 1; j <= math.min(pieces.length, i + _most); j++) {
        final g = group(i, j);
        if (g == null) continue;
        for (var i = 0; i < asked.length; i++) {
          _own(g, i, null);
        }
        await rest();
      }
    }
  }

  final LatinWordJudge judge;
  final _Way way;
  List<String> get asked => way.asked;
  List<String> get others => way.others;

  /// What it costs to read [g] as the letter [i] of the word, in the case that
  /// suits it better.
  double _own(_Group g, int i, _Line? line) {
    final c = cost(g, asked[i], line);
    if (way.either.isEmpty) return c;
    final o = way.either[i];
    return o == null ? c : math.min(c, cost(g, o, line) + _turned(i));
  }

  /// What the other case costs: little at the start of a word, more inside it,
  /// and most for an I there, which is an l to the eye.
  double _turned(int i) => i == 0 || !isBig(way.either[i]!)
      ? WordConfig.caseCost
      : way.either[i] == 'I'
      ? WordConfig.caseOfI
      : WordConfig.caseInside;

  /// The letters asked, each in the case [shares] suit better.
  List<String> _written(_Shares shares, _Line? line) => way.either.isEmpty
      ? asked
      : [
          for (final (i, (a, b)) in shares.indexed)
            if (way.either[i] case final o? when group(a, b) != null && cost(group(a, b)!, o, line) + _turned(i) < cost(group(a, b)!, asked[i], line)) o else asked[i],
        ];

  /// Whether the ink of letter [i] is clearly [one] and not [other], its other
  /// case, on the line of the rest. [tall]: its height says so too.
  bool _surely(String one, String other, int i, List<String> written, _Shares shares, {bool tall = false}) {
    final g = group(shares[i].$1, shares[i].$2)?.among([one, other]);
    if (g == null) return false;
    final line = written.length > 2 ? _fit([...written]..removeAt(i), [...shares]..removeAt(i)) : null;
    return cost(g, one, line) + WordConfig.caseSure < cost(g, other, line) && (!tall || line == null || _asTallAs(g, one, other, line));
  }

  /// Whether a word that was not read as asked is surely [written] in another
  /// case. Every letter that may be either big or small is one more chance for
  /// a wrong one to pass: so the other case must be seen, not only allowed.
  bool _seenIn(List<String> written, _Shares shares) {
    if (identical(written, way.spelt)) return true;
    var sure = 0, all = 0;
    for (final (i, l) in way.spelt.indexed) {
      if (written[i] == l) continue;
      if (isBig(written[i]) && _isTwice(l, written[i], shares[i])) return false;
      if (!twoShapes(l)) {
        // One in two sizes: only the first letter has a size of its own.
        if (way.either.isNotEmpty && i > 0) return false;
        continue;
      }
      // A bar is an l as well, and says nothing of the others.
      if (way.either.isEmpty && written[i] == 'I') continue;
      all++;
      if (_surely(written[i], l, i, written, shares)) {
        sure++;
      } else if (way.either.isNotEmpty) {
        return false;
      }
    }
    return way.either.isNotEmpty ? written.indexed.any((e) => e.$2 != way.spelt[e.$1]) : all > 0 && sure >= 0.7 * all;
  }

  /// Whether the ink read as [big] is [small] written twice: two h make an H.
  bool _isTwice(String small, String big, (int, int) share) {
    final (a, b) = share;
    final whole = group(a, b);
    if (whole == null) return false;
    final c = cost(whole, big, null);
    for (var k = a + 1; k < b; k++) {
      final one = group(a, k), two = group(k, b);
      if (one != null && two != null && (cost(one, small, null) + cost(two, small, null)) / 2 < c + WordConfig.caseTwice) return true;
    }
    return false;
  }

  /// Whether [g] is nearer in height to [one] than to [other], where the two
  /// differ: some draw a big A as a tall a, and a small e as a low E.
  bool _asTallAs(_Group g, String one, String other, _Line line) {
    double? top(String l) => WordConfig.places[judge._formOf(l)!.place]?.$1;
    final a = top(one), b = top(other);
    if (a == null || b == null || math.min(a, b) > 1 || (a - b).abs() < 0.15) return true;
    final form = judge._formOf(one)!, split = form.mark == null && one != 'j' ? null : g.above;
    final box = split == null ? g.box : g.bodyBox(split), t = (line.at(box.centerX) - box.minY) / line.x;
    return (t - a).abs() < (t - b).abs();
  }

  /// The letters whose ink is surely the other case of what is spelt: each
  /// compared with its two shapes alone, on the line of the rest.
  List<int> _otherCase(List<String> written, _Shares shares) {
    final out = <int>[];
    for (final (i, l) in way.spelt.indexed) {
      final o = turnedCase(l);
      if (o != null && twoShapes(l) && judge._formOf(o) != null && _surely(o, l, i, written, shares, tall: true)) out.add(i);
    }
    // A word that reads as it is spelt: one big letter inside is rather the
    // stroke that joins it. Half of them big is a word in capitals.
    bool inside(int i) => i > 0 && !isBig(way.spelt[i]);
    final may = [for (var i = 0; i < written.length; i++) if (inside(i) && twoShapes(way.spelt[i])) i];
    if (identical(written, way.spelt) && out.where(inside).length * 2 < may.length) out.removeWhere(inside);
    return out;
  }

  late double size;

  /// What the net may see: the shapes the letters are made of, a letter with
  /// a mark, and no letter.
  late final List<int> seen = judge._seen(others);
  late final List<_Piece> pieces;

  /// Stroke [k] cut at its highest and lowest points when it is wide enough
  /// for two letters: a pen that is not lifted leaves a letter at its foot and
  /// begins the next at its top, or the other way round.
  static List<_Piece> _cut(List<List<P2>> ink, int k, double size) {
    final s = ink[k], b = Bounds.of(s)!;
    if (b.width < WordConfig.cutFrom * size) return [_Piece(k, 0, s)];
    final turns = <int>[0];
    // The last extreme, and whether the pen goes down (y grows) since.
    var lo = 0, hi = 0;
    bool? down;
    final reach = 0.2 * size;
    for (var i = 1; i < s.length; i++) {
      if (s[i].y > s[hi].y) hi = i;
      if (s[i].y < s[lo].y) lo = i;
      if (down != false && s[hi].y - s[i].y > reach) {
        if (hi > turns.last) turns.add(hi);
        down = false;
        lo = i;
        hi = i;
      } else if (down != true && s[i].y - s[lo].y > reach) {
        if (lo > turns.last) turns.add(lo);
        down = true;
        hi = i;
        lo = i;
      }
    }
    turns.add(s.length - 1);
    if (turns.length < 4 || turns.length > 40) return [_Piece(k, 0, s)];
    return [
      for (var t = 1; t < turns.length; t++)
        if (turns[t] > turns[t - 1])
          _Piece(k, turns[t - 1], s.sublist(turns[t - 1], turns[t] + 1),
              link: t > 1 && t < turns.length - 1 && s[turns[t]].x > s[turns[t - 1]].x + 0.1 * size, first: t == 1, last: t == turns.length - 1),
    ];
  }

  /// The ink of the pieces from..to, those of one stroke joined again, in the
  /// order written.
  List<List<P2>> inkOf(int from, int to) {
    final some = pieces.sublist(from, to)..sort((a, b) => a.stroke != b.stroke ? a.stroke - b.stroke : a.from - b.from);
    final out = <List<P2>>[];
    _Piece? last;
    for (final p in some) {
      if (last != null && last.stroke == p.stroke && last.from + last.points.length - 1 == p.from) {
        out.last = [...out.last, ...p.points.skip(1)];
      } else {
        out.add(p.points);
      }
      last = p;
    }
    return out;
  }

  final Map<int, _Group?> _groups = {};

  /// The pieces from..to as one letter (null: they cannot be one).
  _Group? group(int from, int to) => _groups.putIfAbsent(from * 256 + to, () {
    var box = pieces[from].box;
    for (var i = from + 1; i < to; i++) {
      final b = pieces[i].box;
      // Parts of one letter are not far apart along the line.
      if (b.minX - box.maxX > WordConfig.split * size) return null;
      box = Bounds(math.min(box.minX, b.minX), math.min(box.minY, b.minY), math.max(box.maxX, b.maxX), math.max(box.maxY, b.maxY));
    }
    if (box.width > WordConfig.widest * size && to - from > 1) return null;
    final ink = inkOf(from, to), whole = prepareElastic(ink);
    if (whole == null) return null;
    final above = splitMark(ink), below = splitMark(ink, below: true);
    ElasticInk? of(SplitInk? s) => s == null ? null : prepareElastic(s.body);
    // A stroke cut on either side.
    var cuts = 0;
    for (var i = from; i < to; i++) {
      final p = pieces[i];
      if (!p.first && !_has(p, -1, from, to)) cuts++;
      if (!p.last && !_has(p, 1, from, to)) cuts++;
    }
    return _Group(judge, seen, ink, box, whole, above, of(above), below, of(below), cuts * WordConfig.cut);
  });

  /// Whether the piece of the same stroke before or after [p] is in from..to.
  bool _has(_Piece p, int side, int from, int to) {
    for (var i = from; i < to; i++) {
      final q = pieces[i];
      if (q.stroke == p.stroke && (side < 0 ? q.from + q.points.length - 1 == p.from : p.from + p.points.length - 1 == q.from)) return true;
    }
    return false;
  }

  /// What it costs to read [g] as [letter], its height over the line of
  /// [line] included (null: not known yet).
  double cost(_Group g, String letter, _Line? line) {
    final form = judge._formOf(letter)!;
    if (form.mark == null && !form.dotted) {
      final l = letter == 'j' ? g.above : null;
      return g.cuts + g.whole(form.body) + _place(l == null ? g.box : g.bodyBox(l), form.place, line);
    }
    final below = form.mark == LatinMark.cedilla || form.mark == LatinMark.comma, parts = below ? g.below : g.above;
    if (parts == null) {
      // No dot, or a mark left out or grown into the letter.
      return g.cuts + g.whole(form.body) + _place(g.box, form.place, line) + (form.dotted ? WordConfig.noDot : WordConfig.noMark);
    }
    final c = g.cuts + (below ? g.overMark(form.body) : g.underMark(form.body)) + _place(g.bodyBox(parts), form.place, line);
    if (form.dotted) {
      final m = g.boxOf(parts.mark), size = math.max(m.width, m.height) / math.max(g.bodyBox(parts).height, 1e-6);
      return size > 0.45 ? c + WordConfig.notThisMark : c;
    }
    return isMark(form.mark!, parts.mark, g.sizeOf(parts)) ? c : c + WordConfig.notThisMark;
  }

  static double _place(Bounds b, String place, _Line? line) {
    if (line == null) return 0;
    final p = WordConfig.places[place];
    if (p == null) return 1;
    final y = line.at(b.centerX);
    final t = ((y - b.minY) / line.x - p.$1) / p.$2, u = ((y - b.maxY) / line.x - p.$3) / p.$4;
    return math.min(WordConfig.mostPlace, 0.5 * (t * t + u * u) * WordConfig.perPlace);
  }

  static const _most = WordConfig.pieces;

  /// ways[i][j]: the least cost of the first i letters asked with the first j
  /// pieces, and where the last of them starts.
  (List<Float64List>, List<Int32List>) _forward(_Line? line) {
    final n = asked.length, m = pieces.length;
    final f = List.generate(n + 1, (_) => Float64List(m + 1)..fillRange(0, m + 1, double.infinity));
    final from = List.generate(n + 1, (_) => Int32List(m + 1));
    f[0][0] = 0;
    for (var i = 1; i <= n; i++) {
      for (var j = i; j <= m; j++) {
        for (var k = math.max(0, j - _most); k < j; k++) {
          if (f[i - 1][k].isInfinite) continue;
          final g = group(k, j);
          if (g == null) continue;
          final c = f[i - 1][k] + _own(g, i - 1, line);
          if (c < f[i][j]) {
            f[i][j] = c;
            from[i][j] = k;
          }
        }
        if (pieces[j - 1].link && f[i][j - 1] + WordConfig.link < f[i][j]) {
          f[i][j] = f[i][j - 1] + WordConfig.link;
          from[i][j] = -1;
        }
      }
    }
    return (f, from);
  }

  List<Float64List> _backward(_Line? line) {
    final n = asked.length, m = pieces.length;
    final b = List.generate(n + 1, (_) => Float64List(m + 1)..fillRange(0, m + 1, double.infinity));
    b[n][m] = 0;
    for (var i = n - 1; i >= 0; i--) {
      for (var j = m - 1; j >= 0; j--) {
        if (pieces[j].link) b[i][j] = b[i][j + 1] + WordConfig.link;
        for (var k = j + 1; k <= math.min(m, j + _most); k++) {
          if (b[i + 1][k].isInfinite) continue;
          final g = group(j, k);
          if (g == null) continue;
          final c = b[i + 1][k] + _own(g, i, line);
          if (c < b[i][j]) b[i][j] = c;
        }
      }
    }
    return b;
  }

  _Shares? _shares(List<Float64List> f, List<Int32List> from) {
    var j = pieces.length;
    if (f[asked.length][j].isInfinite) return null;
    final out = <(int, int)>[];
    for (var i = asked.length; i > 0; i--) {
      while (from[i][j] < 0) {
        j--;
      }
      out.add((from[i][j], j));
      j = from[i][j];
    }
    return out.reversed.toList();
  }

  /// The line that suits [letters] best where [shares] puts them.
  _Line? _fit(List<String> letters, _Shares shares) {
    final cx = (pieces.first.box.minX + pieces.last.box.maxX) / 2;
    // y = foot + climb (x - cx) - size of an x * the letter's own height.
    final a = List.generate(3, (_) => Float64List(4));
    void add(double x, double height, double y, double sd) {
      final row = [1.0, x, -height], w = 1 / (sd * sd);
      for (var i = 0; i < 3; i++) {
        for (var j = 0; j < 3; j++) {
          a[i][j] += w * row[i] * row[j];
        }
        a[i][3] += w * row[i] * y;
      }
    }

    for (final (i, l) in letters.indexed) {
      final form = judge._formOf(l)!, p = WordConfig.places[form.place], g = group(shares[i].$1, shares[i].$2);
      if (p == null || g == null) continue;
      final split = form.mark == null && !form.dotted && l != 'j' ? null : form.mark == LatinMark.cedilla || form.mark == LatinMark.comma ? g.below : g.above;
      final b = split == null ? g.box : g.bodyBox(split), x = (b.centerX - cx) / size;
      add(x, p.$1, b.minY / size, p.$2);
      add(x, p.$3, b.maxY / size, p.$4);
    }
    // Lines climb little, and most letters are about as tall as an x.
    a[1][1] += 1 / (0.06 * 0.06);
    a[2][2] += 1 / (0.35 * 0.35);
    a[2][3] += 1 / (0.35 * 0.35);
    final v = _solve(a);
    if (v == null || v[2] < 0.3) return null;
    return _Line(v[2] * size, v[0] * size, v[1], cx);
  }

  static List<double>? _solve(List<Float64List> a) {
    const n = 3;
    for (var i = 0; i < n; i++) {
      var p = i;
      for (var r = i + 1; r < n; r++) {
        if (a[r][i].abs() > a[p][i].abs()) p = r;
      }
      if (a[p][i].abs() < 1e-9) return null;
      final t = a[i];
      a[i] = a[p];
      a[p] = t;
      for (var r = 0; r < n; r++) {
        if (r == i) continue;
        final k = a[r][i] / a[i][i];
        for (var c = i; c <= n; c++) {
          a[r][c] -= k * a[i][c];
        }
      }
    }
    return [for (var i = 0; i < n; i++) a[i][n] / a[i][i]];
  }

  /// The cost of each letter when they are read together, with a line of
  /// their own.
  List<double> _together(List<String> letters, _Shares shares) {
    final line = _fit(letters, shares);
    return [for (final (i, l) in letters.indexed) cost(group(shares[i].$1, shares[i].$2)!, l, line)];
  }

  WordVerdict? verdict() {
    final n = asked.length, m = pieces.length;
    if (m > 250) return null;
    var (f, from) = _forward(null);
    var shares = _shares(f, from);
    if (shares == null) return null;
    _Line? line;
    for (var again = 0; again < 2; again++) {
      line = _fit(_written(shares!, line), shares);
      (f, from) = _forward(line);
      shares = _shares(f, from)!;
    }
    final written = _written(shares!, line);
    if (!_seenIn(written, shares)) return null;
    final own = _together(written, shares);
    final turned = [for (var i = 0; i < n; i++) written[i] == asked[i] ? 0.0 : _turned(i)], allTurned = turned.fold(0.0, (a, c) => a + c);
    final sum = own.fold(0.0, (a, c) => a + c) + allTurned;
    final b = _backward(line);

    // Every word one letter away: where it differs, with what, and the cost.
    final rivals = <_Rival>[];
    for (var i = 0; i <= n; i++) {
      final best = <String, _Rival>{};
      for (var j = 0; j < m; j++) {
        if (f[i][j].isInfinite) continue;
        for (var k = j + 1; k <= math.min(m, j + _most); k++) {
          // What it would cost if this letter cost nothing.
          final limit = sum + WordConfig.reach - f[i][j];
          final swapped = i < n && b[i + 1][k] < limit, added = b[i][k] + WordConfig.oneMore < limit;
          if (!swapped && !added) continue;
          final g = group(j, k);
          if (g == null) continue;
          for (final l in others) {
            final c = f[i][j] + cost(g, l, line);
            if (swapped && l != asked[i] && l.toLowerCase() != asked[i].toLowerCase()) {
              final r = c + b[i + 1][k];
              if (r < (best[l]?.cost ?? double.infinity)) best[l] = _Rival(r, i, l, j, k);
            }
            if (added) {
              final r = c + b[i][k] + WordConfig.oneMore;
              if (r < (best['+$l']?.cost ?? double.infinity)) best['+$l'] = _Rival(r, i, '+$l', j, k);
            }
          }
        }
      }
      if (i < n && n > 1) {
        for (var j = 0; j <= m; j++) {
          final r = f[i][j] + b[i + 1][j] + WordConfig.oneLess;
          if (r < (best['-']?.cost ?? double.infinity)) best['-'] = _Rival(r, i, '-', j, j);
        }
      }
      rivals.addAll(best.values);
    }
    rivals.sort((x, y) => x.cost.compareTo(y.cost));
    // The nearest of them read with a line of their own, as the asked word is.
    _Rival? nearest;
    var least = double.infinity;
    for (final r in rivals.take(WordConfig.rivals)) {
      final (word, where) = _apply(r, written, from, line);
      if (where == null) continue;
      final c = _together(word, where).fold(0.0, (a, c) => a + c) + (r.what == '-' ? WordConfig.oneLess : r.what.startsWith('+') && r.what.length > 1 ? WordConfig.oneMore : 0) +
          // The other letters are in the case they are in, whatever stands here.
          allTurned - (r.what.startsWith('+') && r.what.length > 1 ? 0 : turned[r.at]);
      if (c < least) {
        least = c;
        nearest = r;
      }
    }
    final margin = sum - least, mean = sum / n, worst = own.reduce(math.max);
    final right = margin <= WordConfig.rightMargin && mean <= WordConfig.rightMean && worst <= WordConfig.rightWorst;
    final wrong = margin > WordConfig.wrongMargin || mean > WordConfig.wrongMean || worst > WordConfig.wrongWorst;
    final answer = right ? WordAnswer.right : wrong ? WordAnswer.wrong : WordAnswer.unsure;
    final off = margin > WordConfig.rightMargin ? nearest : null;
    return WordVerdict(
      answer,
      [
        for (final (i, l) in way.spelt.indexed)
          LetterReading(
            l,
            inkOf(shares[i].$1, shares[i].$2),
            right: answer == WordAnswer.right || off?.at != i && own[i] <= WordConfig.rightWorst,
            closeness: (1 - own[i] / WordConfig.wrongWorst).clamp(0.0, 1.0),
            looksLike: answer == WordAnswer.right || off?.at != i ? null : off!.what.length > 1 || off.what == '-' ? LetterReading.notThere : off.what,
          ),
      ],
      nearest: nearest == null ? null : _apply(nearest, written, from, line).$1.join(),
      cost: mean,
      worst: worst,
      margin: margin,
      otherCase: wrong ? const [] : _otherCase(written, shares),
      read: identical(written, way.spelt) ? null : written.join(),
    );
  }

  /// The letters of the word [r] stands for, and the pieces of each.
  (List<String>, _Shares?) _apply(_Rival r, List<String> asked, List<Int32List> from, _Line? line) {
    final added = r.what.length > 1 && r.what.startsWith('+'), less = r.what == '-';
    final word = [
      ...asked.sublist(0, r.at),
      if (added) r.what.substring(1) else if (!less) r.what,
      ...asked.sublist(added ? r.at : r.at + 1),
    ];
    final head = <(int, int)>[];
    var j = r.from;
    for (var i = r.at; i > 0; i--) {
      while (from[i][j] < 0) {
        j--;
      }
      head.add((from[i][j], j));
      j = from[i][j];
    }
    final tail = _tail(added ? r.at : r.at + 1, r.to, line);
    return (word, tail == null ? null : [...head.reversed, if (!less) (r.from, r.to), ...tail]);
  }

  /// The best way to share the pieces from [at] over the letters from [i].
  _Shares? _tail(int i, int at, _Line? line) {
    final n = asked.length, m = pieces.length;
    if (i == n) return at == m ? const [] : null;
    final b = _back ??= _backward(line);
    final out = <(int, int)>[];
    var j = at;
    for (; i < n; i++) {
      while (j < m && pieces[j].link && b[i][j] == b[i][j + 1] + WordConfig.link) {
        j++;
      }
      var best = double.infinity, to = -1;
      for (var k = j + 1; k <= math.min(m, j + _most); k++) {
        if (b[i + 1][k].isInfinite) continue;
        final g = group(j, k);
        if (g == null) continue;
        final c = b[i + 1][k] + _own(g, i, line);
        if (c < best) {
          best = c;
          to = k;
        }
      }
      if (to < 0) return null;
      out.add((j, to));
      j = to;
    }
    return out;
  }

  List<Float64List>? _back;
}

class _Rival {
  const _Rival(this.cost, this.at, this.what, this.from, this.to);
  final double cost;

  /// The letter asked that differs; what stands there: another letter, "+x"
  /// one more before it, "-" none.
  final int at;
  final String what;

  /// The pieces of the letter that differs.
  final int from, to;
}

/// Pieces read as one letter: the distance of the whole to a letter, and of
/// the body without what lies over it, or under it, worked out when asked.
class _Group {
  _Group(this._judge, this._seen, this.ink, this.box, this._whole, this.above, this._under, this.below, this._over, this.cuts);
  final LatinWordJudge _judge;

  /// The same ink, when it can only be one of [letters].
  _Group among(List<String> letters) => _Group(_judge, _judge._seen(letters), ink, box, _whole, above, _under, below, _over, cuts);

  final List<int> _seen;
  final List<List<P2>> ink;
  final Bounds box;
  final ElasticInk _whole;
  final ElasticInk? _under, _over;
  final SplitInk? above, below;

  /// What the cuts that set it free cost.
  final double cuts;

  late final _d = List.generate(3, (_) => Float64List(_judge._letters.names.length)..fillRange(0, _judge._letters.names.length, -1));
  double _of(int which, ElasticInk? ink, int letter) {
    if (ink == null) return WordConfig.most;
    final d = _d[which][letter];
    return d >= 0 ? d : _d[which][letter] = _cost(which, ink, letter);
  }

  final List<Float64List?> _looks = List.filled(3, null);

  /// Both opinions of one shape: how far it is from people's letters, and how
  /// surely the net tells it from the others.
  double _cost(int which, ElasticInk ink, int letter) {
    final net = _judge.net, name = _judge._letters.names[letter];
    final strokes = which == 0 ? this.ink : which == 1 ? above!.body : below!.body;
    final out = _looks[which] ??= () {
      final o = net.read(LetterNet.look(ink, strokes));
      final top = _seen.fold(double.negativeInfinity, (a, k) => math.max(a, o[k]));
      final all = top + math.log(_seen.fold(0.0, (a, k) => a + math.exp(o[k] - top)));
      for (var k = 0; k < o.length; k++) {
        o[k] = math.max(0, all - o[k]);
      }
      return o;
    }();
    var sure = out[net.names.indexOf(name)];
    // C and c are one shape: their height tells them apart.
    final small = name.toLowerCase();
    if (small != name && 'ckopsuvwxz'.contains(small)) sure = math.min(sure, out[net.names.indexOf(small)]);
    // What the net rules out need not be measured, which is most.
    final far = sure > WordConfig.ruledOut ? WordConfig.farthest : _judge._letters.distance(ink, letter);
    return WordConfig.perDistance * far + WordConfig.perNet * math.min(sure, WordConfig.mostNet);
  }

  double whole(int letter) => _of(0, _whole, letter);
  double underMark(int letter) => _of(1, _under, letter);
  double overMark(int letter) => _of(2, _over, letter);

  final Map<List<List<P2>>, Bounds> _boxes = Map.identity();
  Bounds boxOf(List<List<P2>> ink) => _boxes.putIfAbsent(ink, () => Bounds.of(ink.expand((s) => s))!);
  Bounds bodyBox(SplitInk s) => boxOf(s.body);
  double sizeOf(SplitInk s) {
    final b = bodyBox(s);
    return math.max(b.width, b.height);
  }
}
