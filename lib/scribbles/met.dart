import '../app/adapters.dart';
import 'level.dart' show WordMet;

/// What a learner has met of any word of a track, by its letters: on the
/// cards, or in words written on earlier scribbles (`r4-pace` D8).
class MetWords {
  /// [letters] are the track's own, [has] says which of them the learner has
  /// met. [written]: the words written, on cards and here; a letter that
  /// stands in [after] of them was met too.
  MetWords(this._keys, {required this.hangul, required bool Function(String key) has, required Iterable<String> written, int after = 2})
    : _written = {for (final w in written) w.toLowerCase()} {
    final times = <String, int>{};
    for (final w in _written) {
      for (final k in _parts(w).toSet()) {
        times[k] = (times[k] ?? 0) + 1;
      }
    }
    _met = {
      for (final MapEntry(key: glyph, value: key) in _keys.keyOf.entries)
        // A block that was met holds letters that were.
        if (has(key)) ..._parts(glyph),
      for (final e in times.entries) if (e.value >= after) e.key,
    };
  }

  final LetterKeys _keys;
  final bool hangul;
  final Set<String> _written;
  late final Set<String> _met;

  /// The letters of [text], each as the track's key, or as it stands when the
  /// track does not teach it. Korean blocks count by their letters.
  Iterable<String> _parts(String text) sync* {
    final runes = text.runes.toList();
    for (var i = 0; i < runes.length;) {
      final jamo = hangul ? decomposeHangulSyllable(runes[i]) : null;
      if (jamo != null) {
        yield* jamo;
        i++;
        continue;
      }
      var n = 1;
      for (var k = _keys.longest; k > 1; k--) {
        if (i + k <= runes.length && _keys.keyOf.containsKey(String.fromCharCodes(runes.sublist(i, i + k)))) {
          n = k;
          break;
        }
      }
      final t = String.fromCharCodes(runes.sublist(i, i + n));
      i += n;
      if (t.trim().isEmpty || _mark.hasMatch(t)) continue;
      yield hangul ? t : _keys.keyOf[t] ?? _keys.keyOf[t.toLowerCase()] ?? t;
    }
  }

  late final _glyphs = {for (final e in _keys.keyOf.entries) e.value: e.key};
  static final _han = RegExp(r'^[\u3400-\u9fff]', unicode: true);
  static final _mark = RegExp(r'^[^\p{L}]$', unicode: true);

  WordMet call(String answer) {
    final written = _written.contains(answer.toLowerCase());
    var unmet = 0;
    for (final k in _parts(answer).toSet()) {
      if (!_met.contains(k)) unmet += _han.hasMatch(_glyphs[k] ?? k) ? 3 : 1;
    }
    return (written: written, unmet: written ? 0 : unmet);
  }
}
