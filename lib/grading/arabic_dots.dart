/// The dots of Arabic letters as people write them (`r4-marks`): how many a
/// stroke or a few strokes stand for, and which strokes they are. Pure Dart.
library;

import 'dart:math' as math;

import 'geometry/geometry.dart';

/// Dots of every dotted Arabic letter: how many, and whether above it. The
/// spelling is the truth a rendering can only approximate: dots merge with
/// each other or with a letter, and a small ة looks like a dot pair.
const Map<String, (int, bool)> kArabicDots = {
  'ب': (1, false), 'ي': (2, false), 'ج': (1, false), 'پ': (3, false), 'چ': (3, false),
  'ت': (2, true), 'ث': (3, true), 'ن': (1, true), 'خ': (1, true), 'ذ': (1, true), 'ز': (1, true),
  'ش': (3, true), 'ض': (1, true), 'ظ': (1, true), 'غ': (1, true), 'ف': (1, true), 'ق': (2, true),
  'ة': (2, true), 'ژ': (3, true),
};

/// Sizes are shares of the letter size (em).
abstract final class DotSizes {
  /// A longer stroke is part of a letter.
  static const most = 0.34;

  /// Up to this a stroke is one dot; a longer one may be a dash for two.
  static const tap = 0.075;

  /// A longer dash stands for two dots at least.
  static const pair = 0.19;

  /// A dot drawn as a circle is no larger.
  static const circle = 0.12;

  /// A bent or closed stroke of this size may stand for three.
  static const caret = 0.1;

  /// Further from their place than this, dots belong to something else.
  static const reach = 0.55;
}

bool isArabic(String word) => word.runes.any((r) => r >= 0x0621 && r <= 0x06D3);

/// [word] with every letter on the line: fonts set ي on top of ح in ريح, and
/// many hands write them side by side. (A joiner keeps the letters joined and
/// stops the font from stacking them.)
String flatForm(String word) {
  const ends = 'اأإآدذرزژوؤىةء', after = 'ء';
  final out = StringBuffer(), runes = [for (final r in word.runes) String.fromCharCode(r)];
  for (final (i, c) in runes.indexed) {
    out.write(c);
    final next = runes.elementAtOrNull(i + 1);
    if (next == null || !isArabic(c) || !isArabic(next) || ends.contains(c) || next == after) continue;
    // لا is one shape in every hand.
    if (c == 'ل' && 'اأإآ'.contains(next)) continue;
    out.write('\u200D');
  }
  return '$out';
}

/// The mark (1 to 7) the letter at [place] of a word is drawn with in a
/// rendering that says whose ink is whose.
int letterTint(int place) => place % 7 + 1;

/// Letters with one body, told apart by their dots alone, where the line goes on
/// after them, and where it does not.
const _inside = ['بتثپني', 'فق'], _anywhere = ['بتثپ', 'جحخچ', 'دذ', 'رزژ', 'سش', 'صض', 'طظ', 'عغ', 'هة'];

/// Whether [a] and [b] have one body, so that only their dots can tell them
/// apart. [last]: nothing follows them.
bool sameBody(String a, String b, {required bool last}) =>
    [..._anywhere, if (!last) ..._inside].any((f) => f.contains(a) && f.contains(b));

double _extent(List<P2> s) {
  final b = Bounds.of(s);
  return b == null ? 0 : math.max(b.width, b.height);
}

/// Whether [s] is a dot drawn as a small circle: no letter has such a piece.
bool isCircle(List<P2> s, double em) {
  final e = _extent(s), b = Bounds.of(s);
  return b != null && e <= DotSizes.circle * em && pathLength(s) > 1.15 * e &&
      math.min(b.width, b.height) > 0.6 * e && s.first.distanceTo(s.last) < 0.5 * e;
}

/// The fewest and the most dots one stroke can stand for, in a letter of size
/// [em].
(int, int) dotsInStroke(List<P2> s, double em) {
  final e = _extent(s) / em;
  if (e <= DotSizes.tap) return (1, 1);
  if (e > DotSizes.pair) return (2, 3);
  if (isCircle(s, em)) return (1, 1);
  final bent = pathLength(s) > 1.15 * e * em;
  // A caret or a small triangle, not a dash.
  return (1, e > DotSizes.caret && bent ? 3 : 2);
}

/// Whether [strokes] are the [n] dots of one letter. Of several strokes each
/// is one dot, but for a dash with a dot, which are three.
bool areDots(List<List<P2>> strokes, int n, double em) {
  if (strokes.length == 1) {
    final (least, most) = dotsInStroke(strokes.single, em);
    return n >= least && n <= most;
  }
  if (strokes.length == n) return true;
  if (strokes.length != 2 || n != 3) return false;
  final a = _extent(strokes.first) / em, b = _extent(strokes.last) / em;
  return math.max(a, b) > DotSizes.caret && math.max(a, b) > 1.8 * math.min(a, b);
}

/// How many dots [strokes] most likely are where [want] belong.
int countOfDots(List<List<P2>> strokes, int want, double em) {
  if (strokes.isEmpty) return 0;
  if (areDots(strokes, want, em)) return want;
  if (strokes.length > 1) return strokes.length;
  final (least, most) = dotsInStroke(strokes.single, em);
  return want.clamp(least, most);
}

/// The places in [strokes] of the dots of one letter: what is small enough and
/// no piece of the letter itself. [body]: the size of the model's letter
/// without its dots, [em]: its letter size, in the strokes' measure.
Set<int> dotStrokesOf(List<List<P2>> strokes, Bounds body, double em) {
  if (strokes.length < 2) return const {};
  var longest = 0;
  for (var i = 1; i < strokes.length; i++) {
    if (pathLength(strokes[i]) > pathLength(strokes[longest])) longest = i;
  }
  // The learner's letter size, by what surely is letter.
  final size = math.max(body.width, body.height);
  double unit(Iterable<int> letter) => em * (_extent([for (final i in letter) ...strokes[i]]) / size).clamp(0.5, 2.0);
  var dots = <int>{};
  for (var pass = 0; pass < 2; pass++) {
    final one = unit([for (var i = 0; i < strokes.length; i++) if (!dots.contains(i) && (pass > 0 || i == longest)) i]);
    dots = {
      for (final (i, s) in strokes.indexed)
        if (i != longest && _extent(s) <= DotSizes.most * one && !_joins(s, strokes[longest], one)) i,
    };
  }
  return dots;
}

/// [dots] of [strokes] without the pieces of a letter written in several
/// strokes: too large for a tap, and on a stroke of the letter (ش, ظ). Only when
/// there are more than the [want] dots.
Set<int> withoutPieces(List<List<P2>> strokes, Set<int> dots, int want, double em) {
  final left = {...dots};
  bool enough() => areDots([for (final i in left) strokes[i]], want, em);
  while (left.length > 1 && !enough()) {
    final piece = left.where((i) =>
        _extent(strokes[i]) > DotSizes.tap * em && !isCircle(strokes[i], em) &&
        strokes.indexed.any((o) => !left.contains(o.$1) && strokes[i].any((p) => o.$2.any((q) => q.distanceTo(p) < 0.1 * em)))).firstOrNull;
    if (piece == null) return dots;
    left.remove(piece);
  }
  return enough() ? left : dots;
}

/// Whether [s] is the other half of the letter [body]: too large for a dot, and
/// one of its ends on the letter.
bool _joins(List<P2> s, List<P2> body, double em) =>
    _extent(s) > DotSizes.caret * em &&
    [s.first, s.last].any((p) => body.any((q) => q.distanceTo(p) < 0.04 * em));
