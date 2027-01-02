/// What Scribbles is made of, as `tool/scribbles/build.lua` writes it: the
/// sentences of a language, the drawings and the templates.
library;

import 'dart:convert';

List<String> _strings(Object? v) => [for (final x in v as List? ?? const []) x as String];
double _num(Object? v, double or) => (v as num?)?.toDouble() ?? or;

/// A word or a sentence with its meanings, by language.
class Glossed {
  const Glossed(this.text, this.meanings);

  final String text;
  final Map<String, String> meanings;
}

/// What a scribble asks for, the easiest first.
enum ScribbleTask { letter, word, words, sentence }

/// One sentence with a gap (the record of `plan/scribbles-content.md`).
class ScribbleSentence {
  const ScribbleSentence({
    required this.lang,
    required this.number,
    required this.id,
    required this.text,
    required this.answer,
    this.isLetter = false,
    this.asks,
    this.item,
    this.kind = 'saying',
    this.topics = const ['world'],
    this.level = 1,
    this.mood = 'calm',
    this.title,
    this.reading,
    this.gloss = const {},
    this.words = const [],
    this.related,
    this.tags = const [],
    this.avoid = const {},
    this.gap = 'a',
    int? sentence,
    this.translit,
    this.titleTranslit,
  }) : sentence = sentence ?? number;

  factory ScribbleSentence.fromRow(String lang, List<String> glosses, List<Object?> r) {
    Map<String, String> meanings(List<Object?> l, int from) => {
      for (final (i, g) in glosses.indexed) g: l[from + i]! as String,
    };
    Glossed glossed(Object? v) => Glossed((v as List)[0] as String, meanings(v, 1));
    return ScribbleSentence(
      lang: lang,
      number: r[0]! as int,
      id: r[1]! as String,
      // Some verses mark the end of a line with a stroke.
      text: (r[2]! as String).replaceAll(RegExp(r'\s*/\s+'), '\n'),
      answer: r[3]! as String,
      isLetter: r[4] == 1,
      item: r[5] as String?,
      kind: r[6]! as String,
      topics: _strings(r[7]),
      level: r[8]! as int,
      mood: r[9]! as String,
      title: r[10] as String?,
      reading: r[11] as String?,
      gloss: meanings(r[12]! as List, 0),
      words: [for (final w in r[13]! as List) glossed(w)],
      related: glossed(r[14]),
      tags: _strings(r[15]),
      avoid: _strings(r[16]).toSet(),
      translit: r.length > 18 ? r[18] as String? : null,
      titleTranslit: r.length > 19 ? r[19] as String? : null,
    );
  }

  /// The same sentence asking for another of its words, from a row of its gaps:
  /// number, letter, word, how often the same letters stand before it, item,
  /// level, avoid. Null when the word does not stand there.
  ScribbleSentence? _asking(List<Object?> r) {
    final word = r[2]! as String, whole = full;
    final at = _nth(whole, word, r[3]! as int);
    if (at < 0) return null;
    final hidden = _strings(r[6]).toSet();
    return ScribbleSentence(
      lang: lang,
      number: r[0]! as int,
      id: '$id${r[1]}',
      text: whole.replaceRange(at, at + word.length, '{}'),
      answer: word,
      item: r[4] as String?,
      kind: kind,
      topics: topics,
      level: r[5]! as int,
      mood: mood,
      title: title,
      reading: reading,
      gloss: gloss,
      words: words,
      related: related,
      tags: [for (final t in tags) if (!hidden.contains(t)) t],
      avoid: hidden,
      gap: r[1]! as String,
      sentence: number,
      translit: translit,
      titleTranslit: titleTranslit,
    );
  }

  final String lang;

  /// Its place among all sentences ever shipped in this language: the bit of
  /// `scribble.done`.
  final int number;
  final String id;

  /// With one `{}` where the gap is; a line break starts a new line.
  final String text;
  final String answer;

  /// A letter is missing, and the word around the gap stands in [text].
  final bool isLetter;

