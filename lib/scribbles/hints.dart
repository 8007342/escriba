/// The pencil notes that help to read a scribble (`nf-scribbles` D10,
/// `r2-scribbles` D6): words with their meaning, a mistake struck out beside
/// the right spelling, and with full hints a related sentence, the reading
/// and what it all means. None of them shows what stands in the gap. Where
/// they lie is up to `notes_layout.dart`.
library;

import 'package:flutter/foundation.dart' show immutable;

import 'hint_flow.dart' show ScribbleHints;
import 'misspell.dart';
import 'model.dart';
import 'mulberry.dart';

enum NoteKind { word, mistake, related, reading, gloss }

@immutable
class ScribbleNote {
  const ScribbleNote(this.kind, this.text, {this.meaning, this.wrong});

  final NoteKind kind;
  final String text;

  /// Of [text], in a language the learner understands.
  final String? meaning;

  /// A spelling to strike out ([NoteKind.mistake]).
  final String? wrong;

  /// For who listens to the page: without the mistake.
  String get spoken => [text, ?meaning].join(' = ');
}

/// The languages the sentences are explained in.
const _explains = ['en', 'es', 'fr'];

/// The language of the notes for a reader who understands [understood]: the
/// first that is not the sentence's own [lang], else English (null: the
/// sentence is English, and nothing else is understood).
String? noteLanguage(String lang, List<String> understood) {
  for (final l in understood) {
    final base = l.split('-').first;
    if (_explains.contains(base) && base != lang) return base;
  }
  return lang == 'en' ? null : 'en';
}

/// The notes for [s] at [level], the most useful first. [seed] picks the
/// mistakes: the same page has the same ones.
List<ScribbleNote> notesFor(ScribbleSentence s, ScribbleHints level, List<String> understood, {int seed = 0}) {
  if (level == ScribbleHints.off) return const [];
  final (:low, :more) = notesOf(s, understood, seed: seed);
  return [...low, if (level == ScribbleHints.full) ...more];
}

/// The Low notes for [s], and what Full adds to them.
({List<ScribbleNote> low, List<ScribbleNote> more}) notesOf(ScribbleSentence s, List<String> understood, {int seed = 0}) {
  final lang = noteLanguage(s.lang, understood);
  final r = Mulberry32.stream(seed, 'notes');
  final gap = _Gap(s);
  String? meaning(Glossed g) => switch (g.meanings[lang]) {
    null || '' => null,
    final m => gap.hide(m),
  };
  final words = [for (final w in s.words) if (!gap.shownBy(w.text)) w];

  // A word that is easily misspelt, and how.
  ScribbleNote? mistaken(Glossed w) {
    final wrong = [for (final x in mistakesOf(s.lang, w.text)) if (!gap.shownBy(x) && !s.full.contains(x)) x];
    if (wrong.isEmpty) return null;
    // The most typical one more often.
    final x = wrong[wrong.length > 1 && r.chance(0.35) ? 1 : 0];
    return ScribbleNote(NoteKind.mistake, w.text, meaning: meaning(w), wrong: x);
  }

  final mistakes = <Glossed, ScribbleNote>{};
  for (final w in r.shuffled(words)) {
    if (mistakes.length >= 2) break;
    if (mistaken(w) case final n?) mistakes[w] = n;
  }
  final plain = [
    for (final w in words)
      if (!mistakes.containsKey(w))
        if (meaning(w) case final m?) ScribbleNote(NoteKind.word, w.text, meaning: m),
  ];
  final spelt = [...mistakes.values], few = [...spelt.take(1), ...plain, ...spelt.skip(1)].take(3).toList();
  return (
    low: few,
    more: [
      if (s.gloss[lang] case final g? when g.isNotEmpty)
        ScribbleNote(NoteKind.gloss, gap.hide(g.replaceAll(RegExp(r'\s*\n\s*'), ' '))),
      for (final n in [...spelt, ...plain]) if (!few.contains(n)) n,
      if (s.related case final r? when !gap.shownBy(r.text)) ScribbleNote(NoteKind.related, r.text, meaning: meaning(r)),
      if (s.reading case final r? when r.isNotEmpty)
        if (gap.hideReading(r) case final t?) ScribbleNote(NoteKind.reading, t),
    ],
  );
}

