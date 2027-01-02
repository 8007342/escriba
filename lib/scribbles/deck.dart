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

/// Numbers, one bit each: which gaps were answered right.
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

/// When each gap was last shown, by its number, the newest last. Six bytes
/// each as it is stored: the number, and the hour.
class GapsShown {
  GapsShown();

  factory GapsShown.decode(Object? s) {
    final out = GapsShown();
    try {
      final b = s is String ? base64Decode(s) : Uint8List(0);
      int three(int at) => b[at] << 16 | b[at + 1] << 8 | b[at + 2];
      for (var i = 0; i + 6 <= b.length; i += 6) {
        out.add(three(i), _from.add(Duration(hours: three(i + 3))));
      }
    } on FormatException {
      // Damaged: nothing was shown.
    }
    return out;
  }

  static final _from = DateTime.utc(2026);

  /// More than any language has; the oldest go first.
  static const _most = 6000;

  final Map<int, DateTime> _at = {};

  DateTime? operator [](int n) => _at[n];
  Iterable<int> get numbers => _at.keys;

  void add(int n, DateTime at) {
    _at
      ..remove(n)
      ..[n] = at;
    if (_at.length > _most) _at.remove(_at.keys.first);
  }

  String encode() {
    final b = Uint8List(_at.length * 6);
    var i = 0;
    void three(int v) {
      b[i++] = v >> 16;
      b[i++] = v >> 8;
      b[i++] = v;
    }

    for (final MapEntry(key: n, value: at) in _at.entries) {
      three(n);
      three(at.difference(_from).inHours.clamp(0, 0xFFFFFF));
    }
    return base64Encode(b);
  }
}

/// The sentences of one language by the learner's topics: [picked] alone, or
/// those of [ticked], or all.
List<ScribbleSentence> sentencesFor(
  List<ScribbleSentence> all, {
  required Set<String> ticked,
  String? picked,
}) {
  if (picked != null) return [for (final s in all) if (s.topics.contains(picked)) s];
  final everything = ticked.containsAll(topicsBeforeScribbles) && ticked.every(topicsBeforeScribbles.contains);
  if (ticked.isEmpty || everything) return all;
  final own = [for (final s in all) if (s.topics.any(ticked.contains)) s];
  return own.isEmpty ? all : own;
}

