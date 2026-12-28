/// Which language an explanation is shown in (pure Dart; design D4 of the
/// language-pairs-and-latin change).
library;

/// A text to show, with the language it is written in.
class Explained {
  const Explained(this.text, this.lang, {this.marked = false});

  final String text;

  /// BCP 47 tag of the language of [text].
  final String lang;

  /// The learner did not tick [lang]: the text is shown because it is needed
  /// to go on, with its language beside it.
  final bool marked;

  /// The text as a page shows it: a marked one carries its language.
  String get label => marked ? '$text ($lang)' : text;

  @override
  String toString() => 'Explained($label)';
}

/// Picks the version of a text to show from [texts] (by language tag; for a
/// word, its spellings in other languages count as meanings):
///
/// 1. the first [understood] language that has it (either Chinese serves
///    both);
/// 2. English, marked, when the text is [needed] to go on;
/// 3. nothing (null).
///
/// [own] is the language being learned: a text in it explains nothing, so it
/// is never picked, and a learner who understands only [own] gets nothing.
Explained? explain(Map<String, String> texts, List<String> understood, {bool needed = false, String? own}) {
  String? get(String tag) {
    final t = texts[tag]?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  final langs = [for (final l in understood) if (l != own) l];
  if (langs.isEmpty) return null;
  for (final l in langs) {
    final other = switch (l) {
      'zh-Hans' => 'zh-Hant',
      'zh-Hant' => 'zh-Hans',
      _ => null,
    };
    final t = get(l) ?? (other == null || other == own ? null : get(other));
    if (t != null) return Explained(t, l);
  }
  if (!needed || own == 'en') return null;
  final en = get('en');
  return en == null ? null : Explained(en, 'en', marked: true);
}
