/// A text as it is handed to a voice, and how it is cut: into parts short
/// enough for every browser, and into the words a reader follows.
library;

/// Offsets into a text, end excluded.
typedef TextSpan16 = ({int start, int end});

/// Cuts a run without spaces (Chinese, Japanese) into words.
typedef WordCutter = List<TextSpan16> Function(String run);

/// What a voice gets of a text: marks nobody should hear are taken out.
class SpeechText {
  SpeechText._(this.original, this.spoken, this._back);

  factory SpeechText(String original) {
    final out = StringBuffer();
    final back = <int>[];
    var i = 0;
    for (final r in original.runes) {
      final n = r > 0xFFFF ? 2 : 1;
      final space = r == 0x0A || r == 0x0D || r == 0x09 || r == 0xA0 || r == 0x3000;
      // No space at the start, and never two.
      final again = (space || r == 0x20) && (out.isEmpty || out.toString().endsWith(' '));
      if (!_silent(r) && !again) {
        out.write(space ? ' ' : String.fromCharCode(r));
        for (var k = 0; k < n; k++) {
          back.add(i + k);
        }
      }
      i += n;
    }
    return SpeechText._(original, out.toString().trimRight(), back);
  }

  /// Marks of direction and joining, blanks and stars, drawings.
  static bool _silent(int r) =>
      r == 0xAD || r == 0x200B || r == 0x200E || r == 0x200F || r == 0x2060 || r == 0xFEFF ||
      (r >= 0x202A && r <= 0x202E) || (r >= 0x2066 && r <= 0x2069) ||
      r == 0x5F || r == 0x2A || r == 0x640 || (r >= 0xFE00 && r <= 0xFE0F) ||
      (r >= 0x2600 && r <= 0x27BF) || (r >= 0x1F000 && r <= 0x1FAFF);

  final String original;
  final String spoken;
  final List<int> _back;

  /// The place in [original] of an offset into [spoken].
  int toOriginal(int offset) =>
      _back.isEmpty || offset <= 0 ? (_back.isEmpty ? 0 : _back.first) : (offset < _back.length ? _back[offset] : _back.last + 1);
}

final _noSpaces = RegExp(r'[\u3040-\u30ff\u3400-\u4dbf\u4e00-\u9fff\uf900-\ufaff々〆ヶ]');
final _token = RegExp(r'\S+');
final _wordChar = RegExp(r'[\p{L}\p{M}\p{N}]', unicode: true);

/// The words of [text], in order, without the punctuation around them.
List<TextSpan16> wordsOf(String text, {WordCutter? cutter}) {
  final out = <TextSpan16>[];
  for (final t in _token.allMatches(text)) {
    final token = t[0]!;
    if (_noSpaces.hasMatch(token)) {
      List<TextSpan16>? cut;
      try {
        cut = cutter?.call(token);
      } catch (_) {}
      for (final w in cut ?? cutByScript(token)) {
        if (_wordChar.hasMatch(token.substring(w.start, w.end))) out.add((start: t.start + w.start, end: t.start + w.end));
      }
      continue;
    }
    final letters = _wordChar.allMatches(token);
    if (letters.isNotEmpty) out.add((start: t.start + letters.first.start, end: t.start + letters.last.end));
  }
  return out;
}

/// Words by their script, where nothing better is there: characters with the
/// hiragana that ends them, katakana together, and a long row of characters
/// two by two, as most Chinese words are.
List<TextSpan16> cutByScript(String run) {
  int kind(int c) {
    if ((c >= 0x4E00 && c <= 0x9FFF) || (c >= 0x3400 && c <= 0x4DBF) || (c >= 0xF900 && c <= 0xFAFF) || c == 0x3005) return 0;
    if (c >= 0x3040 && c <= 0x309F) return 1;
    if ((c >= 0x30A0 && c <= 0x30FF) || c == 0x30FC) return 2;
    return _wordChar.hasMatch(String.fromCharCode(c)) ? 3 : 4;
  }

  final kana = run.codeUnits.any((c) => kind(c) == 1 || kind(c) == 2);
  final out = <TextSpan16>[];
  var start = 0;
  while (start < run.length) {
    final k = kind(run.codeUnitAt(start));
    var end = start + 1;
    while (end < run.length && kind(run.codeUnitAt(end)) == k && (k != 0 || kana || end - start < 2)) {
      end++;
    }
    if (k == 0 && kana) {
      while (end < run.length && kind(run.codeUnitAt(end)) == 1) {
        end++;
      }
    }
    if (k != 4) out.add((start: start, end: end));
    start = end;
  }
  return out;
}

final _sentenceEnd = RegExp('[.!?…。！？؟।]+["\'”’»)\\]」』]*(?=\\s|\$)|[。！？]+[」』”]*');
final _clauseEnd = RegExp(r'[,;:،؛、，；：]+(?=\s|$)|[、，；：]+');
final _abbreviation = RegExp(r'(^|\s)\p{Lu}\p{L}{0,2}\.$', unicode: true);

/// Where the sentences of [text] end.
List<int> sentenceEnds(String text) => [
  for (final m in _sentenceEnd.allMatches(text))
    if (m.end < text.length && !_abbreviation.hasMatch(text.substring(0, m.end))) m.end,
  text.length,
];

/// [text] in parts of at most [max] characters, cut after a sentence if that
/// is possible, else after a clause, else between words.
List<TextSpan16> partsOf(String text, {int max = 160}) {
  final out = <TextSpan16>[];
  final sentences = sentenceEnds(text);
  final clauses = [for (final m in _clauseEnd.allMatches(text)) m.end];
  var start = 0;
  while (true) {
    while (start < text.length && text[start] == ' ') {
      start++;
    }
    if (start >= text.length) return out;
    final limit = start + max;
    int? last(Iterable<int> ends) => ends.where((e) => e > start && e <= limit).lastOrNull;
    var end = text.length <= limit ? text.length : last(sentences) ?? last(clauses);
    if (end == null) {
      final space = text.lastIndexOf(' ', limit);
      end = space > start ? space : limit;
      if (space <= start && (text.codeUnitAt(end) & 0xFC00) == 0xDC00) end--;
    }
    out.add((start: start, end: end));
    start = end;
  }
}