/// The shuffle: an order drawn by chance, from which each showing takes the
/// first one that suits the learner as they are now. What was shown is kept by
/// gap and by sentence, whatever the topics, the languages and the number of
/// sentences do meanwhile (`r4-plenty`). In this order come
///
/// - sentences never shown;
/// - sentences that rested, with another word missing than before;
/// - gaps that rested, those answered right longer than the others;
///
/// of the learner's topics, then of their neighbours, then of any topic; and
/// only then what was shown in the last days, the longest ago first, and last
/// of all what was shown in this session.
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
    final key = '${hash32([hashText(langs.keys.join(',')), hashText((ticked.toList()..sort()).join(',')), hashText(picked ?? '')])}';
    final d = ScribbleDeck._(level ?? _beginner, fits ?? ((_) => true), whole('seed', newSeed) & 0xFFFFFFFF, key)
      ..position = whole('pos', -1)
      ..recentTemplates = [for (final t in j['recentTemplates'] is List ? j['recentTemplates'] as List : const []) '$t']
      ..shownAt = j['shownAt'] is int ? DateTime.fromMillisecondsSinceEpoch(j['shownAt'] as int) : null
      .._last = j['last'] is String ? j['last'] as String : null;
    if (done is Map) {
      for (final e in done.entries) {
        d._done['${e.key}'] = SentenceSet.decode(e.value);
      }
    }
    if (j['seen'] case final Map seen) {
      for (final e in seen.entries) {
        d._shown['${e.key}'] = GapsShown.decode(e.value);
      }
    }
    d._sort(langs, ticked, picked);
    // What a deck of an earlier version had shown, one bit each.
    if (j['shown'] case final Map old) {
      for (final e in old.entries) {
        final was = SentenceSet.decode(e.value);
        for (final s in langs[e.key] ?? const <ScribbleSentence>[]) {
          if (was.has(s.number)) (d._shown[s.lang] ??= GapsShown()).add(s.number, d.shownAt ?? GapsShown._from);
        }
      }
    }
    ScribbleSentence? find(Object? id) => d._all.where((s) => s.id == id).firstOrNull;
    d._before = find(d._last);
    d._beforeThat = find(j['lastButOne']);
    // With other languages or topics the next one comes, not the last again.
    if (j['key'] == key) d.current = d._before;
    return d;
  }

  ScribbleDeck._(this._level, this._fits, this._seed, this._key);

  static ScribbleLevel _beginner(String lang) => ScribbleLevel(ScriptProficiency.fromReport(lang, SelfReport.never));

  final ScribbleLevel Function(String lang) _level;
  final bool Function(ScribbleSentence s) _fits;
  final int _seed;
  final String _key;

  /// How many were shown before this one; -1 before the first.
  int position = -1;
  DateTime? shownAt;

  /// The newest first.
  List<String> recentTemplates = [];

  /// The last one shown: it never comes twice running.
  String? _last;

  /// The two shown last: neighbours differ.
  ScribbleSentence? _before, _beforeThat;

  final Map<String, SentenceSet> _done = {};
  final Map<String, GapsShown> _shown = {};

  /// Every sentence of the languages learned, in the order drawn, and how far
  /// each is from the topics: 0 in them, 1 a neighbour, 2 any other.
  List<ScribbleSentence> _all = const [];
  final Map<ScribbleSentence, int> _far = Map.identity();

  /// No language learned has scribbles.
  bool get isEmpty => _all.isEmpty;

  /// The sentences of the learner's topics, in the order drawn.
  List<ScribbleSentence> get cards => [for (final s in _all) if (_far[s] == 0) s];

  /// The one now shown.
  ScribbleSentence? current;

  /// The look of this showing.
  int get seed => hash32([_seed, 0, position]); // the 0: pages look as they did in 1.3.0

  /// The next one, always another than the last.
  ScribbleSentence? next(DateTime now) {
    final s = _choose(now);
    if (s == null) return null;
    position++;
    shownAt = now;
    current = s;
    (_shown[s.lang] ??= GapsShown()).add(s.number, now);
    _beforeThat = _before;
    _before = s;
    _last = s.id;
    return s;
  }

  /// Ranks of [_waits]: shown in the last days, and in this session.
  static const _tooSoon = 100, _justNow = 103;

  /// The best of the first ones in the order that ask for what the learner
  /// should write now.
  ScribbleSentence? _choose(DateTime now) {
    if (_all.isEmpty) return null;
    final levels = {for (final l in {for (final s in _all) s.lang}) l: _level(l)};
    // What there is of what each level asks for, or the nearest to it.
    final steps = {for (final e in levels.entries) e.key: _steps(e.key, e.value)};
    var open = [for (final s in _all) if (steps[s.lang]!.contains(s.task) && _fits(s)) s];
    if (open.isEmpty) open = _all;
    final others = [for (final s in open) if (!_sameSentence(s, _before)) s];
    if (others.isNotEmpty) open = others;

    final waits = _waits(open, now), best = <String, int>{};
    for (final s in open) {
      best[s.lang] = math.min(best[s.lang] ?? 1000, waits[s]!.rank);
    }
    final r = Mulberry32(hash32([_seed, position + 1, 5]));
    // Languages in turn by chance, but for one that could only repeat itself.
    final some = [for (final l in best.keys) if (best[l]! < _tooSoon) l];
    final langs = some.isEmpty ? best.keys.toList() : some, lang = langs[r.below(langs.length)];
    final level = levels[lang]!, rank = best[lang]!;
    var same = [for (final s in open) if (s.lang == lang && waits[s]!.rank == rank) s];
    // Of those shown before, the ones that waited longest.
    if (rank % 3 != 0) {
      same.sort((a, b) => waits[b]!.ago.compareTo(waits[a]!.ago));
      same = same.sublist(0, math.max(math.min(6, same.length), same.length ~/ 4));
    }
    final can = [for (final t in steps[lang]!) t];
    final task = r.weighted(can, (t) => math.max(1e-6, level.shareOf(t)));
    final wanted = [for (final s in same) if (s.task == task) s];
    ScribbleSentence? chosen;
    var least = double.infinity;
    // Among a few dozen by chance, or a wide shuffle would mean nothing.
    for (final (i, s) in (wanted.isEmpty ? same : wanted).indexed) {
      final cost = level.misfit(s) + _likeBefore(s) + 0.03 * i;
      if (cost < least) {
        least = cost;
        chosen = s;
      }
    }
    return chosen;
  }

  /// For each of [open], its place in the order the class describes: the lower
  /// [rank] comes first; and how many were shown since, counted less for one
  /// that was answered.
  Map<ScribbleSentence, ({int rank, double ago})> _waits(List<ScribbleSentence> open, DateTime now) {
    // When a sentence was last shown with whichever gap, and how long ago.
    final last = <String, DateTime>{}, place = <String, int>{};
    for (final l in {for (final s in open) s.lang}) {
      final shown = _shown[l];
      if (shown == null) continue;
      final order = {for (final (i, n) in shown.numbers.indexed) n: i};
      for (final s in _all) {
        final at = s.lang == l ? shown[s.number] : null;
        if (at == null) continue;
        final k = _textOf(s), i = order[s.number]!;
        if (i < (place[k] ?? -1)) continue;
        place[k] = i;
        last[k] = at;
      }
    }
    final count = {for (final e in _shown.entries) e.key: e.value.numbers.length};
    bool rested(DateTime at, Duration d) => now.difference(at).abs() >= d;
    return Map.identity()..addAll({
      for (final s in open) s: () {
        final done = isDone(s), at = last[_textOf(s)] ?? (done ? GapsShown._from : null);
        if (at == null) return (rank: 3 * _far[s]!, ago: 0.0);
        final gap = _shown[s.lang]?[s.number] ?? (done ? GapsShown._from : null);
        final ago = (count[s.lang] ?? 0) - (place[_textOf(s)] ?? -1).toDouble();
        final apart = rested(at, ScribbleConfig.apart);
        final rank = apart && gap == null
            ? 3 * _far[s]! + 1
            : apart && rested(gap!, done ? ScribbleConfig.restsDone : ScribbleConfig.restsOpen)
            ? 3 * _far[s]! + 2
            : rested(at, ScribbleConfig.session)
            ? _tooSoon
            : _justNow;
        return (rank: rank, ago: done ? 0.7 * ago : ago);
      }(),
    });
  }

  /// A sentence is the same to the eye whichever of its words is missing.
  final Map<ScribbleSentence, String> _texts = Map.identity();
  String _textOf(ScribbleSentence s) => _texts[s] ??= '${s.lang} ${s.full}';
  bool _sameSentence(ScribbleSentence s, ScribbleSentence? o) => o != null && _textOf(s) == _textOf(o);

  /// The tasks [level] asks for that [lang] has sentences for; none: the
  /// nearest it has, an easier one before a harder one.
  Set<ScribbleTask> _steps(String lang, ScribbleLevel level) {
    final there = <ScribbleTask, int>{};
    for (final s in _all) {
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
    'pos': position,
    'key': _key,
    'recentTemplates': recentTemplates,
    if (shownAt case final t?) 'shownAt': t.millisecondsSinceEpoch,
    'last': ?_last,
    'lastButOne': ?_beforeThat?.id,
    'seen': {for (final e in _shown.entries) e.key: e.value.encode()},
  };

  Map<String, Object?> get doneJson => {for (final e in _done.entries) e.key: e.value.encode()};

  void _sort(Map<String, List<ScribbleSentence>> languages, Set<String> ticked, String? picked) {
    List<ScribbleSentence> choose(String? picked) => [
      for (final l in languages.values) ...sentencesFor(l, ticked: ticked, picked: picked),
    ];
    var own = choose(picked);
    // The picked topic is in no language learned any more.
    if (own.isEmpty) own = choose(null);
    // Topics met in the same sentence as one of the learner's are its neighbours.
    final near = {for (final s in own) ...s.topics};
    final all = [for (final l in languages.values) ...l]..sort((a, b) => a.id.compareTo(b.id));
    for (final s in all) {
      _far[s] = near.contains(s.topics.first) ? 1 : 2;
    }
    for (final s in own) {
      _far[s] = 0;
    }
    _all = Mulberry32(_seed).shuffled(all);
  }
}
