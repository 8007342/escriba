/// Print words put together from one real person's letters
/// (openspec change `r2-latin-words`, D3). Nobody wrote them as words: the
/// letters are real, the spacing, size and line are drawn at random.
library;

import 'dart:math' as math;

import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/latin_marks.dart';

import 'uji.dart';

/// The letters of one writer: the inks of each.
typedef Hand = Map<String, List<List<List<P2>>>>;

/// [samples] by writer, with the letters the donors did not collect.
Map<String, Hand> handsOf(Iterable<UjiSample> samples) {
  final out = <String, Hand>{};
  for (final s in [...samples, ...putTogether(samples), ...composed(samples)]) {
    ((out[s.writer] ??= {})[s.char] ??= []).add(s.strokes);
  }
  return out;
}

Bounds _box(Iterable<List<P2>> ink) => Bounds.of(ink.expand((s) => s))!;

/// More letters made of one writer's own ink: ć ë ï ã õ č š ž ă and the
/// macrons with a mark of theirs over the letter, ș ț with their comma under
/// it, đ with a bar, œ and æ of two letters touching, ß of a stem and a 3.
List<UjiSample> composed(Iterable<UjiSample> samples) {
  final by = <(String, int), Map<String, UjiSample>>{};
  for (final s in samples) {
    (by[(s.writer, s.session)] ??= {})[s.char] = s;
  }
  final out = <UjiSample>[];
  for (final set in by.values) {
    void add(UjiSample from, String char, List<List<P2>> ink) => out.add(UjiSample(char, from.writer, from.session)..strokes.addAll(ink));
    List<List<P2>>? markOf(String of) => set[of] == null ? null : splitMark(set[of]!.strokes)?.mark;
    List<List<P2>>? bodyOf(String of) => 'ij'.contains(of) && set[of] != null ? splitMark(set[of]!.strokes)?.body : set[of]?.strokes;

    /// [mark] over [base], [wide] of the letter's size at most.
    void over(String base, String char, List<List<P2>>? mark, {double? wide}) {
      final body = bodyOf(base);
      if (body == null || mark == null) return;
      final b = _box(body), m = _box(mark);
      final size = math.max(m.width, m.height);
      final k = wide == null || size <= 0 ? 1.0 : wide * math.max(b.width, b.height) / size;
      add(set[base]!, char, [
        ...body,
        for (final l in mark) [for (final p in l) P2(b.centerX + (p.x - m.centerX) * k, b.minY - 0.9 - (m.maxY - p.y) * k)],
      ]);
    }

    // Turned a quarter, the point of "<" and the back of "(" are below.
    List<List<P2>>? turned(String of) => set[of] == null ? null : [for (final l in set[of]!.strokes) [for (final p in l) P2(-p.y, -p.x)]];
    over('c', 'ć', markOf('á'));
    over('e', 'ë', markOf('ü'));
    over('i', 'ï', markOf('ü'));
    over('a', 'ã', markOf('ñ'));
    over('o', 'õ', markOf('ñ'));
    for (final (b, c) in const [('c', 'č'), ('s', 'š'), ('z', 'ž')]) {
      over(b, c, turned('<'), wide: 0.5);
    }
    over('a', 'ă', turned('('), wide: 0.6);
    for (final (b, c) in const [('a', 'ā'), ('e', 'ē'), ('i', 'ī'), ('o', 'ō')]) {
      over(b, c, set['-']?.strokes, wide: 0.6);
    }
    if (set[','] case final comma?) {
      for (final (base, char) in const [('s', 'ș'), ('t', 'ț')]) {
        final l = set[base];
        if (l == null) continue;
        final b = _box(l.strokes), h = _box(comma.strokes), k = 0.35 * 5 / math.max(h.height, 0.2);
        add(l, char, [
          ...l.strokes,
          for (final s in comma.strokes) [for (final p in s) P2(b.centerX + (p.x - h.centerX) * k, b.maxY + 0.7 + (p.y - h.minY) * k)],
        ]);
      }
    }
    if ((set['d'], set['-']) case (final d?, final bar?)) {
      final b = _box(d.strokes), h = _box(bar.strokes);
      // Across the stem, a fifth of the way down.
      final top = [for (final p in d.strokes.expand((s) => s)) if (p.y < b.minY + 0.35 * b.height) p.x];
      final x = top.reduce((a, c) => a + c) / top.length, k = 0.5 * b.height / math.max(h.width, 0.5);
      add(d, 'đ', [
        ...d.strokes,
        for (final s in bar.strokes) [for (final p in s) P2(x + (p.x - h.centerX) * k, b.minY + 0.2 * b.height + (p.y - h.centerY) * k)],
      ]);
    }
    for (final (first, char) in const [('o', 'œ'), ('a', 'æ')]) {
      if ((set[first], set['e']) case (final a?, final e?)) {
        final b = _box(a.strokes), h = _box(e.strokes);
        add(a, char, [...a.strokes, for (final s in e.strokes) [for (final p in s) P2(p.x - h.minX + b.maxX - 0.3, p.y)]]);
      }
    }
    if (set['3'] case final three?) {
      // Up the stem, then a 3 against it, in one stroke.
      final h = _box(three.strokes);
      final line = [for (final s in three.strokes) ...s];
      final foot = P2(h.minX - 0.15 * h.width, h.maxY + 0.05 * h.height);
      final head = P2(h.minX - 0.05 * h.width, h.minY + 0.2 * h.height);
      add(three, 'ß', [
        [for (var i = 0; i <= 10; i++) foot + (head - foot) * (i / 10), ...line],
      ]);
    }
  }
  return out;
}

