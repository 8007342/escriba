/// How the letters of an Arabic word join: its connected pieces, the forms
/// its letters take, and the one-line movement hint of a card.
///
/// The hints carry the few ideas English handwriting shares with Arabic
/// (docs/research/arabic-stroke-order/cursive-bridge.md): a word is a line
/// that is dotted afterwards, letters reach for their neighbours, and the pen
/// lifts at fixed places. They name habits every writer of print has too, so
/// nobody needs to know cursive.
library;

/// Letters that join the letter before them but never the one after.
const _neverForward = 'اأإآٱدذرزوؤىة';
const _hamza = 'ء';

/// Letters with dots.
const _dotted = 'بتثجخذزشضظغفقنية';

/// Letters that are one small tooth inside a word, told apart by dots alone.
const _teeth = 'بتثنيئ';

/// Letters whose bowl or tail shows only when nothing follows.
const _tailed = 'بتثنيسشصضجحخعغقلمىئ';

/// Letters whose core changes with the position, not just its arms.
const _changing = 'عغهك';

bool _isArabic(String c) => c.runes.every((r) => r >= 0x0621 && r <= 0x06D3);

/// The connected pieces of [text], in writing order: the pen lifts between
/// them. Spaces separate pieces and belong to none.
List<String> arabicPieces(String text) {
  final out = <String>[];
  var piece = '';
  void flush() {
    if (piece.isNotEmpty) out.add(piece);
    piece = '';
  }

  for (final r in text.runes) {
    final c = String.fromCharCode(r);
    if (c == ' ') {
      flush();
    } else if (c == _hamza) {
      flush();
      out.add(c);
    } else {
      piece += c;
      if (_neverForward.contains(c)) flush();
    }
  }
  flush();
  return out;
}

/// The joined forms in [text], as `letter:i` (initial), `letter:m` (medial)
/// or `letter:f` (final). A letter standing alone has the shape its own card
/// taught, so it is not listed.
Set<String> arabicJoinedForms(String text) {
  final out = <String>{};
  for (final p in arabicPieces(text)) {
    final l = [for (final r in p.runes) String.fromCharCode(r)];
    if (l.length < 2 || !l.every(_isArabic)) continue;
    for (var i = 0; i < l.length; i++) {
      out.add('${l[i]}:${i == 0 ? 'i' : i == l.length - 1 ? 'f' : 'm'}');
    }
  }
  return out;
}

/// What the hand does in [text], in one line. [first]: the learner traces it
/// (how the line runs); otherwise they copy it (what to look at).
String? arabicMovementHint(String text, {required bool first}) {
  final letters = [
    for (final r in text.runes)
      if (r != 0x20) String.fromCharCode(r),
  ];
  if (letters.isEmpty || !letters.every(_isArabic)) return null;
  final dots = letters.any(_dotted.contains);
  if (letters.length == 1) {
    final c = letters.single;
    if (first && dots) {
      return 'the line first, then its dots, like dotting an i. Here the dots are the letter';
    }
    if (!first && _neverForward.contains(c) && c != 'ى' && c != 'ة') {
      return '$c never holds on to the next letter: the pen lifts after it';
    }
    return null;
  }
  final pieces = arabicPieces(text);
  if (first) {
    if (pieces.length == 1) {
      return dots
          ? 'one joined line from right to left, then go back and dot it, like your i’s'
          : 'one joined line, from right to left';
    }
    if (pieces.length == letters.length) return 'no letter joins the next here: ${pieces.length} separate shapes';
    final breaks = <String>{
      for (final p in pieces.take(pieces.length - 1)) p.substring(p.length - 1),
    };
    // The letter is followed by Latin text, never by a digit or the end: a
    // number beside it would be drawn on its wrong side.
    return '${pieces.length} pieces: the pen lifts after ${breaks.join(' and ')} here${dots ? ', dots come last' : ''}';
  }
  final joined = pieces.where((p) => p.length > 1).toList();
  if (joined.isEmpty) return 'every letter stands alone, as in print';
  for (final p in joined) {
    // A tooth is a non-final letter of a piece; the last one has its tail.
    final body = p.substring(0, p.length - 1);
    for (var i = 1; i < body.length; i++) {
      if (_teeth.contains(body[i]) && _teeth.contains(body[i - 1])) {
        return 'small bumps in a row: only the dots tell them apart';
      }
    }
  }
  for (final p in joined) {
    for (final c in p.split('')) {
      if (_changing.contains(c)) return '$c changes its shape with its neighbours: same letter, new arms';
    }
  }
  final last = joined.last;
  if (pieces.last == last && _tailed.contains(last[last.length - 1])) {
    return 'only the last letter keeps its tail';
  }
  return 'joined letters reach for each other: same letter, new arms';
}
