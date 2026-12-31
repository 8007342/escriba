/// Which scribble comes next. Nothing here is about looks: a showing's
/// [ScribbleDeck.seed] is what the composer makes the look from.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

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

/// The learner's level (1 to 5) in a language, by its acquired items.
int scribbleLevel(int acquired) => 1 + ScribbleConfig.levels.where((n) => acquired >= n).length;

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
  int level = 1,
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
  int rank(ScribbleSentence s) => (near.contains(s.topics.first) ? 0 : 10) + (s.level - level).abs();
  rest.sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : a.number - b.number);
  return [...own, ...rest.take(ScribbleConfig.enough - own.length)];
}

/// The shuffle: every sentence once, then again in another order and with
/// other looks. Kept as `profile.settings['scribble.deck']` and
/// `['scribble.done']`.
class ScribbleDeck {
  /// [languages]: the sentences of each language learned whose file is here.
  /// [levels]: the learner's level in each. [deck] and [done] are what was
  /// stored; [newSeed] is taken when there is no deck yet.
  factory ScribbleDeck({
    required Map<String, List<ScribbleSentence>> languages,
    required Set<String> ticked,
    String? picked,
    Map<String, int> levels = const {},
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
    final d = ScribbleDeck._(langs, ticked, picked, levels, whole('seed', newSeed) & 0xFFFFFFFF, key)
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
    final from = j['from'];
    if (j['key'] == key && from is Map) {
      d._notFirst = j['notFirst'] is String ? j['notFirst'] as String : null;
      d._from = {for (final e in from.entries) '${e.key}': SentenceSet.decode(e.value)};
      d._level = {
        for (final e in (j['levels'] is Map ? j['levels'] as Map : const {}).entries)
          if (e.value is int) '${e.key}': e.value as int,
      };
      d._order();
      if (d.position >= d._cards.length) d._deal(d.epoch + 1);
    } else {
      // Other languages or topics: a new shuffle from the next showing on.
      d._deal(j['key'] == null ? 0 : d.epoch + 1);
    }
    return d;
  }

  ScribbleDeck._(this._languages, this._ticked, this._picked, this._levels, this._seed, this._key);

  final Map<String, List<ScribbleSentence>> _languages;
  final Set<String> _ticked;
  final String? _picked;
  final Map<String, int> _levels;
  final int _seed;
  final String _key;

  int epoch = 0;

  /// The place in the epoch's order; -1 before the first showing.
  int position = -1;
  DateTime? shownAt;

  /// The newest first.
  List<String> recentTemplates = [];

  /// The last sentence shown, so that a new epoch does not begin with it.
  String? _last;

  /// The one shown before this epoch began.
  String? _notFirst;

  final Map<String, SentenceSet> _done = {};

  /// What was answered, and the levels, when this epoch began: the order does
  /// not change under the learner's hands.
  Map<String, SentenceSet> _from = {};
  Map<String, int> _level = {};
  List<ScribbleSentence> _cards = const [];

  /// No language learned has scribbles.
  bool get isEmpty => _cards.isEmpty;

  /// This epoch's sentences in order.
  List<ScribbleSentence> get cards => _cards;

  ScribbleSentence? get current => position >= 0 && position < _cards.length ? _cards[position] : null;

  /// The look of this showing.
  int get seed => hash32([_seed, epoch, position]);

  /// The next one, always another than the last.
  ScribbleSentence? next(DateTime now) {
    if (_cards.isEmpty) return null;
    if (position + 1 >= _cards.length) {
      _deal(epoch + 1);
    }
    position++;
    shownAt = now;
    return _shown(current!);
  }

  /// When the app opens on a scribble: the same one within half an hour (a
  /// reload, a tablet that dropped the page), else the next.
  ScribbleSentence? reopen(DateTime now) {
    final at = shownAt, s = current;
    if (at != null && s != null && now.difference(at).abs() < ScribbleConfig.sameFor) return _shown(s);
    return next(now);
  }

  ScribbleSentence _shown(ScribbleSentence s) {
    _last = s.id;
    return s;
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
    'notFirst': ?_notFirst,
    'from': {for (final e in _from.entries) e.key: e.value.encode()},
    'levels': _level,
  };

  Map<String, Object?> get doneJson => {for (final e in _done.entries) e.key: e.value.encode()};

  void _deal(int n) {
    epoch = n;
    position = -1;
    _notFirst = _last;
    _from = {for (final e in _done.entries) e.key: e.value.copy()};
    _level = {for (final l in _languages.keys) l: _levels[l] ?? 1};
    _order();
  }

  void _order() {
    List<ScribbleSentence> choose(String? picked) => [
      for (final e in _languages.entries)
        ...sentencesFor(e.value, ticked: _ticked, picked: picked, level: _level[e.key] ?? 1),
    ];
    var chosen = choose(_picked);
    // The picked topic is in no language learned any more.
    if (chosen.isEmpty) chosen = choose(null);
    final r = Mulberry32(hash32([_seed, epoch]));
    double weight(ScribbleSentence s) => switch (s.level - (_level[s.lang] ?? 1)) {
      <= 0 => 4,
      1 => 2,
      _ => 1,
    };
    // A weighted shuffle: each draws a number, the heavy ones a small one.
    final drawn = [for (final s in chosen) (s, -math.log(1 - r.next()) / weight(s))]
      ..sort((a, b) => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$1.id.compareTo(b.$1.id));
    bool before(ScribbleSentence s) => _from[s.lang]?.has(s.number) ?? false;
    _cards = _mixed([
      for (final (s, _) in drawn) if (!before(s)) s,
    ]);
    _cards = _mixed([for (final (s, _) in drawn) if (before(s)) s], after: _cards);
    if (_cards.length > 1 && _cards.first.id == _notFirst) {
      _cards.insert(1, _cards.removeAt(0));
    }
  }

  /// [l] behind [after], a little out of order so that neighbours differ.
  static List<ScribbleSentence> _mixed(List<ScribbleSentence> l, {List<ScribbleSentence> after = const []}) {
    const reach = 14;
    final left = [...l], out = [...after];
    while (left.isNotEmpty) {
      var best = 0, least = 1 << 30;
      final a = out.lastOrNull, b = out.length > 1 ? out[out.length - 2] : null;
      for (var i = 0; i < left.length && i < reach && least > 0; i++) {
        final s = left[i];
        final cost = a == null
            ? 0
            : (a.lang == s.lang && a.topics.first == s.topics.first ? 4 : 0) +
                  (a.kind == s.kind ? 3 : 0) +
                  (b != null && a.isLetter == s.isLetter && b.isLetter == s.isLetter ? 2 : 0);
        if (cost < least) {
          least = cost;
          best = i;
        }
      }
      out.add(left.removeAt(best));
    }
    return out;
  }
}
