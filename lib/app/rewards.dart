/// Levels, praise and effects (`nf-ink-and-bling` D2 to D8).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/services.dart' show rootBundle;

import '../grading/assessment.dart';
import '../grading/style_profile.dart';
import '../ink/render/pen.dart' show Shimmer;
import '../learning/hint_timing.dart';
import '../learning/mastery.dart';
import '../learning/pacing_config.dart' show LearnerProfile;
import '../learning/reward_backoff.dart';
import 'script_info.dart';
import 'services.dart';
import 'view_models.dart' show BestQualityView;

export '../learning/assistance.dart' show Assistance;
export '../learning/reward_backoff.dart' show RewardConfig;

enum RewardLevel { pass, good, woah }

/// What can happen to the learner's ink, once, after a fine attempt (design
/// D4). The names are stored: `meta.effect`, `settings['reward']`.
enum Effect {
  glint(RewardLevel.good, 900),
  wetInk(RewardLevel.good, 900),
  lineLight(RewardLevel.good, 400),
  bloom(RewardLevel.good, 800),
  goldLeaf(RewardLevel.woah, 1200),
  raisedLight(RewardLevel.woah, 900),
  starPoints(RewardLevel.woah, 1100),
  seal(RewardLevel.woah, 350),
  illumination(RewardLevel.woah, 1400);

  const Effect(this.level, this.ms);

  final RewardLevel level;

  /// How long it takes, in milliseconds.
  final int ms;

  static Effect? byName(String? name) => name == null ? null : values.asNameMap()[name];
}

/// Keys of the qualities that are no `QualityFeature`.
const matchQuality = 'match', orderQuality = 'order';

/// The qualities of the hand, in the thermometer's order.
const handQualities = [
  QualityFeature.baseline,
  QualityFeature.size,
  QualityFeature.aspect,
  QualityFeature.slant,
  QualityFeature.fluency,
  QualityFeature.smoothness,
  QualityFeature.width,
  matchQuality,
  orderQuality,
];

/// Settings of this feature in `Profile.settings`.
abstract final class RewardKeys {
  static const reward = 'reward';
  static const shine = 'shine';
  static const thermo = 'thermo';
}

/// One checked attempt, as the rewards and the toned feedback see it.
class AttemptFacts {
  const AttemptFacts({
    required this.assessment,
    required this.script,
    required this.itemKey,
    required this.text,
    required this.isWord,
    required this.square,
    required this.strokes,
    required this.firstTry,
    required this.reached,
    required this.recall,
    required this.state,
    this.met = false,
    this.bestBeauty,
    this.hand,
    this.unfinished = false,
    this.wordQuality,
    this.mayShine = true,
  });

  final Assessment assessment;

  /// Of a word: how finely it is written (`wordQuality`).
  final QualityResult? wordQuality;

  /// Of a word: whether the last woah is long enough ago. Words are asked all
  /// day long, and each of them must stay something special.
  final bool mayShine;

  QualityResult? get quality => assessment.quality ?? wordQuality;

  /// How well it fits the model; words that were read letter by letter in real
  /// hands have only their likeness.
  double get match => assessment.scores.match > 0 || !isWord ? assessment.scores.match : assessment.scores.shape;

  /// Track id, and the key the item's state is stored under.
  final String script, itemKey;

  /// What was asked for.
  final String text;
  final bool isWord;

  /// Written in square cells.
  final bool square;

  /// Strokes written.
  final int strokes;
  final bool firstTry;
  final HintStep reached;

  /// The card asked for it from memory.
  final bool recall;

  /// The item before this attempt: its state, `ItemState.met` and
  /// `ItemState.bestBeauty`.
  final MasteryState state;
  final bool met;
  final double? bestBeauty;

  /// The second hand it was asked in (null: the first).
  final String? hand;

  /// Checked while it still looked unfinished.
  final bool unfinished;
}

/// The measured qualities of [f], 0..1, by key. What the device or the
/// script does not measure is absent.
Map<String, double> qualitiesOf(AttemptFacts f) {
  final a = f.assessment, q = f.quality;
  if (!a.legible || q == null) return const {};
  final o = a.order;
  return {
    for (final e in q.scores.entries)
      if (handQualities.contains(e.key)) e.key: e.value,
    if (!a.ownShape && f.match > 0) matchQuality: f.match,
    if (o != null) orderQuality: [o.countScore, o.orderScore, o.directionScore].reduce(math.min),
  };
}

bool _orderRight(StrokeOrderResult o) => o.countOk && o.orderErrors.isEmpty && o.directionErrors.isEmpty;