  /// Set when it is made from another (`steps.dart`).
  final ScribbleTask? asks;
  ScribbleTask get task => asks ?? (isLetter ? ScribbleTask.letter : ScribbleTask.word);

  /// All of the text is written; what it means is its [title].
  bool get isWhole => asks == ScribbleTask.sentence;

  /// The pack's id of what is asked (`latin.s`, `food.egg`), or null.
  final String? item;
  final String kind;

  /// The main one first.
  final List<String> topics;

  /// 1 (a few easy words) to 5 (native).
  final int level;
  final String mood;
  final String? title;
  final String? reading;

  /// The whole text in each language that explains. It holds the answer.
  final Map<String, String> gloss;
  final List<Glossed> words;
  final Glossed? related;

  /// Drawings that suit it, the best first.
  final List<String> tags;

  /// Tags and topic words of drawings that would give the answer away.
  final Set<String> avoid;

  /// Which of the words of the sentence is asked for: `a` the first one, whose
  /// id and number are those of the sentence, then `b`, `c`...
  final String gap;

  /// The number of the sentence, the same for all its gaps. Its help goes by it.
  final int sentence;

  /// In Latin letters, a word for each between two spaces of [full] and of
  /// [title]; `_` is a space within one. Null where [reading] is that already.
  final String? translit, titleTranslit;

  /// The sentence with the answer written in, to read aloud.
  String get full => text.replaceFirst('{}', answer);
}

/// Where [text] stands in [s] after [skip] others, or -1.
int _nth(String s, String text, int skip) {
  var at = s.indexOf(text);
  for (; skip > 0 && at >= 0; skip--) {
    at = s.indexOf(text, at + text.length);
  }
  return at;
}

/// How a word of a sentence or a title reads in Latin letters, and where it
/// stands there: from [start] to [end], without the marks around it.
typedef WordReading = ({int start, int end, String text, bool inTitle});

/// What is written together: Japanese has no space after its signs.
final _part = RegExp(r'[^\s。、「」『』]+');
final _word = RegExp(r'[\p{L}\p{M}\p{N}](?:.*[\p{L}\p{M}\p{N}])?', unicode: true, dotAll: true);
final _latin = RegExp(r'[\p{L}\p{M}\p{N}ʿʾʼ](?:.*[\p{L}\p{M}\p{N}ʿʾʼ])?', unicode: true, dotAll: true);

/// The transliteration of [s] word by word, in its order, for a line above
/// each: of the title first, then of the text. Empty for Latin letters, and
/// where the words do not pair up. Without the word that is asked for, and what
/// is written joined to it, unless [answered].
List<WordReading> transliterationOf(ScribbleSentence s, {bool answered = false}) {
  final from = s.text.indexOf('{}'), to = from + s.answer.length;
  List<WordReading> pairs(String? where, String? reading, bool title) {
    if (where == null || reading == null) return const [];
    final words = [for (final m in _part.allMatches(where)) if (_word.hasMatch(m[0]!)) m];
    final read = [for (final m in _part.allMatches(reading)) if (_word.hasMatch(m[0]!)) m[0]!];
    if (words.length != read.length) return const [];
    return [
      for (final (i, w) in words.indexed)
        if (_word.firstMatch(w[0]!) case final m?)
          if (title || answered || w.start + m.end <= from || w.start + m.start >= to)
            (start: w.start + m.start, end: w.start + m.end, text: (_latin.stringMatch(read[i]) ?? read[i]).replaceAll('_', ' '), inTitle: title),
    ];
  }

  final own = s.translit ?? (const {'ar', 'he', 'ko'}.contains(s.lang) ? s.reading : null);
  return [...pairs(s.title, s.titleTranslit, true), ...pairs(s.full, own, false)];
}