/// What stands in the gap, and how to keep it out of a note.
class _Gap {
  _Gap(this.s) {
    final [before, after] = s.text.split('{}');
    _from = before.length;
    if (!s.isLetter) {
      _word = s.answer.toLowerCase();
    } else {
      // The word the letter completes.
      final a = RegExp(r'[^\s.,!?:;…«»"“”「」、。！？—()،؟¡¿\-]*$').stringMatch(before)!;
      final b = RegExp(r'^[^\s.,!?:;…«»"“”「」、。！？—()،؟¡¿\-]*').stringMatch(after)!;
      _word = '$a${s.answer}$b'.toLowerCase();
    }
  }

  final ScribbleSentence s;
  late final int _from;
  late final String _word;

  /// Shown where a note would tell.
  static const blank = '___';

  bool get _dense => s.lang == 'ja';

  /// Whether [text] holds what is asked for, or a form of it.
  bool shownBy(String text) {
    final t = text.toLowerCase(), full = s.full.toLowerCase();
    if (t.contains(_word)) return true;
    // It runs through the gap.
    for (var i = full.indexOf(t); i >= 0; i = full.indexOf(t, i + 1)) {
      if (i < _from + s.answer.length && i + t.length > _from) return true;
    }
    if (_dense) return false;
    // "perro" beside "perros".
    final stem = _word.length >= 7 ? _word.substring(0, _word.length - 2) : _word.length >= 5 ? _word.substring(0, _word.length - 1) : _word;
    // Korean words are short, and particles hang on them.
    final least = s.lang == 'ko' ? 2 : 4;
    return t.split(RegExp(r"[\s'’.,!?]+")).any((w) => w.length >= least && (w.startsWith(stem) || _word.startsWith(w)));
  }

  /// [text] with a line where it would show the answer.
  String hide(String text) {
    if (_word.length < 2 && !_dense) return text;
    final it = RegExp.escape(_word);
    return text.replaceAll(RegExp(_dense ? it : '(?<![\\p{L}\\p{M}])$it(?![\\p{L}\\p{M}])', caseSensitive: false, unicode: true), blank);
  }

  /// A reading in Latin letters spells the answer too: its word at the gap is
  /// left out, and the same word elsewhere (null: the words do not pair up).
  String? _hideWord(String text) {
    final gap = RegExp(r'\s+');
    final read = text.trim().split(gap), full = s.full.trim();
    if (full.split(gap).length != read.length) return null;
    final lead = s.full.length - s.full.trimLeft().length;
    final first = gap.allMatches(full.substring(0, _from - lead)).length;
    final count = s.answer.split(gap).length;
    String bare(String w) => w.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{M}ʿʾ]', unicode: true), '');
    final out = {for (final w in read.skip(first).take(count)) bare(w)};
    return [
      for (final w in read) out.contains(bare(w)) ? '$blank${RegExp(r'[.,!?…]*$').stringMatch(w)}' : w,
    ].join(' ');
  }

  /// The reading in kana holds a missing kana among many: only the one at the
  /// gap is hidden (null: it is not found).
  String? hideReading(String text) {
    if (!_dense) return _hideWord(text);
    if (!s.isLetter) return hide(text);
    if (!RegExp(r'^[ぁ-ヿ]+$').hasMatch(s.answer)) return text;
    final [before, after] = s.text.split('{}');
    final kana = RegExp(r'[ぁ-ヿ]*$').stringMatch(before)!, next = RegExp(r'^[ぁ-ヿ]*').stringMatch(after)!;
    for (var n = 4; n >= 1; n--) {
      final a = kana.substring(kana.length - (n < kana.length ? n : kana.length));
      final b = next.substring(0, n < next.length ? n : next.length);
      final at = text.indexOf('$a${s.answer}$b');
      if (a.isEmpty && b.isEmpty) return null;
      if (at < 0) continue;
      final from = at + a.length;
      final out = text.replaceRange(from, from + s.answer.length, blank);
      // The same word may be said twice.
      return _word.length < 2 ? out : out.replaceAll(_word, blank);
    }
    return null;
  }
}