/// The level of [f] (null: not legible). It reads the measured beauty, never
/// the learner's taste, and no setting changes it.
///
/// A word is known by its form alone: what its movement should be like was
/// never measured. It is a woah only now and then ([AttemptFacts.mayShine]).
RewardLevel? levelOf(AttemptFacts f, {RewardConfig config = const RewardConfig()}) {
  final a = f.assessment, q = f.quality;
  if (!a.legible) return null;
  if (q == null || f.unfinished) return RewardLevel.pass;
  if (f.isWord) return _levelOfWord(f, q, config);
  final weights = StyleProfile.defaultFor(ScriptInfo.of(f.script).gradingKey).weights;
  final measured = [
    for (final e in q.scores.entries)
      if ((weights[e.key] ?? 0) > 0) e.value,
  ];
  if (measured.isEmpty) return RewardLevel.pass;
  final weakest = measured.reduce(math.min), match = f.match;
  final o = a.order;
  final fine = f.strokes <= 2 ? config.woahFewStrokesBeauty : config.woahBeauty;
  if (!a.ownShape &&
      f.firstTry &&
      f.reached.index < HintStep.fadeIn.index &&
      q.beauty >= fine &&
      weakest >= config.woahWeakest &&
      match >= config.woahMatch &&
      q.scores.length >= config.woahFeatures &&
      (o == null || _orderRight(o))) {
    return RewardLevel.woah;
  }
  // Of a shape of one's own no model says how well it matches: it must at
  // least not be close to another letter.
  return q.beauty >= config.goodBeauty &&
          weakest >= config.goodWeakest &&
          (a.ownShape ? a.confusedWith == null : match >= config.goodMatch)
      ? RewardLevel.good
      : RewardLevel.pass;
}

RewardLevel _levelOfWord(AttemptFacts f, QualityResult q, RewardConfig config) {
  final form = [for (final k in const [QualityFeature.size, QualityFeature.aspect, QualityFeature.baseline]) ?q.scores[k]];
  // Dots that are read, but far from their letter, are not fine.
  final astray = f.assessment.detail.marks.any((m) => m.off.length > config.goodWordMarks);
  if (form.isEmpty || astray || f.assessment.confusedWith != null) return RewardLevel.pass;
  final mean = form.reduce((a, b) => a + b) / form.length, weakest = form.reduce(math.min);
  if (f.mayShine &&
      f.firstTry &&
      f.reached.index < HintStep.fadeIn.index &&
      mean >= config.woahWordMean &&
      weakest >= config.woahWordWeakest &&
      f.match >= (f.assessment.ownShape ? config.woahWordLikeness : config.woahWordMatch)) {
    return RewardLevel.woah;
  }
  return mean >= config.goodWordMean && weakest >= config.goodWordWeakest && f.match >= config.goodWordMatch ? RewardLevel.good : RewardLevel.pass;
}

/// The effects [f] at [level] has earned, whatever the backoff says. [still]:
/// reduced motion, where a glint would be nothing at all.
List<Effect> earnedEffects(AttemptFacts f, RewardLevel level, {bool goldInk = false, bool still = false}) {
  final q = qualitiesOf(f);
  double of(String key) => q[key] ?? 0;
  final wellPlaced = of(QualityFeature.size) >= 0.90 && of(QualityFeature.aspect) >= 0.90;
  final o = f.assessment.order;
  final golden = (f.quality?.beauty ?? 0) >= 0.93;
  final out = [
    for (final e in Effect.values)
      if (e.level == level &&
          switch (e) {
            Effect.glint => !still && math.max(of(QualityFeature.smoothness), of(QualityFeature.fluency)) >= 0.90,
            Effect.wetInk => (q[QualityFeature.width] ?? of(matchQuality)) >= 0.85,
            // A square cell has no line to sit on.
            Effect.lineLight => !f.square && of(QualityFeature.baseline) >= 0.95,
            Effect.bloom => wellPlaced,
            Effect.goldLeaf => golden && !goldInk,
            Effect.raisedLight => wellPlaced || golden && goldInk,
            Effect.starPoints => of(matchQuality) >= 0.90,
            Effect.seal => f.square && o != null && _orderRight(o) && of(matchQuality) >= 0.85,
            Effect.illumination =>
              !f.square && of(QualityFeature.baseline) >= 0.90 && of(QualityFeature.size) >= 0.90,
          })
        e,
  ];
  return out.isEmpty && level == RewardLevel.woah ? const [Effect.starPoints] : out;
}