/// Reads `assets/scribbles/<lang>.json`: each sentence once for each word that
/// may be asked for.
List<ScribbleSentence> parseSentences(String source) {
  final j = jsonDecode(source) as Map<String, Object?>;
  final lang = j['lang']! as String, glosses = _strings(j['glosses']);
  final all = [
    for (final r in (j['sentences']! as List).cast<List<Object?>>()) (ScribbleSentence.fromRow(lang, glosses, r), r.length > 17 ? r[17] as List? : null),
  ];
  return [
    for (final (s, _) in all) s,
    for (final (s, gaps) in all)
      for (final g in gaps ?? const []) ?s._asking(g as List<Object?>),
  ];
}

/// A word of a sentence, or of its title, and what it means.
class KeyWord {
  const KeyWord(this.text, this.start, this.meaning, {this.inTitle = false, this.isAnswer = false, this.onlyAfter = false});

  /// As it is written there.
  final String text;

  /// Where it starts in [ScribbleSentence.full] (or in the title).
  final int start;
  int get end => start + text.length;

  /// In the language of the help.
  final String meaning;
  final bool inTitle;

  /// It is what is asked for; with a missing letter, the word around it.
  final bool isAnswer;

  /// It tells the answer: to be shown once that has been accepted.
  final bool onlyAfter;
}

/// What a note is about: words that sound or look alike; a joke without them;
/// something false told as a joke; a word misspelt on purpose; words that do
/// not mean what they say; a word used as nobody else would.
enum NoteSort { pun, joke, untrue, misspelt, idiom, usage }

/// A word a [HelpNote] is about, as it is spelled.
typedef NoteWord = ({String text, String? reading, String meaning});

/// Why a sentence is funny, or what it does not say.
class HelpNote {
  const HelpNote(this.sort, this.why, [this.words = const []]);

  final NoteSort sort;
  final String why;
  final List<NoteWord> words;
}

/// Help with one sentence, in one language the learner understands
/// (`tool/scribbles/help.lua`).
class ScribbleHelp {
  const ScribbleHelp({this.keys = const [], this.translation, this.note});

  /// The words that matter; none lies over another.
  final List<KeyWord> keys;

  /// All of the text, close and natural (null: a translation would mislead).
  /// It holds the answer: only after it.
  final String? translation;

  /// It may hold the answer too: only after it.
  final HelpNote? note;

  /// The key words that may be seen while the gap of [s] is open. [s] may have
  /// a wider gap than the sentence they were written for (`steps.dart`).
  List<KeyWord> before(ScribbleSentence s) {
    final from = s.text.indexOf('{}'), to = from + s.answer.length;
    return [for (final k in keys) if (!k.onlyAfter && (k.inTitle || k.end <= from || k.start >= to)) k];
  }
}

/// The languages help is written in.
const List<String> helpLanguages = ['en', 'es', 'fr'];

/// The language of the help with sentences in [lang] for who understands
/// [understood]: the first that is not [lang] itself, else English. Where that
/// is [lang] too there are notes only, in plain words.
String helpLanguage(String lang, List<String> understood) => understood
    .map((l) => l.split('-').first)
    .firstWhere((l) => l != lang && helpLanguages.contains(l), orElse: () => 'en');

/// Reads `assets/scribbles/<lang>.<in>.json`: the help with each of
/// [sentences], by their number: every gap of a sentence has the same help, but
/// for what its own word would tell. A key word that no longer stands in its
/// sentence is left out.
Map<int, ScribbleHelp> parseHelp(String source, Iterable<ScribbleSentence> sentences) {
  final j = jsonDecode(source) as Map<String, Object?>;
  final language = j['in']! as String, gaps = <int, List<ScribbleSentence>>{};
  for (final s in sentences) {
    (gaps[s.sentence] ??= []).add(s);
  }
  final out = <int, ScribbleHelp>{};
  for (final r in (j['help']! as List).cast<List<Object?>>()) {
    final written = r.length > 3 ? r[3] as List? : null;
    final note = written == null ? null : _note(written);
    final own = {for (final g in r.length > 4 ? r[4]! as List : const []) (g as List)[0]: g};
    for (final s in gaps[r[0]] ?? const <ScribbleSentence>[]) {
      out[s.number] = ScribbleHelp(
        keys: _keyWords(s, (r[2]! as List).cast(), own[s.gap]),
        translation: switch (r[1]) { 1 => s.gloss[language], final String better => better, _ => null },
        note: note,
      );
    }
  }
  return out;
}