/// A word of print letters.
class PrintWord {
  PrintWord(this.writer, this.word, this.strokes, {required this.touching});
  final String writer, word;

  /// In millimetres, in the order written.
  final List<List<P2>> strokes;

  /// How many letters the pen ran on into without being lifted.
  final int touching;
}

double _normal(math.Random r) => math.sqrt(-2 * math.log(1 - r.nextDouble())) * math.cos(2 * math.pi * r.nextDouble());

/// [word] by [writer] in [hand], or null when a letter is missing. On top of
/// what the letters bring from their boxes: a gap of the word's own, uneven,
/// down to letters that touch; letters of uneven size and height; a line that
/// climbs or falls; dots and bars left to the end; and in one word of four,
/// letters joined without lifting the pen where one ends beside the next.
PrintWord? printWord(String word, String writer, Hand hand, math.Random r) {
  const xHeight = 5.2, line = 12.7;
  final chars = [for (final c in word.runes) String.fromCharCode(c)];
  final gap = (0.02 + 0.4 * r.nextDouble() * r.nextDouble() + 0.1 * r.nextDouble()) * xHeight;
  final climb = 0.03 * _normal(r), lean = 0.06 * _normal(r), grow = 0.03 * _normal(r);
  final late = r.nextDouble() < 0.3, joins = r.nextDouble() < 0.25;
  final strokes = <List<P2>>[], marks = <List<P2>>[];
  var x = 0.0, touching = 0;
  for (final (i, c) in chars.indexed) {
    final all = hand[c];
    if (all == null) return null;
    final ink = all[r.nextInt(all.length)];
    final b = _box(ink), size = math.exp(0.06 * _normal(r) + grow * (i - chars.length / 2) / 3), drop = 0.045 * xHeight * _normal(r);
    List<P2> put(List<P2> l) => [
      for (final p in l)
        () {
          final y = (p.y - line) * size;
          final at = x + (p.x - b.minX) * size - lean * y;
          return P2(at, y + drop + climb * at);
        }(),
    ];
    final longest = ink.map(pathLength).reduce(math.max);
    // A dot, an accent or a crossbar made after the letter's body.
    bool isLate(int k) => late && k > 0 && pathLength(ink[k]) < 0.45 * longest;
    final body = [for (final (k, l) in ink.indexed) if (!isLate(k)) put(l)];
    final shift = 0.08 * xHeight * _normal(r);
    final after = [for (final (k, l) in ink.indexed) if (isLate(k)) [for (final p in put(l)) P2(p.x + shift, p.y)]];
    if (joins && strokes.isNotEmpty && r.nextDouble() < 0.4) {
      final from = strokes.last, to = body.first, a = _box([from]), z = _box([to]);
      if (from.last.x > a.minX + 0.6 * a.width && to.first.x < z.minX + 0.4 * z.width && a.width > 0.5 && !after.contains(from)) {
        final p = from.last, q = to.first;
        strokes.last = [...from, for (var t = 1; t < 6; t++) p + (q - p) * (t / 6), ...to];
        body.removeAt(0);
        touching++;
      }
    }
    strokes.addAll(body);
    marks.addAll(after);
    x += b.width * size + math.max(-0.05 * xHeight, gap * (1 + 0.45 * _normal(r)) + 0.03 * xHeight * _normal(r));
  }
  return PrintWord(writer, word, [...strokes, ...marks], touching: touching);
}