/// The praise of `assets/content/praise.json`: per language tag a note for
/// each quality and one for the whole, with an English gloss.
class PraiseNotes {
  const PraiseNotes(this._notes);

  factory PraiseNotes.parse(String json) => PraiseNotes({
    for (final l in (jsonDecode(json) as Map).entries)
      '${l.key}': {for (final n in (l.value as Map).entries) '${n.key}': (n.value as List).cast<String>()},
  });

  static const none = PraiseNotes({});
  static const asset = 'assets/content/praise.json';

  /// The note for the whole, and "your best one yet".
  static const whole = 'whole', best = 'best';

  final Map<String, Map<String, List<String>>> _notes;

  bool has(String tag) => _notes[tag] != null;
  String? note(String tag, String key) => _notes[tag]?[key]?.first;

  /// What the note means, by language.
  Map<String, String> meanings(String tag, String key) => {
    'en': ?(_notes[tag]?[key]?.elementAtOrNull(1) ?? note('en', key)),
    for (final l in const ['es', 'fr']) l: ?note(l, key),
  };
}

/// What the page shows for an attempt.
class RewardView {
  const RewardView({
    required this.level,
    this.note,
    this.gloss,
    this.scriptCode,
    this.bestYet,
    this.effect,
    this.hold = Duration.zero,
  });

  final RewardLevel level;

  /// The praise in the language learned, its script (ISO 15924), and its
  /// gloss in a language understood.
  final String? note, scriptCode, gloss;

  /// "Your best one yet", in a language understood (null: it is not).
  final String? bestYet;

  /// Id of the effect to play (null: none).
  final String? effect;

  /// The next card waits at least this long.
  final Duration hold;
}

/// The values of the thermometer for [script], from what is stored under
/// [RewardKeys.thermo]: the mean of the best attempts, for every quality
/// measured often enough. Pressure alone depends on the pen; when nothing
/// ever measured it, its value is null.
List<BestQualityView> bestQualitiesOf(Object? stored, String script, {RewardConfig config = const RewardConfig()}) {
  final lists = _mapIn(stored, script), counts = _mapIn(_mapIn(stored, 'avg'), script);
  int seen(String key) => counts[key] is List ? ((counts[key] as List)[1] as num).toInt() : 0;
  final any = handQualities.any((k) => seen(k) >= config.shownFrom);
  return [
    for (final k in handQualities)
      if (seen(k) >= config.shownFrom && lists[k] is List)
        BestQualityView(feature: k, value: _mean((lists[k] as List).cast<num>()))
      else if (any && k == QualityFeature.width && seen(k) == 0)
        const BestQualityView(feature: QualityFeature.width, value: null),
  ];
}

Map<String, Object?> _mapIn(Object? m, String key) =>
    m is Map && m[key] is Map ? (m[key] as Map).cast<String, Object?>() : const {};

double _mean(List<num> l) => l.fold<double>(0, (a, b) => a + b) / l.length;

/// [best] (highest first) with [score] added, if that raises it: a full list
/// drops its lowest, and one still filling takes nothing below its mean, so
/// the thermometer never falls. The first few, not shown yet, all count.
List<double> withBest(List<double> best, double score, {RewardConfig config = const RewardConfig()}) {
  final full = best.length >= config.bestKept;
  if (full && score <= best.last || !full && best.length >= config.shownFrom && score < _mean(best)) return best;
  final out = [...best, score]..sort((a, b) => b.compareTo(a));
  return out.length > config.bestKept ? out.sublist(0, config.bestKept) : out;
}

/// Decides what a checked attempt earns, and remembers it.
class Rewards {
  /// [stillMotion]: whether the learner asked for reduced motion.
  Rewards(this.services, {this.config = const RewardConfig(), bool Function()? stillMotion})
    : _still = stillMotion ?? _platformStill {
    unawaited(loadPraise());
  }

  /// Settings, the learner's profile and the clock.
  final AppServices services;
  final RewardConfig config;
  final bool Function() _still;

  /// The notes, once loaded; until then the levels show without words.
  static PraiseNotes _praise = PraiseNotes.none;

  static Future<void> loadPraise() async {
    if (!identical(_praise, PraiseNotes.none)) return;
    try {
      _praise = PraiseNotes.parse(await rootBundle.loadString(PraiseNotes.asset));
    } on Object {
      // Tried again when the app starts next.
    }
  }

  /// Longest time the grey model and the red strokes take to go before an
  /// effect starts, and the rest after it.
  static const fadeFirst = Duration(milliseconds: 250), restAfter = Duration(milliseconds: 250);