HelpNote _note(List<Object?> note) => HelpNote(NoteSort.values.byName(note[0] as String), note[1] as String, [
              for (final w in note[2] as List)
                (text: (w as List)[0] as String, meaning: w[1] as String, reading: w.length > 2 ? w[2] as String : null),
            ]);

/// The [rows] as [s] shows them. They are written for the first gap; for
/// another one [gap] says what differs: its letter, what its word means (the
/// place of a row, or a text), and the places of the rows that tell it.
List<KeyWord> _keyWords(ScribbleSentence s, List<List<Object?>> rows, List<Object?>? gap) {
  if (s.gap == 'a') return [for (final r in rows) ?_keyWord(s, r, null, null)];
  final tell = (gap?[2] as List? ?? const []).toSet();
  return [
    for (final (i, r) in rows.indexed) ?_keyWord(s, r, tell.contains(i), gap?[1] == i),
    if (gap?[1] case final String m) KeyWord(s.answer, s.text.indexOf('{}'), m, isAnswer: true, onlyAfter: true),
  ];
}

/// The row: text, meaning, 1 only after + 2 the answer + 4 in the title, and
/// how often the same letters stand before it.
KeyWord? _keyWord(ScribbleSentence s, List<Object?> r, bool? after, bool? answer) {
  final text = r[0]! as String, flags = r.length > 2 ? r[2]! as int : 0;
  final title = flags & 4 != 0, where = title ? s.title ?? '' : s.full;
  final at = _nth(where, text, r.length > 3 ? r[3]! as int : 0);
  if (at < 0) return null;
  return KeyWord(text, at, r[1]! as String, inTitle: title, isAnswer: answer ?? flags & 2 != 0, onlyAfter: after ?? flags & 1 != 0);
}

/// One drawing of the library, without its lines (`ScribbleLibrary.paths`).
class ScribbleArt {
  const ScribbleArt({
    required this.id,
    required this.tags,
    required this.width,
    required this.height,
    this.offset = 0,
    this.length = 0,
    this.role = 'main',
    this.kind = 'main',
    this.spoils = const {},
    this.moods = const {},
    this.weight = 0.12,
    this.anchor = 'any',
    this.corners = const [],
    this.size = 0.24,
    this.minSize = 0.08,
    this.maxSize = 0.40,
    this.rotate = 8,
    this.fullColour = false,
    this.mirror = false,
    this.overlap = true,
    this.bleed = false,
    this.licence = '',
    this.source = '',
    this.group,
    this.alike = false,
    this.names = const {},
  });

  /// A small drawing, from its row in `art.json` (`tool/scribbles/accents.lua`).
  /// Its topics are those of the taught words it shows.
  factory ScribbleArt.accent(List<Object?> r, int offset) {
    final items = _strings(r[7]), group = r[1]! as String, width = _num(r[2], 1), height = _num(r[3], 1);
    final border = group == 'borders';
    return ScribbleArt(
      id: r[0]! as String,
      tags: {..._strings(r[6]), for (final i in items) i.split('.').first},
      width: width,
      height: height,
      offset: offset,
      length: r[4]! as int,
      weight: (r[5]! as int) / 100,
      spoils: items.toSet(),
      moods: _strings(r[8]).toSet(),
      alike: r[9] == 1,
      names: _strings(r[6]).toSet(),
      role: 'accent',
      kind: 'accent',
      group: group,
      minSize: border ? 0.3 : 0.075,
      maxSize: border ? 0.5 : 0.17,
      size: border ? 0.4 : 0.12,
      rotate: border ? 4 : 12,
      // An arrow or a note the wrong way round would still be one.
      mirror: !const {'music', 'money', 'borders'}.contains(group),
    );
  }

