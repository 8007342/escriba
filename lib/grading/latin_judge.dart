/// The judge of single Latin letters (openspec change `nf-latin-letters`):
/// a letter is right when it is that letter in some real person's hand, not
/// when it copies one font. Pure Dart; the letters come from
/// `assets/grading/latn-uji.bin`, written by `tool/uji/import.dart`.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'elastic.dart';
import 'geometry/geometry.dart';
import 'latin_marks.dart';

abstract final class LatinJudgeConfig {
  /// Off: Latin letters are judged against the model font, as before.
  static const enabled = true;

  static const asset = 'assets/grading/latn-uji.bin';

  /// A letter this close to the model shown is right whatever the order and
  /// number of its strokes: somebody drew the model.
  static const copied = 0.85;

  /// The print models a letter's marks and quality may be measured against
  /// beside the one shown: style key and font.
  static const forms = {'latn-print': 'NotoSans', 'latn-school': 'Kalam'};

  /// A joined hand of the schools, which few of the judge's writers used.
  static bool taught(String? style) => style == 'latn-cursive';
}

/// What the judge says of one letter.
class LetterVerdict {
  const LetterVerdict({required this.right, required this.distance, this.looksLike, this.nearer});

  final bool right;

  /// To the nearest letter of the kind asked, [ElasticConfig.absolute] or
  /// more when the ink is not near it.
  final double distance;

  /// Another letter that is nearer than the one asked (also said of a right
  /// one, which may be "nearly the nearest").
  final String? looksLike;

  /// How sure [looksLike] is, as far as it was measured: its distance over
  /// that of the letter asked, and over the limit.
  final ({double ratio, double distance})? nearer;

  /// How near it is, 1 (a letter somebody wrote) to 0.7 (just near enough).
  double get closeness => 1 - 0.3 * (distance / ElasticConfig.absolute).clamp(0.0, 1.0);
}

/// Real people's letters, and the verdicts read off them.
class LatinJudge {
  LatinJudge(this._letters);

  /// Reads the file [encode] writes.
  factory LatinJudge.parse(ByteData data) {
    if (data.getUint32(0) != _magic) throw const FormatException('not a file of letters');
    final letters = <String, Float64List>{};
    var at = 5;
    const n = ElasticConfig.points;
    for (var k = data.getUint8(4); k > 0; k--) {
      final letter = String.fromCharCode(data.getUint16(at)), count = data.getUint16(at + 2);
      at += 4;
      final all = Float64List(count * n * 4);
      for (var i = 0; i < count; i++, at += n * 2) {
        final start = at;
        all.setAll(
          i * n * 4,
          withDirections(n, (p) => data.getInt8(start + p * 2) / _unit, (p) => data.getInt8(start + p * 2 + 1) / _unit),
        );
      }
      letters[letter] = all;
    }
    return LatinJudge(letters);
  }

  /// The file: a magic number and the number of letters, then for each its
  /// code unit, how many people's inks follow, and their points as signed
  /// bytes.
  static Uint8List encode(Map<String, List<ElasticInk>> letters) {
    final out = BytesBuilder();
    void u16(int v) => out.add([v >> 8, v & 255]);
    out.add(ascii.encode('ESL1'));
    out.addByte(letters.length);
    letters.forEach((letter, inks) {
      u16(letter.codeUnitAt(0));
      u16(inks.length);
      for (final ink in inks) {
        for (var i = 0; i < ElasticConfig.points; i++) {
          out.addByte((ink[i * 4] * _unit).round().clamp(-127, 127) & 255);
          out.addByte((ink[i * 4 + 1] * _unit).round().clamp(-127, 127) & 255);
        }
      }
    });
    return out.toBytes();
  }

  static const _magic = 0x45534C31, _unit = 254.0;

  /// An i without its dot: the body of í, î and ï.
  static const dotless = 'ı';

  /// Per letter, the prepared points of all its inks.
  final Map<String, Float64List> _letters;

  /// The prepared inks of each letter, for the judge of words.
  Map<String, Float64List> get inks => _letters;

  /// How many inks the judge knows for [letter].
  int count(String letter) => (_letters[letter]?.length ?? 0) ~/ _size;

  static const _size = ElasticConfig.points * 4;

  /// Whether [letter] can be judged at all.
  bool knows(String letter) => letter != dotless && _letters.containsKey(letter) || _letters.containsKey(markedLetter(letter)?.base);

  /// Judges [strokes] as [asked]. [competitors] are the other letters of the
  /// track: an é is no e where é is a letter too. Null: this letter, or this
  /// ink, is not for this judge (ß; a ç written in one stroke).
  ///
  /// [absolute] and [ratio] are how far the letter may be, and how much
  /// farther than the nearest ([ElasticConfig]).
  LetterVerdict? judge(
    List<List<P2>> strokes,
    String asked, {
    Iterable<String> competitors = const [],
    double absolute = ElasticConfig.absolute,
    double ratio = ElasticConfig.ratio,
  }) {
    LetterVerdict nearest(List<List<P2>> ink, String letter) => _nearest(ink, letter, absolute, ratio);
    final ink = [for (final s in strokes) if (s.isNotEmpty) s];
    if (ink.isEmpty) return null;
    final marked = markedLetter(asked);
    if (marked != null) {
      if (!_letters.containsKey(marked.base)) return null;
      final split = splitFor(ink, marked.mark);
      if (split == null) {
        // Marks under a letter are often joined to it; one over it is not.
        if (marked.mark == LatinMark.cedilla || marked.mark == LatinMark.comma) return null;
        final plain = nearest(ink, marked.base);
        return LetterVerdict(
          right: false,
          distance: ElasticConfig.absolute,
          looksLike: plain.right ? marked.base : plain.looksLike,
        );
      }
      final v = nearest(split.body, marked.base == 'i' ? dotless : marked.base);
      if (!v.right || isMark(marked.mark, split.mark, _sizeOf(split.body))) return v;
      return LetterVerdict(right: false, distance: v.distance, looksLike: _withMark(marked.base, split, competitors));
    }
    if (asked == dotless || !_letters.containsKey(asked)) return null;
    final v = nearest(ink, asked);
    final other = _markedAs(ink, asked, competitors);
    return other == null ? v : LetterVerdict(right: false, distance: v.distance, looksLike: other);
  }