  /// Bounds of the whole wait after a woah with its effect (design D4, 10),
  /// and the time to read the note of one without.
  static const woahLeast = Duration(milliseconds: 1600), woahMost = Duration(milliseconds: 2200);
  static const woahRead = Duration(milliseconds: 1200);

  static bool _platformStill() => PlatformDispatcher.instance.accessibilityFeatures.disableAnimations;


  /// What the open card has shown and not yet stored: an attempt reopened
  /// and judged again plays no second effect and does not lose its first.
  Effect? _cardEffect;
  bool _counted = false;
  String? _cardNote;

  bool _lit = false, _wasHot = false;

  bool get _shine => services.profile.settings[RewardKeys.shine] != false;
  Object? get _stored => services.profile.settings[RewardKeys.reward];
  RewardBackoff get _backoff => RewardBackoff.fromJson(_stored, config: config);

  /// Cards so far, and the card each note was last used on.
  int get _cards => _stored is Map ? ((_stored as Map)['cards'] as num? ?? 0).toInt() : 0;
  Map<String, Object?> get _notes => _mapIn(_stored, 'notes');

  void _save(RewardBackoff b, int cards, {Map<String, Object?>? thermo}) {
    final notes = {
      for (final e in _notes.entries)
        if (cards - (e.value as num) <= config.praiseRest) e.key: e.value,
      ?_cardNote: cards,
    };
    _cardNote = null;
    final p = services.profile;
    unawaited(
      services.updateProfile(
        p.copyWith(
          settings: {
            ...p.settings,
            RewardKeys.reward: {...b.toJson(), 'cards': cards, 'notes': notes},
            RewardKeys.thermo: ?thermo,
          },
        ),
      ),
    );
  }

  /// Whether a word written now may be a woah ([AttemptFacts.mayShine]).
  bool get mayShine => _cardEffect == null && _backoff.allowsNext(services.clock());

  /// What to show for [f]. Called when the verdict appears. It stores
  /// nothing: the learner may reopen the attempt and be judged again.
  RewardView? decide(AttemptFacts f) {
    final level = levelOf(f, config: config);
    if (level == null) return null;
    final (:note, :gloss, :scriptCode) = _noteFor(f, level);
    final before = f.bestBeauty, beauty = f.assessment.quality?.beauty;
    final bestYet = level != RewardLevel.woah && !f.isWord && before != null && beauty != null && beauty - before >= config.bestYetBy;
    Effect? effect;
    if (level != RewardLevel.pass && f.firstTry && _cardEffect == null && _shine) {
      final b = _backoff;
      if (b.allowsNext(services.clock())) {
        final earned = earnedEffects(f, level, goldInk: services.pen.shimmer == Shimmer.gold, still: _still());
        effect = _cardEffect = Effect.byName(b.longestAgo([for (final e in earned) e.name]));
      }
    }
    return RewardView(
      level: level,
      note: note,
      gloss: gloss,
      scriptCode: scriptCode,
      bestYet: bestYet ? services.explained(_sayings(PraiseNotes.best), needed: false)?.text : null,
      effect: effect?.name,
      hold: _holdFor(level, effect),
    );
  }

  Duration _holdFor(RewardLevel level, Effect? effect) {
    if (effect == null) return level == RewardLevel.woah ? woahRead : Duration.zero;
    final all = fadeFirst + Duration(milliseconds: effect.ms) + restAfter;
    if (level != RewardLevel.woah) return all;
    return all < woahLeast
        ? woahLeast
        : all > woahMost
        ? woahMost
        : all;
  }

  Map<String, String> _sayings(String key) => {
    for (final l in const ['en', 'es', 'fr']) l: ?_praise.note(l, key),
  };

  ({String? note, String? gloss, String? scriptCode}) _noteFor(AttemptFacts f, RewardLevel level) {
    const nothing = (note: null, gloss: null, scriptCode: null);
    if (level == RewardLevel.pass) return nothing;
    final track = services.catalog.track(f.script);
    final own = track?.language?.tag;
    final understood = services.understood;
    final native = own != null && _praise.has(own);
    if (!native && !understood.contains('en')) return nothing;
    final tag = native ? own : 'en';
    final key = level == RewardLevel.woah ? PraiseNotes.whole : _qualityToPraise(f, tag);
    final note = key == null ? null : _praise.note(tag, key);
    if (key == null || note == null) return nothing;
    if (level != RewardLevel.woah) _cardNote = '$tag.$key';
    return (
      note: note,
      gloss: understood.contains(tag)
          ? null
          : services.explained(_praise.meanings(tag, key), track: f.script, needed: false)?.text,
      scriptCode: native ? ScriptInfo.of(f.script).iso : 'Latn',
    );
  }

