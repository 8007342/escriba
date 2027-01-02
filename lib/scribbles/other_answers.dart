/// Other words that complete a scribble as well as the one that is missing
/// (`r4-open-answers`). `tool/scribbles/also/build.lua` writes the lists; a gap
/// that is not listed asks for its exact word.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'model.dart';

/// A word that is right too. [same]: it is the missing word in another form or
/// spelling, so writing it shows that word.
typedef OtherAnswer = ({String text, bool same});

class OtherAnswers {
  const OtherAnswers([this._of = const {}]);

  /// Reads `<lang>.also.json`. A broken line, or a broken file, is left out.
  factory OtherAnswers.parse(String source) {
    final of = <String, (String, List<OtherAnswer>)>{};
    try {
      final j = jsonDecode(source);
      if (j is! Map || j['schema'] != 1 || j['also'] is! List) return const OtherAnswers();
      for (final r in j['also'] as List) {
        if (r case [final String id, final String word, final List words, final List forms]) {
          of[id] = (word, [
            for (final w in words.whereType<String>()) (text: w, same: false),
            for (final w in forms.whereType<String>()) (text: w, same: true),
          ]);
        }
      }
    } on FormatException {
      return const OtherAnswers();
    }
    return OtherAnswers(of);
  }

  /// Null: the file is not here.
  static Future<OtherAnswers?> load(String lang, {AssetBundle? bundle}) async {
    try {
      return OtherAnswers.parse(await (bundle ?? rootBundle).loadString('assets/scribbles/$lang.also.json', cache: false));
    } catch (_) {
      return null;
    }
  }

  /// By the id of the gap: the word missing there when the list was made, and
  /// the others.
  final Map<String, (String, List<OtherAnswer>)> _of;
  Iterable<String> get ids => _of.keys;

  /// What may be written in [s] instead of its answer. Nothing where the
  /// sentence has changed since, for letters, and for whole sentences.
  List<OtherAnswer> of(ScribbleSentence s) {
    if (s.isLetter) return const [];
    switch (s.task) {
      case ScribbleTask.sentence:
        return const [];
      case ScribbleTask.word:
        final (word, others) = _of[s.id] ?? ('', const <OtherAnswer>[]);
        return word == s.answer ? others : const [];
      case ScribbleTask.words:
        // The gap has grown over its neighbours (`steps.dart`).
        final (word, others) = _of[s.id.replaceFirst(RegExp(r'\+$'), '')] ?? ('', const <OtherAnswer>[]);
        final asked = s.answer.split(' ');
        if (asked.where((w) => w == word).length != 1) return const [];
        return [
          for (final o in others) (text: [for (final w in asked) w == word ? o.text : w].join(' '), same: o.same),
        ];
    }
  }
}

/// [s] with [written] for its answer: to say it, and to keep it. How it reads
/// in Latin letters is left out: that is known of the other word only.
ScribbleSentence withAnswer(ScribbleSentence s, String written) => ScribbleSentence(
  lang: s.lang,
  number: s.number,
  id: s.id,
  text: s.text,
  answer: written,
  isLetter: s.isLetter,
  asks: s.asks,
  item: s.item,
  kind: s.kind,
  topics: s.topics,
  level: s.level,
  mood: s.mood,
  title: s.title,
  gloss: s.gloss,
  words: s.words,
  related: s.related,
  tags: s.tags,
  avoid: s.avoid,
  gap: s.gap,
  sentence: s.sentence,
  titleTranslit: s.titleTranslit,
);