  /// The letter among [letters] that [ink] is, read as a letter and a mark:
  /// an é is no e, and no i either. Null: none, or nothing lies apart.
  String? _markedAs(List<List<P2>> ink, String asked, Iterable<String> letters) {
    for (final below in [false, true]) {
      final split = splitMark(ink, below: below);
      if (split == null) continue;
      final written = prepareElastic(split.body);
      if (written == null) continue;
      final near = _rank([written], null, ElasticConfig.absolute).letter;
      // Without its dot an i is an l; a j is close to both.
      final base = near == dotless || near == 'l' ? 'i' : near;
      if (base == null || asked == 'j' && base == 'i') continue;
      // A dash often stands for the dot of an i.
      if (asked == 'i' && base == 'i' && _sizeOf(split.mark) < 0.45 * _sizeOf(split.body)) continue;
      final other = _withMark(base, split, letters, below: below);
      if (other != null) return other;
    }
    return null;
  }

  /// The letter of [letters] that is [base] with the mark of [split].
  static String? _withMark(String base, SplitInk split, Iterable<String> letters, {bool below = false}) {
    final size = _sizeOf(split.body);
    for (final l in letters) {
      final m = markedLetter(l);
      if (m == null || m.base != base || (m.mark == LatinMark.cedilla || m.mark == LatinMark.comma) != below) continue;
      if (isMark(m.mark, split.mark, size)) return l;
    }
    return null;
  }

  static double _sizeOf(List<List<P2>> ink) {
    final b = Bounds.of(ink.expand((s) => s))!;
    return math.max(b.width, b.height);
  }

  /// [ink] against every letter: right when [asked] is nearly the nearest.
  /// People who learned to write in another script order and turn the strokes
  /// their own way, so an ink of up to three strokes is then tried in every
  /// order and direction; there [asked] must be the nearest of all.
  LetterVerdict _nearest(List<List<P2>> ink, String asked, double absolute, double ratio) {
    final written = prepareElastic(ink);
    if (written == null) return LetterVerdict(right: false, distance: absolute);
    final first = _rank([written], asked, absolute);
    if (first.own <= absolute && first.own <= ratio * first.other) {
      return LetterVerdict(right: true, distance: first.own, looksLike: first.own > first.other ? first.letter : null);
    }
    if (ink.length <= 3) {
      // It must beat what the ink is nearest to as written, too.
      final any = _rank([for (final o in _orders(ink)) ?prepareElastic(o)], asked, math.min(first.other, absolute));
      if (any.own.isFinite && any.own <= any.other) return LetterVerdict(right: true, distance: any.own);
    }
    return LetterVerdict(
      right: false,
      distance: math.max(first.own, absolute),
      looksLike: first.letter,
      nearer: first.letter == null
          ? null
          : (
              ratio: first.own.isFinite ? first.other / first.own : first.other / ElasticConfig.absolute,
              distance: first.other / ElasticConfig.absolute,
            ),
    );
  }

  /// The distance of the nearest of [inks] to [asked] when within [limit],
  /// and to the nearest other letter when that is nearer still, or [asked]
  /// is not within the limit. Everything else is infinite, given up early.
  /// [asked] null: the nearest letter of all.
  ({double own, double other, String? letter}) _rank(List<ElasticInk> inks, String? asked, double limit) {
    var own = double.infinity, other = double.infinity;
    String? letter;
    if (_letters[asked] case final mine?) {
      for (final ink in inks) {
        own = math.min(own, _distance(ink, mine, limit, own));
      }
    }
    if (own.isInfinite && inks.length > 1) return (own: own, other: other, letter: null);
    for (final MapEntry(key: l, value: all) in _letters.entries) {
      if (l == asked || l == dotless && asked != null || asked == dotless && 'ijl'.contains(l)) continue;
      for (final ink in inks) {
        final d = _distance(ink, all, math.min(own, limit), other);
        if (d < other) {
          other = d;
          letter = l;
        }
      }
    }
    return (own: own, other: other, letter: letter);
  }

  static double _distance(ElasticInk ink, Float64List all, double limit, double best) {
    var d = math.min(limit, best);
    var found = double.infinity;
    for (var at = 0; at < all.length; at += _size) {
      final x = elasticDistance(ink, all, at: at, limit: d);
      if (x <= d) d = found = x;
    }
    return found;
  }

  static List<List<List<P2>>> _orders(List<List<P2>> ink) {
    if (ink.isEmpty) return const [[]];
    return [
      for (var i = 0; i < ink.length; i++)
        for (final rest in _orders([...ink]..removeAt(i))) ...[
          [ink[i], ...rest],
          [ink[i].reversed.toList(), ...rest],
        ],
    ];
  }
}
