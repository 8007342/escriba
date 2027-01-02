/// The strokes of a whole word, from those of its letters (`r2-word-strokes`
/// D1).
library;

import 'package:flutter/painting.dart';

/// The strokes of [text], each letter's (or with [whole] words each word's) moved to where [font] draws the
/// letter in the word, in the em square centred on the word; with the index
/// of each letter's first stroke.
///
/// [letters]: the strokes of every one of them but the spaces, in order, each
/// in the em square centred on itself. The page draws its models with
/// a [TextPainter] too, so kerning and widths are the same.
({List<List<Offset>> strokes, List<int> starts}) composeWord(
  String text,
  List<List<List<Offset>>> letters, {
  required String font,
  required TextDirection direction,
  bool whole = false,
}) {
  const em = 100.0;
  TextPainter lay(String t) =>
      TextPainter(text: TextSpan(text: t, style: TextStyle(fontFamily: font, fontSize: em, height: 1)), textDirection: direction)..layout();
  final word = lay(text);
  final strokes = <List<Offset>>[];
  final starts = <int>[];
  var at = 0, n = 0;
  for (final g in whole ? RegExp('[^ ]+| ').allMatches(text).map((m) => m[0]!) : text.runes.map(String.fromCharCode)) {
    final end = at + g.length;
    if (g != ' ') {
      final own = lay(g);
      final box = word.getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: end)).map((b) => b.toRect()).reduce((a, b) => a.expandToInclude(b));
      // Kerning moves the letter after, so a box may be narrower than its
      // letter on the far side.
      final middle = direction == TextDirection.ltr ? box.left + own.width / 2 : box.right - own.width / 2;
      own.dispose();
      final by = Offset((middle - word.width / 2) / em, 0);
      starts.add(strokes.length);
      for (final s in letters[n++]) {
        strokes.add([for (final p in s) p + by]);
      }
    }
    at = end;
  }
  word.dispose();
  return (strokes: strokes, starts: starts);
}

/// Strokes that lie in the square cell of a letter of [font], moved to its em
/// square. The cell has a tenth of its side around the letter, and the font's
/// line in the middle; the em square has the baseline 0.88 em below its top.
List<List<Offset>> cellToEm(List<List<Offset>> strokes, String font) {
  final line = TextPainter(text: TextSpan(text: '가', style: TextStyle(fontFamily: font, fontSize: 100)), textDirection: TextDirection.ltr)..layout();
  final baseline = line.computeDistanceToActualBaseline(TextBaseline.alphabetic) / line.height;
  line.dispose();
  final by = Offset(0, 0.88 - baseline);
  return [
    for (final s in strokes) [for (final p in s) (p - const Offset(0.1, 0.1)) / 0.8 + by],
  ];
}