/// Letters one is easily read as: the hardest wrong words.
const alike = {
  'a': 'dou', 'b': 'hl', 'c': 'eo', 'd': 'a', 'e': 'cl', 'f': 't', 'g': 'yq', 'h': 'nb', 'i': 'lj', 'j': 'iy', 'k': 'h', 'l': 'ie', 'm': 'nw', //
  'n': 'hmru', 'o': 'ac', 'p': 'g', 'q': 'g', 'r': 'nv', 's': 'r', 't': 'lf', 'u': 'nv', 'v': 'ur', 'w': 'u', 'x': 'v', 'y': 'gj', 'z': 'x', //
};

/// The ways a word is written wrong.
enum Slip { right, alike, random, dropped, doubled, accent, another }

/// The word asked while [word] was written, for each slip that can be made in
/// it. "Dropped" is a letter the learner left out, "doubled" one written
/// twice.
Map<Slip, String> askedFor(String word, List<String> others, List<String> letters, math.Random r) {
  final cs = [for (final c in word.runes) String.fromCharCode(c)];
  String swap(int at, String c) => ([...cs]..[at] = c).join();
  final plain = [for (final (i, c) in cs.indexed) if (alike.containsKey(c)) i];
  final marked = [for (final (i, c) in cs.indexed) if (markedLetter(c) != null) i];
  final twice = [for (var i = 1; i < cs.length; i++) if (cs[i] == cs[i - 1]) i];
  final at = r.nextInt(cs.length);
  final out = <Slip, String>{
    Slip.right: word,
    if (plain.isNotEmpty)
      Slip.alike: () {
        final i = plain[r.nextInt(plain.length)], of = alike[cs[i]]!;
        return swap(i, of[r.nextInt(of.length)]);
      }(),
    Slip.random: swap(at, letters[r.nextInt(letters.length)]),
    Slip.dropped: ([...cs]..insert(r.nextInt(cs.length + 1), letters[r.nextInt(letters.length)])).join(),
    if (twice.isNotEmpty) Slip.doubled: ([...cs]..removeAt(twice[r.nextInt(twice.length)])).join(),
    if (marked.isNotEmpty) Slip.accent: () {
      final i = marked[r.nextInt(marked.length)];
      return swap(i, markedLetter(cs[i])!.base);
    }(),
    Slip.another: others[r.nextInt(others.length)],
  };
  return {for (final e in out.entries) if (e.key == Slip.right || e.value != word) e.key: e.value};
}

/// [word] with one of its letters written twice.
String doubled(String word, math.Random r) {
  final cs = [for (final c in word.runes) String.fromCharCode(c)], at = r.nextInt(cs.length);
  return ([...cs]..insert(at, cs[at])).join();
}