  factory ScribbleArt.fromJson(Map<String, Object?> j) {
    final id = j['id'], tags = _strings(j['tags']);
    if (id is! String || tags.isEmpty) throw FormatException('a drawing without id or tags: $id');
    final box = j['box'] as List? ?? (throw FormatException('$id has no box'));
    final at = j['at'] as List? ?? const [0, 0];
    final size = _num(j['size'], (_num(j['minSize'], 0.08) + _num(j['maxSize'], 0.40)) / 2);
    return ScribbleArt(
      id: id,
      tags: tags.toSet(),
      width: _num(box[0], 1),
      height: _num(box[1], 1),
      offset: at[0] as int,
      length: at[1] as int,
      role: j['role'] as String? ?? 'main',
      kind: j['kind'] as String? ?? 'main',
      spoils: _strings(j['spoils']).toSet(),
      moods: _strings(j['mood']).toSet(),
      weight: _num(j['weight'], 0.12),
      anchor: j['anchor'] as String? ?? 'any',
      corners: _strings(j['corners']),
      size: size,
      minSize: _num(j['minSize'], 0.08),
      maxSize: _num(j['maxSize'], 0.40),
      rotate: _num(j['rotate'], 8),
      fullColour: j['colour'] == 'full',
      mirror: j['mirror'] as bool? ?? false,
      overlap: j['overlap'] as bool? ?? true,
      bleed: j['bleed'] as bool? ?? false,
      licence: j['licence'] as String? ?? '',
      source: j['source'] as String? ?? '',
    );
  }

  final String id;
  final Set<String> tags;

  /// In the units of its lines.
  final double width, height;
  double get aspect => width / height;

  /// Where its lines are in `art.bin`.
  final int offset, length;

  /// `main`, `adornment`, `mark` or `accent`.
  final String role;

  /// Of an accent: `animals`, `stars`, `borders`, … and whether another one
  /// shows the same thing.
  final String? group;
  final bool alike;

  /// Of an accent: what it shows, without its topics.
  final Set<String> names;
  bool get isAccent => role == 'accent';

  /// `main`, `adornment`, `landscape`, `frame`, `mark` or `flag`.
  final String kind;

  /// The topic words whose answer it gives away.
  final Set<String> spoils;

  /// Empty: every mood.
  final Set<String> moods;

  /// The share of its box covered by ink.
  final double weight;

  /// `corner`, `edge` or `any`, and the corners it looks well in (`tl`, …).
  /// A corner drawing is drawn for the top left.
  final String anchor;
  final List<String> corners;

  /// Widths as shares of the page's.
  final double size, minSize, maxSize;

  /// The largest turn, in degrees.
  final double rotate;

  /// Has its own colours: never recoloured, mirrored, covered or turned far.
  final bool fullColour;
  final bool mirror, overlap, bleed;
  final String licence, source;

  bool get isFlag => kind == 'flag';

  /// Whether it shows something of [avoid].
  bool shows(Set<String> avoid) => avoid.isNotEmpty && (tags.any(avoid.contains) || spoils.any(avoid.contains));
}

/// One row of a template, from the top of the page down.
class ScribbleRow {
  const ScribbleRow(this._j);

  final Map<String, Object?> _j;

  /// `title`, `body`, `art`, `land`, `prop` or `side` (title beside drawing).
  String get type => _j['t']! as String;

  /// Text size, or a drawing's height, as a share of the page's width.
  double get size => _num(_j['size'], 0.07);

  /// Least and greatest angle in degrees; negative rises to the right.
  (double, double) get angle {
    final a = _j['angle'];
    if (a is num) return (a.toDouble(), a.toDouble());
    if (a is List) return (_num(a[0], 0), _num(a[1], 0));
    return (-2, 2);
  }

  /// `write`, `second`, `accent` or `pencil`.
  String get ink => _j['ink'] as String? ?? 'write';

  /// `ballpoint`, `sharpie` or `pencil`.
  String get pen => _j['pen'] as String? ?? 'ballpoint';

