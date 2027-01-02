/// Which scribble comes next. Nothing here is about looks: a showing's
/// [ScribbleDeck.seed] is what the composer makes the look from.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import '../learning/learning.dart' show ScriptProficiency, SelfReport;
import 'level.dart';
import 'model.dart';
import 'mulberry.dart';
import 'scribble_config.dart';

/// The topics from before Scribbles. A learner who ticked "all topics" then
/// has all of these and none of the later ones, and still means all.
const Set<String> topicsBeforeScribbles = {
  'people_family', 'food', 'home', 'body_health', 'nature', 'animals', 'colors_shapes', 'numbers_math', //
  'time_calendar', 'travel_places', 'work', 'school_science', 'feelings', 'clothing', 'weather', 'actions',
  'gardening', 'crochet_knitting', 'cooking', 'music', 'sports', 'astronomy',
};

/// Numbers, one bit each: which sentences were answered right.
class SentenceSet {
  SentenceSet([Uint8List? bits]) : _bits = bits ?? Uint8List(0);

  factory SentenceSet.decode(Object? s) {
    try {
      return SentenceSet(s is String ? Uint8List.fromList(base64Decode(s)) : null);
    } on FormatException {
      return SentenceSet();
    }
  }

  Uint8List _bits;

  bool has(int n) => n >> 3 < _bits.length && _bits[n >> 3] & 1 << (n & 7) != 0;

  void add(int n) {
    if (n >> 3 >= _bits.length) _bits = Uint8List((n >> 3) + 1)..setAll(0, _bits);
    _bits[n >> 3] |= 1 << (n & 7);
  }

  SentenceSet copy() => SentenceSet(Uint8List.fromList(_bits));
  String encode() => base64Encode(_bits);
}

/// The sentences of one language by the learner's topics: [picked] alone, or
/// those of [ticked] filled up with neighbours, or all.
List<ScribbleSentence> sentencesFor(
  List<ScribbleSentence> all, {
  required Set<String> ticked,
  String? picked,
}) {
  if (picked != null) return [for (final s in all) if (s.topics.contains(picked)) s];
  final everything = ticked.containsAll(topicsBeforeScribbles) && ticked.every(topicsBeforeScribbles.contains);
  if (ticked.isEmpty || everything) return all;
  final own = [for (final s in all) if (s.topics.any(ticked.contains)) s];
  if (own.isEmpty) return all;
  if (own.length >= ScribbleConfig.enough) return own;
  // Topics met in the same sentence as a ticked one are its neighbours.
  final near = {for (final s in own) ...s.topics};
  final rest = [for (final s in all) if (!own.contains(s)) s];
  int rank(ScribbleSentence s) => (near.contains(s.topics.first) ? 0 : 10) + s.level;
  rest.sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : a.number - b.number);
  return [...own, ...rest.take(ScribbleConfig.enough - own.length)];
}