  /// The quality worth a note: the one furthest above this learner's own
  /// average, among those that are very good and were not praised lately.
  String? _qualityToPraise(AttemptFacts f, String tag) {
    final averages = _mapIn(_mapIn(services.profile.settings[RewardKeys.thermo], 'avg'), f.script);
    final notes = _notes;
    final card = _cards + 1;
    String? best;
    var gain = double.negativeInfinity;
    final q = qualitiesOf(f);
    for (final k in handQualities) {
      final score = q[k];
      if (score == null || score < config.praiseFrom || _praise.note(tag, k) == null) continue;
      // "Upright" is said of block letters.
      if (k == QualityFeature.slant && tag == 'he' && f.hand != null) continue;
      // One stroke is always in order.
      if (k == orderQuality && f.strokes < 2) continue;
      final last = notes['$tag.$k'] as num?;
      if (last != null && '$tag.$k' != _cardNote && card - last <= config.praiseRest) continue;
      final average = averages[k] is List ? ((averages[k] as List).first as num).toDouble() : config.praiseUsual;
      if (score - average > gain) {
        best = k;
        gain = score - average;
      }
    }
    return best;
  }

  /// The first try [f] counts now, with what was shown for it. [hot]:
  /// `Heat.hot` after it.
  void recorded(AttemptFacts f, RewardView? shown, {required bool hot}) {
    final b = _backoff..card(services.clock());
    if (_cardEffect != null) b.effect(_cardEffect!.name);
    _counted = true;
    final mayBurn = services.learnerProfile != LearnerProfile.child && !_still() && _shine;
    if (!hot) {
      _lit = false;
    } else if (!_wasHot && !_lit && mayBurn && b.allowsNow) {
      _lit = true;
      b.effect();
    }
    _wasHot = hot;
    _save(b, _cards + 1, thermo: _measured(f));
  }

  /// The thermometer and the averages with the first try [f] (null: it
  /// measured nothing).
  Map<String, Object?>? _measured(AttemptFacts f) {
    // The thermometer is of letters.
    if (f.isWord) return null;
    final q = qualitiesOf(f);
    if (q.isEmpty) return null;
    final all = services.profile.settings[RewardKeys.thermo];
    final lists = _mapIn(all, f.script), averages = _mapIn(_mapIn(all, 'avg'), f.script);
    List<double> of(Object? l) => l is List ? [for (final n in l) (n as num).toDouble()] : const [];
    double short(double v) => (v * 1000).round() / 1000;
    return {
      if (all is Map) ...all.cast<String, Object?>(),
      f.script: {...lists, for (final e in q.entries) e.key: withBest(of(lists[e.key]), short(e.value), config: config)},
      'avg': {
        ..._mapIn(all, 'avg'),
        f.script: {
          ...averages,
          for (final e in q.entries)
            e.key: switch (of(averages[e.key])) {
              [final mean, final n] => [mean + (e.value - mean) / (n + 1), n.toInt() + 1],
              _ => [e.value, 1],
            },
        },
      },
    };
  }

  /// Added to the stored attempt's `meta` (`level`, `effect`).
  Map<String, Object?> metaOf(RewardView? shown) =>
      shown == null ? const {} : {'level': shown.level.name, 'effect': ?_effectOf(shown)};

  /// A first try judged again keeps the effect it already had.
  String? _effectOf(RewardView shown) => shown.effect ?? (_counted ? null : _cardEffect?.name);

  /// `ItemState.bestBeauty` after a first try.
  double? bestBeautyAfter(double? before, Assessment a) {
    final b = a.legible ? a.quality?.beauty : null;
    return b == null || before != null && before >= b ? before : b;
  }

  /// The warm edge is lit.
  bool get fire => _lit && _shine;

  /// A new card is open.
  void cardShown() {
    // Seen, but not stored yet: the card was put off before its first try
    // counted, or a later try was praised.
    final effect = _counted ? null : _cardEffect;
    if (effect != null || _cardNote != null) {
      final b = _backoff;
      if (effect != null) b.effect(effect.name);
      _save(b, _cards);
    }
    _cardEffect = null;
    _cardNote = null;
    _counted = false;
  }

  /// A new round starts.
  void roundStarted() => _lit = _wasHot = false;
}