  /// `start`, `center`, `end` or `any`.
  String get align => _j['align'] as String? ?? 'any';

  /// What the text stands on, or what is around it; one of them.
  List<String> get frame => _any(_j['frame']);

  /// Marks at the title or in the text; one of them.
  List<String> get marks => _any(_j['mark']);

  /// The sign before each line of a list: `check`, `dash`, `dot`, `number`.
  String? get list => _j['list'] as String?;

  /// Every line has a speech bubble of its own.
  bool get bubbles => _j['bubbles'] == true;

  /// The last line in the accent ink: the punchline.
  bool get punch => _j['punch'] == true;

  /// How many drawings.
  int get count => _j['n'] as int? ?? 1;

  /// Tags to look for when the sentence names none.
  List<String> get want => _strings(_j['want']);

  /// The kinds of a prop; one of them.
  List<String> get props => _any(_j['kind']);

  /// Left out when there is no room.
  bool get optional => _j['optional'] == true;

  static List<String> _any(Object? v) => v is String ? [v] : _strings(v);
}

/// A way to arrange a page. It has no words and no sizes in pixels.
class ScribbleTemplate {
  ScribbleTemplate.fromJson(Map<String, Object?> j)
    : id = j['id']! as String,
      detailed = j['detail'] == 'high',
      kinds = _strings(j['kinds']).toSet(),
      moods = _strings(j['moods']).toSet(),
      title = j['title'] as String? ?? 'may',
      lines = j['lines'] as bool?,
      langs = _strings(j['langs']).toSet(),
      decor = j['decor'] as int?,
      rows = [for (final r in j['rows'] as List? ?? const []) ScribbleRow((r as Map).cast())];

  final String id;
  final bool detailed;

  /// The kinds and moods of sentence it suits (no moods: all).
  final Set<String> kinds, moods;

  /// `must`: only for a sentence with a title. `none`: only without.
  final String title;

  /// Only for a text of several lines (true), or of one (false).
  final bool? lines;

  /// Only for these languages (empty: all).
  final Set<String> langs;

  /// The most adornments (null: by detail and mood).
  final int? decor;
  final List<ScribbleRow> rows;

  bool suits(ScribbleSentence s) =>
      kinds.contains(s.kind) &&
      (moods.isEmpty || moods.contains(s.mood)) &&
      (langs.isEmpty || langs.contains(s.lang)) &&
            switch (title) {
        'must' => s.title != null,
        'none' => s.title == null,
        _ => true,
      };
}

/// `assets/scribbles/index.json`: which languages have scribbles.
class ScribbleIndex {
  ScribbleIndex(this.languages);

  factory ScribbleIndex.parse(String source) => ScribbleIndex({
    for (final e in ((jsonDecode(source) as Map)['languages'] as Map).entries)
      e.key as String: (
        name: (e.value as Map)['name'] as String,
        track: e.value['track'] as String,
        beta: e.value['beta'] as bool,
        sentences: e.value['sentences'] as int,
        numbers: e.value['numbers'] as int,
        topics: (e.value['topics'] as Map).cast<String, int>(),
      ),
  });

  /// By language: its English name, its track in the app, whether a native reader has checked it
  /// (not beta), how many sentences it has, how many numbers were ever given,
  /// and the sentences of each topic.
  final Map<String, ({String name, String track, bool beta, int sentences, int numbers, Map<String, int> topics})> languages;

  /// The language taught by the app's [track], when it has scribbles.
  String? ofTrack(String track) {
    for (final e in languages.entries) {
      if (e.value.track == track) return e.key;
    }
    return null;
  }

  /// Topics worth offering for Scribbles alone: at least [least] sentences in
  /// one of [langs].
  List<String> topicsFor(Iterable<String> langs, {int least = 10}) => {
    for (final l in langs)
      for (final t in (languages[l]?.topics ?? const <String, int>{}).entries)
        if (t.value >= least) t.key,
  }.toList();
}