/// The shuffle: an order drawn by chance, from which each showing takes the
/// first one that suits the learner as they are now. None returns before all
/// that suit were shown; then again in another order and with other looks.
/// Kept as `profile.settings['scribble.deck']` and `['scribble.done']`.
class ScribbleDeck {
  /// [languages]: the sentences of each language learned whose file is here.
  /// [level]: the learner's level in a language, asked at every showing.
  /// [fits]: the paper has room for the answer.
  /// [deck] and [done] are what was stored; [newSeed] is taken when there is
  /// no deck yet.
  factory ScribbleDeck({
    required Map<String, List<ScribbleSentence>> languages,
    required Set<String> ticked,
    String? picked,
    ScribbleLevel Function(String lang)? level,
    bool Function(ScribbleSentence s)? fits,
    Object? deck,
    Object? done,
    required int newSeed,
  }) {
    final langs = {
      for (final l in languages.keys.toList()..sort())
        if (languages[l]!.isNotEmpty) l: languages[l]!,
    };
    final j = deck is Map ? deck : const <String, Object?>{};
    int whole(String k, int or) => j[k] is int ? j[k] as int : or;
    final key = '${hash32([
      hashText([for (final l in langs.keys) '$l${langs[l]!.length}'].join(',')),
      hashText((ticked.toList()..sort()).join(',')),
      hashText(picked ?? ''),
    ])}';
    final d = ScribbleDeck._(langs, ticked, picked, level ?? _beginner, fits ?? ((_) => true), whole('seed', newSeed) & 0xFFFFFFFF, key)
      ..epoch = whole('epoch', 0)
      ..position = whole('pos', -1)
      ..recentTemplates = [for (final t in j['recentTemplates'] is List ? j['recentTemplates'] as List : const []) '$t']
      ..shownAt = j['shownAt'] is int ? DateTime.fromMillisecondsSinceEpoch(j['shownAt'] as int) : null
      .._last = j['last'] is String ? j['last'] as String : null;
    if (done is Map) {
      for (final e in done.entries) {
        d._done['${e.key}'] = SentenceSet.decode(e.value);
      }
    }
    final shown = j['shown'];
    if (j['key'] == key && shown is Map) {
      d._shown = {for (final e in shown.entries) '${e.key}': SentenceSet.decode(e.value)};
      d._order();
      d.current = d.position < 0 ? null : d._cards.where((s) => s.id == d._last).firstOrNull;
      d._before = d.current;
      d._beforeThat = d._cards.where((s) => s.id == j['lastButOne']).firstOrNull;
    } else {
      // Other languages or topics (or a deck of an earlier version): a new
      // shuffle from the next showing on.
      d._deal(j['key'] == null ? 0 : d.epoch + 1);
    }
    return d;
  }

  ScribbleDeck._(this._languages, this._ticked, this._picked, this._level, this._fits, this._seed, this._key);

  static ScribbleLevel _beginner(String lang) => ScribbleLevel(ScriptProficiency.fromReport(lang, SelfReport.never));

  final Map<String, List<ScribbleSentence>> _languages;
  final Set<String> _ticked;
  final String? _picked;
  final ScribbleLevel Function(String lang) _level;
  final bool Function(ScribbleSentence s) _fits;
  final int _seed;
  final String _key;

  int epoch = 0;

  /// How many were shown before this one in the epoch; -1 before the first.
  int position = -1;
  DateTime? shownAt;

  /// The newest first.
  List<String> recentTemplates = [];

  /// The last sentence shown, so that a new epoch does not begin with it.
  String? _last;

  /// The two shown last: neighbours differ.
  ScribbleSentence? _before, _beforeThat;

  final Map<String, SentenceSet> _done = {};

  /// What was shown in this epoch.
  Map<String, SentenceSet> _shown = {};
  List<ScribbleSentence> _cards = const [];

  /// No language learned has scribbles.
  bool get isEmpty => _cards.isEmpty;

  /// This epoch's sentences in the order drawn.
  List<ScribbleSentence> get cards => _cards;

  /// The one now shown.
  ScribbleSentence? current;

  /// The look of this showing.
  int get seed => hash32([_seed, epoch, position]);

  /// The next one, always another than the last.
  ScribbleSentence? next(DateTime now) {
    if (_cards.isEmpty) return null;
    var s = _choose();
    if (s == null) {
      _deal(epoch + 1);
      s = _choose() ?? _cards.first;
    }
    position++;
    shownAt = now;
    current = s;
    (_shown[s.lang] ??= SentenceSet()).add(s.number);
    _beforeThat = _before;
    _before = s;
    _last = s.id;
    return s;
  }

  /// The best of the first ones in the order that ask for what the learner
  /// should write now (null: all of those were shown).
  ScribbleSentence? _choose() {
    final levels = {for (final l in _languages.keys) l: _level(l)};
    // What there is of what each level asks for, or the nearest to it.
    final steps = {for (final e in levels.entries) e.key: _steps(e.key, e.value)};
    // A sentence that was shown lately does not come back at once for another of
    // its words, unless nothing else is left.
    final met = {for (final s in _cards) if (_shown[s.lang]?.has(s.number) ?? false) (s.lang, s.sentence)};
    final open = [
      for (final s in _cards)
        if (!(_shown[s.lang]?.has(s.number) ?? false) && (s.id != _last || _cards.length == 1) && steps[s.lang]!.contains(s.task) && _fits(s)) s,
    ];
    if (open.isEmpty) return null;
    // The language comes by the order, what is asked by the shares.
    final lang = open.first.lang, level = levels[lang]!;
    final r = Mulberry32(hash32([_seed, epoch, position + 1, 5]));
    final can = [for (final t in steps[lang]!) t];
    final task = r.weighted(can, (t) => math.max(1e-6, level.shareOf(t)));
    final same = [for (final s in open) if (s.lang == lang) s];
    final wanted = [for (final s in same) if (s.task == task) s];
    ScribbleSentence? best;
    var least = double.infinity;
    // Among a few dozen by chance, or a wide shuffle would mean nothing.
    for (final (i, s) in (wanted.isEmpty ? same : wanted).indexed) {
      final cost = level.misfit(s) + _likeBefore(s) + 0.03 * i + (isDone(s) ? 100 : 0) + (met.contains((s.lang, s.sentence)) ? 6 : 0) + (_near(s) ? 50 : 0);
      if (cost < least) {
        least = cost;
        best = s;
      }
    }
    return best;
  }

  /// The tasks [level] asks for that [lang] has sentences for; none: the
  /// nearest it has, an easier one before a harder one.
  Set<ScribbleTask> _steps(String lang, ScribbleLevel level) {
    final there = <ScribbleTask, int>{};
    for (final s in _cards) {
      if (s.lang == lang && _fits(s)) there[s.task] = (there[s.task] ?? 0) + 1;
    }
    final asked = {for (final t in there.keys) if (level.shareOf(t) > 0) t};
    final others = [for (final t in there.keys) if (!asked.contains(t)) t];
    final few = asked.fold(0, (n, t) => n + there[t]!) < ScribbleConfig.fewest;
    if (others.isEmpty || !few) return asked;
    // None, or so few that they would come again and again: the nearest step too.
    final at = [for (final t in ScribbleTask.values) if (level.shareOf(t) > 0) t.index].reduce(math.min);
    double far(ScribbleTask t) => t.index < at ? at - t.index.toDouble() : t.index - at + 10.0;
    return {...asked, others.reduce((a, b) => far(b) < far(a) ? b : a)};
  }

  /// One of the two shown last, asking for another word.
  bool _near(ScribbleSentence s) => [_before, _beforeThat].any((o) => o != null && o.lang == s.lang && o.sentence == s.sentence);

  double _likeBefore(ScribbleSentence s) {
    final a = _before, b = _beforeThat;
    if (a == null) return 0;
    double same(ScribbleSentence o) => (o.lang == s.lang && o.topics.first == s.topics.first ? 4 : 0) + (o.kind == s.kind ? 3 : 0);
    return same(a) + (b == null ? 0 : same(b) / 3);
  }

  /// When the app opens on a scribble: the same one within half an hour (a
  /// reload, a tablet that dropped the page), else the next.
  ScribbleSentence? reopen(DateTime now) {
    final at = shownAt, s = current;
    if (at != null && s != null && now.difference(at).abs() < ScribbleConfig.sameFor) return s;
    return next(now);
  }

  /// The template of the page just composed.
  void showed(String template) {
    recentTemplates = [template, ...recentTemplates.where((t) => t != template)];
    if (recentTemplates.length > ScribbleConfig.recentTemplates) recentTemplates.length = ScribbleConfig.recentTemplates;
  }

  void answered(ScribbleSentence s) => (_done[s.lang] ??= SentenceSet()).add(s.number);

  bool isDone(ScribbleSentence s) => _done[s.lang]?.has(s.number) ?? false;

  Map<String, Object?> get deckJson => {
    'seed': _seed,
    'epoch': epoch,
    'pos': position,
    'key': _key,
    'recentTemplates': recentTemplates,
    if (shownAt case final t?) 'shownAt': t.millisecondsSinceEpoch,
    'last': ?_last,
    'lastButOne': ?_beforeThat?.id,
    'shown': {for (final e in _shown.entries) e.key: e.value.encode()},
  };

  Map<String, Object?> get doneJson => {for (final e in _done.entries) e.key: e.value.encode()};

  void _deal(int n) {
    epoch = n;
    position = -1;
    current = null;
    _shown = {};
    _order();
  }

  void _order() {
    List<ScribbleSentence> choose(String? picked) => [
      for (final e in _languages.entries)
        ...sentencesFor(e.value, ticked: _ticked, picked: picked),
    ];
    var chosen = choose(_picked);
    // The picked topic is in no language learned any more.
    if (chosen.isEmpty) chosen = choose(null);
    chosen.sort((a, b) => a.id.compareTo(b.id));
    _cards = Mulberry32(hash32([_seed, epoch])).shuffled(chosen);
  }
}
