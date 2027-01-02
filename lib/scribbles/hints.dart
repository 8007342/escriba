/// The pencil notes that help to read a scribble (`nf-scribbles` D10,
/// `r4-page` D3): a mistake struck out beside the right spelling, words with
/// their meaning that have no room over them, and with full hints a related
/// sentence and what kind of trick is played. None of them shows what stands
/// in the gap, and none says what it all means. Where they lie is up to
/// `notes_layout.dart`.
library;

import 'package:flutter/foundation.dart' show immutable;

import 'hint_flow.dart' show ScribbleHints;
import 'misspell.dart';
import 'model.dart';
import 'mulberry.dart';

enum NoteKind { word, mistake, related, tip }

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

/// What may be said of a note before the answer: that there is a trick, and of
/// what kind. Never which word.
String? tipOf(NoteSort? sort) => switch (sort) {
  NoteSort.pun => 'word play! it sounds like something else',
  NoteSort.joke => 'this is a joke',
  NoteSort.untrue => 'do not believe it!',
  NoteSort.misspelt => 'a word is spelled wrong on purpose',
  NoteSort.idiom => 'the words do not mean what they say',
  NoteSort.usage || null => null,
};

/// The Low notes for [s], and what Full adds to them. With [help] its words
/// have their meaning over them instead.
({List<ScribbleNote> low, List<ScribbleNote> more}) notesOf(
  ScribbleSentence s,
  List<String> understood, {
  int seed = 0,
  ScribbleHelp? help,
}) {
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
  final over = help != null && help.keys.isNotEmpty;
  final plain = [
    for (final w in over ? const <Glossed>[] : words)
      if (!mistakes.containsKey(w))
        if (meaning(w) case final m?) ScribbleNote(NoteKind.word, w.text, meaning: m),
  ];
  final spelt = [...mistakes.values], few = [...spelt.take(1), ...plain, ...spelt.skip(1)].take(over ? 1 : 3).toList();
  return (
    low: few,
    more: [
      if (tipOf(help?.note?.sort) case final t?) ScribbleNote(NoteKind.tip, t),
      for (final n in [...spelt, ...plain]) if (!few.contains(n)) n,
      if (s.related case final r? when !gap.shownBy(r.text)) ScribbleNote(NoteKind.related, r.text, meaning: meaning(r)),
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
}
