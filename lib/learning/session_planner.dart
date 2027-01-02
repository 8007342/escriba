import 'dart:math' as math;

import 'package:fsrs/fsrs.dart' as fsrs;

import 'assistance.dart';
import 'baseline.dart';
import 'director.dart';
import 'hand_reader.dart';
import 'heat.dart';
import 'item_state.dart';
import 'mastery.dart';
import 'models.dart';
import 'nearness.dart';
import 'pacing_config.dart';
import 'placement.dart';
import 'practice_focus.dart';
import 'proficiency.dart';
import 'scheduling.dart';
import 'stats.dart';

part 'hand_path.dart';
part 'near_path.dart';
part 'word_choice.dart';
part 'word_pace.dart';

/// Why a card is in the queue (practice-session "Never-empty practice
/// queue").
enum CardPurpose {
  /// A learning item on its acquisition ladder, or a new item at demo.
  ladder,

  /// A due spaced-repetition review.
  review,

  /// A placement probe card (recall, "I don't know" allowed).
  placement,

  /// A new item introduced at recall because the learner probably knows it.
  probeFirst,

  /// The learner said "I know this": one recall. Legible places the item;
  /// otherwise the ordinary ladder goes on, with no other consequence.
  claim,

  /// A word spelled with acquired letters.
  word,

  /// An early review of a weak acquired item, when nothing above is left.
  consolidation,

  /// Interleaved confusable-contrast recall pairing two visually/phonetically
  /// similar acquired items (e.g. Katakana シ vs ツ).
  contrast,

  /// Lightweight 3-rep rhythmic burst strip for accurate-but-slow items.
  burst,

  /// Part of the end-on-a-likely-win closing run.
  closing,
}

/// Knowledge facet tested by a card (multi-facet FSRS: form, audio dictation,
/// meaning-to-write without transliteration, or reading/recognition).
enum CardFacet { form, dictation, meaningToWrite, reading }

/// Adaptive 85% Zone-of-Proximal-Development operating zone.
enum ZpdZone { accelerate, optimal, support }

/// One prompt card the session presents.
class Card {
  const Card({
    required this.itemId,
    required this.script,
    required this.assistance,
    required this.isNew,
    required this.isReview,
    this.isClosing = false,
    this.purpose = CardPurpose.ladder,
    this.isWord = false,
    this.facet = CardFacet.form,
    this.stripCount = 1,
    this.hand,
    this.reads,
    this.teaches = false,
  });

  final String itemId;
  final String script;
  final Assistance assistance;

  /// First presentation of the item (it is being introduced).
  final bool isNew;

  /// Spaced-repetition review of an acquired item that was due.
  final bool isReview;

  /// Part of the end-on-a-likely-win closing run of a struggling session.
  final bool isClosing;
  final CardPurpose purpose;

  /// The item is a word (the learner writes several glyphs).
  final bool isWord;

  /// Which facet of the item is tested on this card.
  final CardFacet facet;

  /// Number of cells in a continuous fluency/burst strip (`1` for single cards,
  /// `3` for rhythmic burst speed drills, `3–5` for continuous fluency strips).
  final int stripCount;

  /// The second hand the model of this card is in (null: the script's first
  /// hand). An answer in either hand is right.
  final String? hand;

  /// The second hand the prompt is drawn in, for the learner to read and
  /// write in the first hand (null: not such a card).
  final String? reads;

  /// A letter known in the script's other hand, learned in this one.
  final bool teaches;

  /// This card with its model in [hand] (null: the first one).
  Card inHand(String? hand) => Card(
        itemId: itemId,
        script: script,
        assistance: assistance,
        isNew: isNew,
        isReview: isReview,
        isClosing: isClosing,
        purpose: purpose,
        isWord: isWord,
        facet: facet,
        stripCount: stripCount,
        hand: hand,
        teaches: teaches,
      );

  /// Audio-only dictation recall card (plays spoken word/sound, hides glyph & translit).
  bool get isDictation => facet == CardFacet.dictation;

  /// A placement or probe-first card: written unaided, with an "I don't
  /// know this one" way out.
  bool get isProbe =>
      purpose == CardPurpose.placement || purpose == CardPurpose.probeFirst || purpose == CardPurpose.claim;

  /// This card as the recall the learner asked for with "I know this".
  Card asClaim() => Card(
        itemId: itemId,
        script: script,
        assistance: Assistance.recall,
        isNew: isNew,
        isReview: false,
        purpose: CardPurpose.claim,
        isWord: isWord,
        hand: hand,
      );

  @override
  String toString() =>
      'Card($itemId, $script, ${assistance.name}${isNew ? ', new' : ''}'
      '${hand == null ? '' : ', in $hand'}${reads == null ? '' : ', read $reads'}'
      '${isReview ? ', review' : ''}${isClosing ? ', closing' : ''}'
      '${purpose == CardPurpose.ladder || purpose == CardPurpose.review ? '' : ', ${purpose.name}'})';
}

enum _Kind { review, learning, fresh, word, extra }

class _Cand {
  _Cand(this.item, this.kind, this.assistance, [this.purpose = CardPurpose.ladder]);
  final LearningItem item;
  final _Kind kind;
  final Assistance assistance;
  final CardPurpose purpose;
}

/// Plans one practice session (practice-session "Session shape",
/// "Interleaved target scripts", "Never-empty practice queue";
/// mastery-pacing "New-item limits", "Placement", "Accelerated
/// acquisition"; D7, D8, D13).
///
/// Call [next] (or iterate [cards], which is lazy) for the next card, and
/// [recordOutcome] after each attempt; the next card depends on outcomes.
/// [next] returns null only at the card cap, after a struggling session's
/// closing run, or when the active scripts have no content at all.
///
/// Selection, recomputed for every card:
/// 0. Placement probe cards first, for scripts whose proficiency record
///    asks for a probe (self-report "a little" / "I can write it"), or
///    whose silent placement started (no self-report, two legible
///    probe-first recalls in a row). When a probe ends, the groups at or
///    below the level found are acquired (placed).
/// 1. Candidates per active script (those in [focus], else the targets):
///    due reviews, learning items (introduced, not acquired), new items in
///    teaching order, words whose letters are all acquired (once the
///    script has ≥ 3 acquired letters), and early reviews of the weakest
///    acquired items. Shared Simplified/Traditional items (same
///    `sharedId`) appear once; a Traditional variant (`variantOf`) waits
///    until its Simplified item is acquired when both scripts are active.
/// 2. Priority: due reviews → learning items → new items → words → early
///    reviews → (last resort) the next new item even when the accuracy
///    gate is closed. When reviews are due, a learning card is allowed
///    only while reviews keep at least 70% of the session's cards. Words
///    take up to a quarter of the cards (half for a learner whose word-
///    tier proficiency is above the first words) ahead of ladder cards.
///    Before these, for an adult: what a new script asks first
///    ([isPlacing]; one failed or skipped card ends it), and the letters up
///    to the level found, which are only presumed known until written, most
///    of them inside a word that is judged letter by letter. Due letters are
///    reviewed the same way, in the word that holds most of them.
/// 3. New items come in batches (adult 4, adapting 3–8; child 2–3) that
///    chain within the session up to 12 (child 4) new items; for an adult
///    each batch written clean and quick adds 4, up to 24. For an adult
///    the next letter comes as soon as one is acquired; for a child a batch
///    opens when the previous one is acquired and nothing begun earlier is
///    left. Also recent review/probe recall accuracy is at
///    least 85% (blocking only once 8 such recalls exist), no reviews are
///    due, and the stop-new rule has not hit. The slots are spread over
///    the active scripts one at a time, fewest items introduced first
///    (ties in target order). A new item the learner probably knows (Elo
///    chance ≥ 0.6, the first group after a placement, or an adult's next
///    group after two in a row were tested out or placed) is introduced
///    probe-first at recall. While an adult is cruising ([zpdZone]
///    accelerate), an excellent first trace leads straight to recall, 2
///    recalls (1 interleaved) acquire an item, and half the cards are words.
/// 4. Scripts rotate round-robin; no script gets a third consecutive card
///    while another script has a candidate. Without due reviews each
///    script in turn gives its best card. A learning item waits for other
///    cards in between (2 before a recall, so recalls interleave).
/// 5. Once ≥ 5 graded attempts are in and session accuracy is below 70%,
///    new items stop and the session switches to a closing run of the
///    easiest known items, ending after a legible one. Placement and
///    probe-first cards do not count toward session accuracy.
/// 6. [focus] (practice-modes) narrows which cards are admitted: letters,
///    words, or reviews only, in some of the languages. It changes at any
///    time and never opens a gate or raises a limit. Reviews of the kind left
///    out that wait for a day still come in, one card in five at most.
///    With a [director] the order inside a round follows waves of chance of
///    success instead of strict overdueness; look-alike pairs and speed
///    strips then come as hard cards only. What is admitted is the same.
///    A recall of an item that is not due yet leaves its schedule alone; the
///    first miss brings it back soon, and only a second one counts.
/// 7. The learner can answer a card that is not acquired yet with "I know
///    this" ([claimKnown]) or "not now" ([notNow]).
class SessionPlanner {
  SessionPlanner({
    required Map<String, List<LearningItem>> itemsByScript,
    required Map<String, ItemState> states,
    required List<String> targets,
    required Baseline baseline,
    this.reader,
    this.config = const PacingConfig(),
    this.profile = LearnerProfile.adult,
    DateTime Function()? now,
    String? sessionId,
    ReviewScheduler? scheduler,
    Map<String, List<LearningItem>> wordsByScript = const {},
    Map<String, ScriptProficiency> proficiency = const {},
    this.focus = PracticeFocus.everything,
    this.director,
    this.audioEnabled = true,
    this.silentScripts = const {},
    Map<String, List<String>> confusablesByItem = const {},
    Map<String, HandSpec> hands = const {},
    Map<String, Nearness> nearness = const {},
    this.squareScripts = const {},
    Heat? heat,
  })  : heat = heat ?? Heat(),
         _plain = baseline,
        _now = now ?? DateTime.now,
        _scheduler = scheduler ?? ReviewScheduler(config: config),
        _states = Map.of(states),
        _confusables = confusablesByItem,
        targets = List.unmodifiable(targets) {
    this.sessionId =
        sessionId ?? 'session-${_now().toUtc().microsecondsSinceEpoch}';
    _near = _NearPath(this, nearness);
    _batchSize = math.min(config.batchMax(profile),
        config.newItemsPerSession(profile) + [0, for (final s in targets) _near.of(s).sameScript ? 0 : _near.of(s).moreLetters].reduce(math.max));
    _hands = _Hands(this, hands);
    for (final entry in itemsByScript.entries) {
      final list = [...entry.value.where((i) => !i.isWord)]..sort((a, b) => a.order.compareTo(b.order));
      _byScript[entry.key] = list;
      for (final i in list) {
        _items[i.id] = i;
      }
      _groups[entry.key] = _teachingGroups(list);
      for (final (gi, g) in _groups[entry.key]!.indexed) {
        for (final i in g) {
          (_groupsHolding[i.stateKey] ??= {})[entry.key] = gi;
        }
      }
    }
    // Share progress for identical forms without giving the first selected
    // script every turn. Assign successive shared forms to alternating packs.
    final owners = <String, List<String>>{};
    for (final script in targets) {
      for (final item in _byScript[script] ?? const <LearningItem>[]) {
        if (item.sharedId != null) (owners[item.stateKey] ??= []).add(script);
      }
    }
    var turn = 0;
    for (final entry in owners.entries) {
      final scripts = entry.value;
      if (scripts.length > 1) _sharedOwner[entry.key] = scripts[turn++ % scripts.length];
    }
    for (final entry in wordsByScript.entries) {
      final list = [...entry.value.where((w) => w.isWord)]..sort((a, b) => a.order.compareTo(b.order));
      _words[entry.key] = list;
      for (final w in list) {
        _items[w.id] = w;
      }
    }
    for (final s in {..._byScript.keys, ..._words.keys}) {
      _difficulty.addAll(difficultyPriors(_byScript[s] ?? const [], _words[s] ?? const []));
    }
    _carriedLearning = {
      for (final i in _items.values)
        // Words never hold up letters.
        if (!i.isWord &&
            targets.contains(i.script) &&
            _state(i.stateKey)?.state == MasteryState.learning)
          i.stateKey
    };
    for (final s in targets.toSet()) {
      final given = proficiency[s];
      _prof[s] = given ?? _derivedProficiency(s);
      if (given == null) _profChanged.add(s);
    }
    _near.settle();
    for (final s in targets) {
      final p = _prof[s];
      if (p != null && p.needsProbe) {
        _startProbe(s, start: _probeStart(s, p.selfReport!));
      } else if (reader == null && config.asksNewScripts && config.accelerates(profile) && p != null && p.placedAt == null && p.attempts == 0 &&
          !(_byScript[s] ?? const <LearningItem>[]).any((i) => _has(i.stateKey))) {
        // A new script asks first: write this from memory, or say so.
        _startProbe(s, start: 0);
      }
    }
  }

  final List<String> targets;
  final Baseline _plain;

  /// The learner's own pace, as far as [reader] knows it.
  Baseline get baseline => reader?.paced(_plain) ?? _plain;

  /// Reads from speed and ease what the learner knows, so that nothing needs
  /// asking (null: the fixed rules alone, as for children).
  final HandReader? reader;
  final PacingConfig config;
  final LearnerProfile profile;
  late final String sessionId;

  /// What the learner wants to practise now; the next card honours a change.
  PracticeFocus focus;

  /// Orders the cards inside a round (null: as listed above).
  final Director? director;

  /// The part of the wave the open card was picked for.
  DirectorPhase? _phase;
  DirectorPhase? get openPhase => _phase;
  /// The open card is a hard one for this learner: a look-alike pair, or a
  /// card from memory with a real chance of a miss.
  bool get openIsHard => _phase == DirectorPhase.peak && (_asked <= 0.85 || _issued.last.purpose == CardPurpose.contrast);

  bool _hinted = false;
  int _retryMisses = 0;
  final Map<bool, List<int>> _latencies = {true: [], false: []};

  final DateTime Function() _now;
  final ReviewScheduler _scheduler;
  final Map<String, ItemState> _states;
  final bool audioEnabled;

  /// Scripts no voice can read: never asked by ear.
  final Set<String> silentScripts;

  /// Scripts written in square cells: their teaching order mixes hard and
  /// easy on purpose, so few strokes pull nothing forward.
  final Set<String> squareScripts;
  bool _heard(LearningItem i) => audioEnabled && !silentScripts.contains(i.script);

  /// How a word that asks for letters is given: dictated, or to copy in a
  /// language without a voice, where nobody could know a word never seen.
  Assistance _askedWord(LearningItem w) =>
      silentScripts.contains(w.script) && !_has(w.stateKey) ? Assistance.copy : Assistance.recall;
  final Map<String, List<String>> _confusables;
  final List<Card> _contrastQueue = [];
  final Set<String> _contrastedPairs = {};
  final List<({bool legible, double timeRatio})> _zpdWindow = [];
  final Map<String, List<({String key, bool strong})>> _groupRecentStrong = {};
  final Set<String> _testedOutGroups = {};
  final List<Card> _groupTestOutQueue = [];
  final Set<String> _burstScheduled = {};
  final Set<String> _closingSeen = {};

  /// Current operating zone of the rolling 10-card 85% ZPD controller.
  ZpdZone get zpdZone {
    if (_zpdWindow.length < 6) return ZpdZone.optimal;
    final acc = _zpdWindow.where((e) => e.legible).length / _zpdWindow.length;
    final medRatio = median(_zpdWindow.map((e) => e.timeRatio));
    if (acc > 0.92 && medRatio <= 1.0) return ZpdZone.accelerate;
    if (acc < 0.78) return ZpdZone.support;
    return ZpdZone.optimal;
  }

  /// Effective rung-skip count boosted by ZPD acceleration when the learner
  /// is cruising above 92% recall accuracy with quick pace.
  int get effectiveRungSkip =>
      config.rungSkip(profile) + (zpdZone == ZpdZone.accelerate ? 1 : 0);

  /// Quick, correct writing on a profile that accelerates: the shortcuts of
  /// the accelerated path are open.
  bool get isCruising => config.accelerates(profile) && zpdZone == ZpdZone.accelerate;
  late final _Hands _hands;
  late final _NearPath _near;
  late final _WordChoice _choice = _WordChoice(this);
  late final _WordPace _pace = _WordPace(this);

  /// More words of [script] to choose from (they arrived later).
  void addWords(String script, Iterable<LearningItem> words) => _choice.add(script, words);

  /// Whether the cards of [script] show its second hand now.
  bool inSecondHand(String script) => _hands.model[script] ?? false;

  /// Whether the letter or word of [card] can be written in either hand. A
  /// card made outside the planner (a line to write fast) has one hand.
  bool hasTwoHands(Card card) => switch (_items[card.itemId]) {
    final item? => _hands.writable(item),
    null => false,
  };

  /// The second hand of [script] can be written from now on (its font has
  /// arrived).
  void addHand(String script, HandSpec spec) => _hands.add(script, spec);
  bool hasSecondHand(String script) => _hands.hands.containsKey(script);

  /// The learner chose the hand to be shown.
  void chooseHand(String script, HandChoice choice) => _hands.choose(script, choice);

  /// The state that counts for the letter or word [key]: a letter with two
  /// hands counts by the better one.
  ItemState? stateOf(String key) => _state(key);
  ItemState? _state(String key) => _hands.state(key);
  bool _has(String key) => _state(key) != null;

  /// Whether the learner knows the letter well enough to go on: acquired, or
  /// for an adult met (written from memory some cards after its model).
  bool _knows(String key) {
    final st = _state(key);
    return st != null && (st.state.isAcquiredOrBetter || config.accelerates(profile) && st.met);
  }

  /// Whether the learner has met the letter [i], or brings it along.
  bool hasMet(LearningItem i) => _has(i.stateKey) || _presumes(i) || i.lookalike == Lookalike.trueFriend;

  /// Whether the learner can write [key] inside a word: it is known, or made
  /// of known letters.
  bool _spells(String key) {
    if (_knows(key) || _near.seen(key) || _near.takenForKnown(key)) return true;
    final of = _letterByKey[key]?.madeOf ?? const <String>[];
    return of.isNotEmpty && config.accelerates(profile) && of.every(_knows);
  }

  /// No word asks for letters that are not known, however it came to be one of
  /// the learner's own (a placement asked for it, say).
  bool _canAsk(LearningItem i) => !i.isWord || !_choice.turns || i.components.every(_spells);

  final Map<String, List<LearningItem>> _byScript = {};
  final Map<String, String> _sharedOwner = {};
  final Map<String, List<LearningItem>> _words = {};
  final Map<String, LearningItem> _items = {};
  final Map<String, List<List<LearningItem>>> _groups = {};
  final Map<String, double> _difficulty = {};
  final Map<String, ScriptProficiency> _prof = {};
  final Map<String, PlacementProbe> _probes = {};
  final Map<String, int> _silentStreak = {};
  final Set<String> _changed = {};
  final Set<String> _profChanged = {};
  late final Set<String> _carriedLearning;

  final List<Card> _issued = [];
  final List<String> _issuedKeys = [];
  bool _answered = false;
  final List<String> _outcomeKeys = [];
  final Set<String> _introduced = {};
  final Set<String> _batch = {};

  /// Time ratios of the batch's legible attempts.
  final List<double> _batchRatios = [];

  /// Batches of this session acquired clean and quick.
  int _quickBatches = 0;

  /// Items the learner put off with "not now".
  final Set<String> _putOff = {};
  final Map<String, bool> _firstTry = {};

  /// Failures and skips in a row this session, by item; from
  /// [PacingConfig.setAsideAfterFails] on the item is set aside.
  final Map<String, int> _failRun = {};

  /// Letters failed this session: a session is a struggling one when several
  /// are, not when one letter or a few words are stubborn.
  final Set<String> _failedLetters = {};
  bool _batchDropBack = false;
  late int _batchSize;
  int _reviewCards = 0;
  int _wordCards = 0;

  int _rr = 0;
  int _graded = 0;
  int _legible = 0;
  bool _stopNew = false;
  bool _closing = false;
  int _closingDone = 0;
  bool _ended = false;

  List<String> get _activeScripts => focus.among(targets);

  /// A form shared by several scripts is asked in one of them, unless that
  /// one is not practised now.
  bool _owns(String script, String key) {
    final owner = _sharedOwner[key];
    return owner == null || owner == script || !_activeScripts.contains(owner);
  }

  /// Cards of the other kind let in while [focus] asks for one kind.
  int _catchUps = 0;
  int _modeCards = 0;

  /// Known items missed before they were due.
  final Set<String> _slips = {};

  /// Known items to ask once more, from this number of cards issued on.
  final Map<String, int> _rechecks = {};

  /// Whether [focus] admits [card].
  bool admits(Card card) {
    if (card.isClosing) return true;
    if (!_activeScripts.contains(card.script)) return false;
    return switch (focus.mode) {
      PracticeMode.mix => true,
      PracticeMode.letters => !card.isWord,
      PracticeMode.words => card.isWord,
      PracticeMode.review => card.isReview || card.purpose == CardPurpose.consolidation,
    };
  }

  /// Whether [mode] has anything to give in the languages of [focus].
  bool offers(PracticeMode mode) => switch (mode) {
        PracticeMode.mix || PracticeMode.letters => true,
        PracticeMode.words => _activeScripts.any((s) => _wordCandidates(s, _now(), {}).isNotEmpty ||
            (_words[s] ?? const <LearningItem>[]).any((w) => _state(w.stateKey)?.state.isAcquiredOrBetter ?? false)),
        PracticeMode.review => _activeScripts.any((s) => [
              ..._byScript[s] ?? const <LearningItem>[],
              ..._words[s] ?? const <LearningItem>[],
            ].any((i) => _state(i.stateKey)?.state.isAcquiredOrBetter ?? false)),
      };

  /// Reviews due now in [script], as (letters, words).
  ({int letters, int words}) dueIn(String script) {
    final now = _now();
    int due(List<LearningItem>? l) =>
        {for (final i in l ?? const <LearningItem>[]) if (_state(i.stateKey)?.isDue(now) ?? false) i.stateKey}.length;
    return (letters: due(_byScript[script]), words: due(_words[script]));
  }

  /// Takes the open card back, unanswered: no grade, no failure, and a new
  /// item gives its place back.
  void release() {
    if (_answered || _issued.isEmpty) return;
    final card = _issued.removeLast();
    final key = _issuedKeys.removeLast();
    _batch.remove(key);
    if (_state(key) == null && !_issuedKeys.contains(key)) _introduced.remove(key);
    director?.released(directed: _phase != null);
    if (card.isReview) _reviewCards--;
    if (card.isWord) _wordCards--;
    _hands.released(card);
    if (card.purpose == CardPurpose.contrast) _contrastQueue.clear();
    if (card.purpose == CardPurpose.burst) _burstScheduled.remove(key);
    if (card.purpose == CardPurpose.probeFirst && _testedOutGroups.contains('${card.script}|${_groupOf(key, card.script)}')) {
      _groupTestOutQueue.insert(0, card);
    }
    _answered = true;
  }

  /// The new items being learned in the languages of [focus]: a language set
  /// aside does not hold up another one.
  Set<String> get _openBatch {
    if (focus.scripts.isEmpty) return _batch;
    final active = {for (final s in _activeScripts) for (final i in _byScript[s] ?? const <LearningItem>[]) i.stateKey};
    return _batch.where(active.contains).toSet();
  }

  int get _batchCap {
    final size = _batchSize;
    // Reserve one place per selected script on the opening circuit.
    // Subsequent batches use the learner's adaptive size as usual.
    if (config.opensEveryScript(profile) && _introduced.length == _batch.length) {
      return math.max(size, math.min(_activeScripts.length, sessionNewItems));
    }
    return size;
  }

  /// Current item states, keyed by `LearningItem.stateKey`.
  Map<String, ItemState> get states => Map.unmodifiable(_states);

  /// State keys changed since the last call (attempts and placement
  /// credit), for storage.
  Set<String> takeChanged() {
    final out = {..._changed};
    _changed.clear();
    return out;
  }

  /// Per-script proficiency estimates (Elo θ, word offset, placement).
  Map<String, ScriptProficiency> get proficiency => Map.unmodifiable(_prof);

  /// Scripts whose proficiency changed since the last call, for storage.
  Set<String> takeProficiencyChanged() {
    final out = {..._profChanged};
    _profChanged.clear();
    return out;
  }

  /// Whether a placement probe is running for [script].
  bool isPlacing(String script) => _probes.containsKey(script);

  /// Cards issued so far.
  List<Card> get issued => List.unmodifiable(_issued);

  /// Legible share of graded (non-demo, non-probe) attempts this session;
  /// 1.0 before any.
  double get sessionAccuracy => _graded == 0 ? 1.0 : _legible / _graded;

  /// Whether the stop-new rule has triggered.
  bool get newItemsStopped => _stopNew;

  /// Whether the session is in its closing (end-on-a-win) run.
  bool get isClosing => _closing;

  bool get isFinished => _ended;

  /// The session ended because it was long, not because it was hard or done:
  /// a new one may go on in the middle of a round.
  bool endedAtLimit = false;

  /// Number of new items introduced this session.
  int get introducedCount => _introduced.length;

  /// Size of the current new-item batch.
  int get batchSize => _batchSize;

  /// The learner's recent recalls of letters: null before there are enough.
  double? get _recentAccuracy => recentRecallAccuracy(
      [for (final e in _states.entries) if (!isSetAside(baseKeyOf(e.key)) && !(_items[e.key]?.isWord ?? false)) e.value],
      window: config.recentRecallWindow, minRecalls: config.minRecallsForGate);

  /// An adult who misses often takes every rung: asked from memory sooner,
  /// they only miss more and learn no faster.
  bool get _unsure => (_recentAccuracy ?? 1) < config.shortLadderAccuracy;

  /// New items this session may introduce, so far: each batch written clean
  /// and quick raises it.
  int get sessionNewItems => math.min(
      config.sessionNewItemsCeiling(profile),
      config.sessionNewItems(profile) + _quickBatches * config.sessionNewItemsStep(profile));

  /// Teaching groups of [script] in order (for placement and tests).
  List<List<LearningItem>> groupsOf(String script) => _groups[script] ?? const [];

  /// Difficulty prior of an item (Elo b).
  double difficultyOf(LearningItem item) => _difficulty[item.stateKey] ?? 0;

  /// Estimated chance that the learner writes [item] unaided (Elo).
  double chanceOf(LearningItem item) =>
      (_prof[item.script] ?? ScriptProficiency.fromReport(item.script, SelfReport.never))
          .chance(difficultyOf(item), word: item.isWord);

  /// Cards this session is expected to take: those issued so far plus an
  /// estimate of the ladder work left if every attempt from now on is
  /// legible (placement cards left; one card per due review; the remaining
  /// ladder rungs for each learning item and for the current batch's new
  /// items), capped at [PacingConfig.maxSessionCards]. The queue does not
  /// run dry when this work is done (words and early reviews follow), so
  /// the estimate can grow; it never falls below the cards issued.
  int get plannedCards {
    if (_ended) return _issued.length;
    var left = 0;
    if (_closing) {
      left = math.max(1, _closingTarget - _closingDone);
    } else {
      for (final p in _probes.values) {
        left += math.max(1, p.maxCards - p.cards) ~/ 2;
      }
      final cands = _candidates(forPlan: true);
      final room = _freshRoom();
      var fresh = 0;
      for (final c in cands) {
        switch (c.kind) {
          case _Kind.review:
            left += 1;
          case _Kind.learning:
            left += _rungsLeft(c);
          case _Kind.fresh:
            if (fresh++ < room) left += _rungsLeft(c);
          case _Kind.word:
          case _Kind.extra:
            break;
        }
      }
    }
    return math.min(config.maxSessionCards, _issued.length + left);
  }

  /// Legible cards an item still needs before it is acquired.
  int _rungsLeft(_Cand c) {
    final st = _state(c.item.stateKey);
    final p = st?.progress;
    if (c.purpose == CardPurpose.probeFirst || p?.fastTrack == true) {
      return math.max(1, config.fastTrackRecalls - (p?.recalls ?? 0));
    }
    final sameRun = p != null && p.ladderSession == sessionId;
    int left(int need, int have) => math.max(0, need - (sameRun ? have : 0));
    final quick = c.item.isQuick;
    final needed = isCruising
        ? config.cruisingRecallsToAcquire
        : quick
        ? config.quickRecallsToAcquire
        : config.recallsToAcquire;
    final traces = quick ? 1 : config.tracesToAdvance;
    final recalls = left(needed, p?.recalls ?? 0);
    final cover = quick ? 0 : config.coverWriteComparesToAdvance;
    final copies = quick ? 1 : config.copiesToAdvance;
    return switch (c.assistance) {
      Assistance.demo => 1 + traces + copies + cover + needed,
      Assistance.trace => left(traces, p?.traces ?? 0) + copies + cover + recalls,
      Assistance.copy => left(copies, p?.copies ?? 0) + cover + recalls,
      Assistance.coverWriteCompare => left(cover, p?.coverWriteCompares ?? 0) + recalls,
      Assistance.recall || Assistance.free => math.max(1, recalls),
    };
  }

  /// The session's cards, produced lazily: each element is computed when
  /// requested, so outcomes recorded between elements shape what follows.
  Iterable<Card> get cards sync* {
    while (true) {
      final c = next();
      if (c == null) return;
      yield c;
    }
  }

  /// The next card, or null when the session is over.
  /// Include the learner's one-off choice in spacing and outcome accounting.
  /// A requested word can contain unknown letters, so start it with a model.
  Card nextRequested(Card requested) {
    final item = _items[requested.itemId];
    if (item == null || !_activeScripts.contains(item.script)) {
      throw ArgumentError('Inactive item ${requested.itemId}');
    }
    _phase = null;
    return _issue(_hands.shown(requested));
  }

  Card? next() {
    if (_ended) return null;
    // Skipping an introduction keeps it in the rotation, but frees its
    // batch slot for another script. No grade or acquisition is inferred.
    if (!_answered && _issued.isNotEmpty && _issued.last.isNew) {
      _batch.remove(_issuedKeys.last);
    }
    if (!_answered && _issued.isNotEmpty) _failed(_issuedKeys.last);
    if (_issued.length >= config.maxSessionCards) {
      _ended = endedAtLimit = true;
      return null;
    }
    _phase = null;
    final card = _closing
        ? _nextClosing()
        : (_nextAnswer() ??
            _nextPlacement() ??
            _nextSweep() ??
            _nextRecheck() ??
            (director == null ? _nextInOrder() : _nextDirected(director!)));
    if (card == null) {
      // Out of what this focus admits: the session itself goes on.
      if (!_closing && focus.mode != PracticeMode.mix) return null;
      _ended = true;
      return null;
    }
    return _issue(_hands.shown(card));
  }

  /// The letter behind the last "I don't know": shown at once, since a
  /// question helps most when its answer follows.
  String? _answerNext;

  Card? _nextAnswer() {
    final item = _items[_answerNext];
    _answerNext = null;
    if (item == null || isSetAside(item.stateKey) || !_activeScripts.contains(item.script) || !focus.mode.admitsLetters) return null;
    return Card(
      itemId: item.id,
      script: item.script,
      assistance: Assistance.trace,
      isNew: !_introduced.contains(item.stateKey),
      isReview: false,
    );
  }

  Card? _nextInOrder() =>
      (_contrastQueue.isEmpty ? _hands.next() : null) ??
      (_letterExtras ? _nextGroupTestOut() ?? _nextContrast() ?? _nextBurst() : null) ??
      _nextRegular();

  bool get _letterExtras => focus.mode.admitsLetters && focus.mode != PracticeMode.review;

  /// Whether the item was failed or skipped too often to come back today,
  /// or put off by the learner.
  bool isSetAside(String key) =>
      _putOff.contains(key) || (_failRun[key] ?? 0) >= config.setAsideAfterFails;

  /// Whether the learner can answer [card] with [claimKnown] or [notNow]:
  /// it is the open card, its item is not acquired, and it is not a
  /// placement probe (which already asks what the learner knows).
  bool canSkip(Card card) =>
      !_answered &&
      _issued.isNotEmpty &&
      identical(_issued.last, card) &&
      card.purpose != CardPurpose.placement &&
      !(_state(_issuedKeys.last)?.state.isAcquiredOrBetter ?? false);

  /// "I know this": the open card becomes one recall of its item.
  Card claimKnown() {
    assert(canSkip(_issued.last));
    return _issued.last = _issued.last.asClaim();
  }

  /// The number of cards issued before an item may come back.
  final Map<String, int> _heldUntil = {};

  /// Whether the model of [card], the open one, can be shown in the other hand.
  bool canSwitchHand(Card card) =>
      _issued.isNotEmpty &&
      identical(_issued.last, card) &&
      !_answered &&
      card.reads == null &&
      _hands.writable(_items[card.itemId]!);

  /// The model of the open card in the other hand ([hand] null: the first).
  /// What is asked, and how much help it gives, stays the same.
  Card switchHand(String? hand) => _issued.last = _issued.last.inHand(hand);

  /// The open card was answered "known, untidy": neither a pass nor a
  /// failure. It comes back after a few cards, and nothing else changes.
  void answeredUntidy() {
    _answered = true;
    _comeBack(_issuedKeys.last);
  }

  /// The open card was refused so often that it is let go for now: its item
  /// waits longer than after any other answer. What was recorded stays.
  void letGo() => _heldUntil[_issuedKeys.last] = _issued.length + 3 * config.helpedGap;

  /// Asks for [key] again after some cards on other items.
  void _comeBack(String key) {
    _heldUntil[key] = _issued.length + config.helpedGap;
    if (_state(key)?.state.isAcquiredOrBetter ?? false) _rechecks[key] = _heldUntil[key]!;
  }

  bool _held(String key) => (_heldUntil[key] ?? 0) > _issued.length;

  /// "I can't read it", on a card that asks to read another hand.
  void couldNotRead(AttemptOutcome o) {
    final card = _issued.last;
    final item = _items[card.itemId]!;
    _answered = true;
    director?.observe(DirectorSignal.miss);
    _hands.unread(card, item, AttemptRecord.fromOutcome(o, sessionId: sessionId, expected: o.duration));
  }

  /// "Not now": the open card's item is set aside for the session. Its state
  /// and schedule stay as they are, nothing counts as a failure, and a new
  /// item gives its place back.
  void notNow() {
    assert(canSkip(_issued.last));
    final key = _issuedKeys.last;
    _putOff.add(key);
    _batch.remove(key);
    if (_state(key) == null) _introduced.remove(key);
    _answered = true;
  }

  /// The open card's word was written in a way nothing can check yet: no pass
  /// and no failure. It is not asked again in this session, and its state and
  /// schedule stay as they are.
  void comparedByEye() {
    final key = _issuedKeys.last;
    _putOff.add(key);
    _batch.remove(key);
    if (_state(key) == null) _introduced.remove(key);
    _answered = true;
  }

  /// The recall of a claimed item.
  ItemState _recordClaim(LearningItem item, String key, AttemptOutcome o, AttemptRecord record) {
    final prior = _state(key);
    final knows = o.legible && o.level == Assistance.recall;
    final recent = [...?prior?.recent, record];
    final keep = recent.length <= ItemState.recentLimit ? recent : recent.sublist(recent.length - ItemState.recentLimit);
    final base = knows
        ? ItemState.placed(key, o.at,
            score: attemptScore(legible: true, timeRatio: record.timeRatio), scheduler: _scheduler, config: config)
        : prior ?? _initialState(item, CardPurpose.ladder);
    final updated = ItemState(
        key: key, progress: base.progress, card: base.card, facets: base.facets, recent: knows ? keep : base.recent).following(prior);
    _states[key] = updated;
    _changed.add(key);
    _outcomeKeys.add(item.stateKey);
    _knewUntaught(item, knows);
    return updated;
  }

  void _failed(String key) {
    _failRun[key] = (_failRun[key] ?? 0) + 1;
    // Its place in the batch goes to another item.
    if (isSetAside(key)) _batch.remove(key);
  }

  /// Records an attempt's outcome and returns the item's updated state
  /// (for storage under `item.stateKey`; [takeChanged] lists every state
  /// that changed, placement credit included).
  ItemState recordOutcome(AttemptOutcome o) {
    final item = _items[o.itemId] ??
        (throw ArgumentError('Unknown item ${o.itemId}'));
    final key = item.stateKey;
    final open = _issued.isNotEmpty && _items[_issued.last.itemId]?.stateKey == key ? _issued.last : null;
    // Spaced as one letter, stored for the hand it was written in.
    final written = _hands.written(open, o);
    final own = _hands.keyIn(item, written);
    final last = _outcomeKeys.lastIndexOf(key);
    final gap = last >= 0
        ? _outcomeKeys.length - 1 - last
        // A word written on another day comes after plenty of others.
        : item.isWord && _choice.turns && (_state(key)?.recent.isNotEmpty ?? false)
        ? _sinceBefore
        : null;
    final expected = expectedTime(
        item, baseline, config.noveltyFactor(masteredCount(item.script)));
    final card = open;
    if (card != null) _answered = true;
    final purpose = card?.purpose ?? CardPurpose.ladder;
    _tellDirector(o, o.duration.inMicroseconds / math.max(1, expected.inMicroseconds), purpose);
    final probe = purpose == CardPurpose.placement || purpose == CardPurpose.probeFirst;
    final record = AttemptRecord.fromOutcome(o,
        sessionId: sessionId, expected: expected, gap: gap);
    if (card?.reads != null) {
      _outcomeKeys.add(key);
      return _hands.read(card!, item, o, record);
    }
    if (card != null) _hands.answered(card, item, o);
    final assisted = card?.assistance == Assistance.recall && o.level.index < Assistance.recall.index;
    final helped = !o.scheduled || assisted;
    if (config.accelerates(profile)) {
      heat.observe(
        legible: o.legible,
        unaided: o.level == Assistance.recall && !o.hinted && !helped,
        helped: helped,
        match: o.shapeScore,
        ratio: record.timeRatio,
        startMs: o.initiationLatencyMs,
      );
    }
    if (reader != null && card != null && !item.isWord) _read(item, card, o, record);
    if (purpose == CardPurpose.claim) return _recordClaim(item, own, o, record);
    if (_hands.places(item, own, o)) return _recordClaim(item, own, o, record);
    if (card != null && purpose == CardPurpose.probeFirst && !item.isWord && !card.isNew && !_has(key) && _presumes(item)) {
      // A presumed letter asked alone: written, it is known.
      if (o.legible && o.level == Assistance.recall) return _recordClaim(item, own, o, record);
      _presumedMissed(key);
    }
    if (card != null && item.isWord && (purpose == CardPurpose.placement || _near.writes(item.script))) _confirmLetters(item, o, record, written);
    final prior = _states[own] ?? _hands.begun(item, own, card?.assistance ?? o.level) ?? (assisted || (item.isWord && card?.assistance == Assistance.trace)
        ? ItemState(key: own, progress: const MasteryProgress(level: Assistance.trace))
        : _initialState(item, purpose, own));
    ItemState apply(bool schedule) => prior.record(
      record,
      scheduler: _scheduler,
      config: config,
      rungSkip: effectiveRungSkip,
      quick: item.isQuick,
      cruising: isCruising,
      adult: config.accelerates(profile) && (item.isWord && _choice.turns || !_unsure),
      schedule: schedule,
      facet: card?.facet.name ?? 'form',
    );
    // Practice ahead of the due date leaves the schedule alone. One slip
    // there is forgiven too, unless it already moves the ladder back or the
    // item was only credited, never shown to be known.
    var schedule = card == null || !_isEarly(prior, o) && !helped;
    if (!schedule && !o.legible && (_slips.contains(key) || prior.progress.placed)) schedule = true;
    final unaided = !helped && _retryMisses == 0;
    if (item.isWord && card?.assistance == Assistance.recall) _pace.wordAnswered(item, isNew: prior.recent.isEmpty, right: o.legible && unaided);
    final atSight = _pace.atSight(item, prior, card, record, unaided: unaided);
    var updated = atSight ?? apply(schedule);
    if (!schedule && !o.legible && updated.level.index < prior.level.index) updated = apply(schedule = true);
    if (atSight == null) updated = _pace.finished(item, prior, updated, record, unaided: unaided);
    if (reader != null && !assisted && !item.isWord) updated = _readAhead(item, o, updated);
    if (written != null && item.isWord && o.legible && o.level == Assistance.recall) {
      updated = updated.withFacetReview('form@$written', record, _scheduler);
    }
    if (_choice.skipsRungs(item, o, updated)) updated = updated.withProgress(updated.progress.straightToRecall());
    if (helped && prior.isDue(o.at)) updated = _forgottenByNow(updated, o, record);
    updated = _meet(key, updated, o);
    _states[own] = updated;
    // Widen the rotation as soon as the learner confidently writes a
    // new form. Keep the existing profile ceiling and spaced recall gates;
    // the largest batches are for whole batches written quickly.
    if (card?.isNew == true && !item.isWord && !probe &&
        updated.progress.fastTrack && !_batchDropBack) {
      _batchSize = math.max(_batchSize,
          math.min(math.min(config.batchMax(profile), config.batchQuickAbove), _batchSize + 1));
    }
    _changed.add(own);
    _outcomeKeys.add(key);
    _rechecks.remove(key);
    if (helped) {
      _comeBack(key);
      if (config.accelerates(profile) && item.isWord) _wordHelped(item);
    }
    // A missed word comes back after a few others, not at once.
    if (!o.legible && item.isWord && _choice.turns) _heldUntil[key] = _issued.length + config.helpedGap;
    if (!schedule && !o.legible) {
      _slips.add(key);
      _rechecks[key] = _issued.length + config.recheckGap;
    }

    // Update rolling 10-card ZPD window on recall/probe attempts.
    if ((o.level == Assistance.recall || o.level == Assistance.free) && !(probe && !o.legible)) {
      _zpdWindow.add((legible: o.legible, timeRatio: record.timeRatio));
      if (_zpdWindow.length > 10) _zpdWindow.removeAt(0);
      // Group test-out: 4 of 5 consecutive distinct-item probe/recall cards in
      // a teaching group, legible and at a quick pace, probes the
      // remaining items of that group directly (respecting session caps & interleaving).
      final gi = _groupOf(key, item.script);
      if (!item.isWord && gi != null) {
        final gKey = '${item.script}|$gi';
        if (!_testedOutGroups.contains(gKey)) {
          final strong = o.legible && record.timeRatio <= 1.25;
          final hist = _groupRecentStrong.putIfAbsent(gKey, () => []);
          // Only record distinct-item transitions so repeating 1 item on its
          // acquisition ladder never triggers a group test-out.
          if (hist.isEmpty || hist.last.key != key) {
            hist.add((key: key, strong: strong));
            if (hist.length > 5) hist.removeAt(0);
          }
          final distinctStrong = {for (final h in hist) if (h.strong) h.key}.length;
          if (hist.length == 5 && distinctStrong >= 4) {
            _testedOutGroups.add(gKey);
            final grp = (_groups[item.script] ?? const <List<LearningItem>>[])[gi];
            for (final rem in grp) {
              if (!(_state(rem.stateKey)?.state.isAcquiredOrBetter ?? false)) {
                _groupTestOutQueue.add(Card(
                  itemId: rem.id,
                  script: rem.script,
                  assistance: Assistance.recall,
                  isNew: !_introduced.contains(rem.stateKey),
                  isReview: false,
                  purpose: CardPurpose.probeFirst,
                ));
              }
            }
          }
        }
      }
    }

    if (!item.isWord && o.legible && o.level == Assistance.recall) _hands.refreshOther(item, own, o.at);

    if (o.skipped && !item.isWord) _answerNext = item.id;
    if (!item.isWord && o.level == Assistance.recall) _askAlone.remove(key);
    if (item.isWord && o.level == Assistance.recall) _reviewLetters(item, o, record, written);

    if (o.legible) {
      _failRun.remove(key);
    } else if (o.level != Assistance.demo) {
      _failed(key);
    }
    if (o.level != Assistance.demo && !probe) {
      if (!o.legible && !item.isWord) _failedLetters.add(key);
      _graded++;
      if (o.legible) _legible++;
    }
    if (_batch.contains(key) && o.level != Assistance.demo) {
      _firstTry.putIfAbsent(key, () => o.legible);
      if (o.legible) _batchRatios.add(record.timeRatio);
      if (updated.level.index < prior.level.index && prior.level != Assistance.demo && !prior.progress.fastTrack) {
        _batchDropBack = true;
      }
    }

    // Proficiency (Elo): every graded attempt, weighted by its assistance.
    final score = attemptScore(legible: o.legible && !(probe && assisted), timeRatio: record.timeRatio);
    final weight = (probe ? 1.0 : evidenceWeight(o.level)) * (o.hinted ? 0.8 : 1);
    final script = item.script;
    final before = _prof[script] ?? ScriptProficiency.fromReport(script, SelfReport.never);
    var prof = before.update(
        b: difficultyOf(item), score: score, weight: weight, word: item.isWord,
        probe: purpose == CardPurpose.placement);
    if (prior.progress.placed && o.level == Assistance.recall && !o.legible) {
      final g = '${_groupOf(key, script) ?? -1}';
      final n = (prof.lapses[g] ?? 0) + 1;
      prof = prof.copyWith(lapses: {...prof.lapses, g: n});
      if (n == 2) prof = prof.copyWith(theta: prof.theta - Elo.lapsePenalty);
    }
    _prof[script] = prof;
    _profChanged.add(script);

    if (purpose == CardPurpose.placement) {
      final p = _probes[script];
      if (p != null) {
        p.record(score, skipped: o.skipped || assisted);
        if (p.isDone) _credit(script, p);
      }
    } else if (purpose == CardPurpose.probeFirst && !item.isWord) {
      _knewUntaught(item, score >= config.probePassScore);
      // One "don't know": this learner starts on the ordinary ladder.
      if (prof.silent && score < config.probePassScore) _prof[script] = prof.copyWith(silent: false);
    }

    final wasClosingCard = card != null && card.isClosing;
    if (wasClosingCard) _closingSeen.add(key);
    if (wasClosingCard) {
      _closingDone++;
      if (o.legible && _closingDone >= _closingTarget) _ended = true;
      if (_closingDone >= _closingTarget * 2) _ended = true;
    }
    if (!_stopNew &&
        _failedLetters.length > 1 &&
        _graded >= config.minAttemptsForStopNew &&
        sessionAccuracy < config.stopNewBelowAccuracy) {
      _stopNew = true;
      _closing = true;
    }
    return _states[own]!;
  }

  static const _sinceBefore = 30;

  /// Words that needed their model, and how often this session.
  final Map<String, int> _helpedWords = {};

  bool _wordRests(String key) => (_helpedWords[key] ?? 0) >= config.wordHelpsBeforeRest;

  /// A word that needed its model twice rests until the next session: asking
  /// again and again teaches nothing when one of its letters is gone. The
  /// letter known least is asked alone instead.
  void _wordHelped(LearningItem w) {
    final now = _now();
    // One of its letters may be gone: those due are asked alone, or the same
    // words would be chosen for them again and again; so are those on their way.
    _askAlone.addAll(w.components.where((k) {
      final st = _state(k);
      return st != null && (st.isDue(now) || _choice.turns && !st.state.isAcquiredOrBetter);
    }));
    final n = _helpedWords[w.stateKey] = (_helpedWords[w.stateKey] ?? 0) + 1;
    if (n < config.wordHelpsBeforeRest) return;
    double known(String k) {
      final st = _state(k);
      final card = st?.card;
      if (st == null || !st.state.isAcquiredOrBetter || card == null) return 0;
      return _scheduler.retrievability(card, now);
    }

    final letters = w.components.where((k) => _letterByKey.containsKey(k) && !isSetAside(k)).toList();
    if (letters.isEmpty) return;
    letters.sort((a, b) => known(a).compareTo(known(b)));
    final key = letters.first;
    if (!isStubborn(key) && !_rechecks.containsKey(key)) _rechecks[key] = _issued.length + 1;
  }

  /// When the model of an item was last in sight (cards issued).
  final Map<String, int> _modelSeen = {};

  /// Met: written from memory some cards after its model was last seen.
  ItemState _meet(String key, ItemState st, AttemptOutcome o) {
    final n = _issued.length;
    if (o.level.index < Assistance.recall.index || !o.legible) {
      _modelSeen[key] = n;
      return st;
    }
    final seen = _modelSeen[key];
    return st.met || seen != null && n - seen < config.metAfterCards ? st : st.copyWith(met: true);
  }

  /// A due item that needed its model twice in one day is forgotten, once.
  ItemState _forgottenByNow(ItemState st, AttemptOutcome o, AttemptRecord record) {
    final today = calendarDay(o.at);
    final tries = st.recent.where((r) => calendarDay(r.at) == today).toList();
    if (tries.any((r) => r.level == Assistance.recall) || tries.length != 2) return st;
    return st.record(
      AttemptRecord(
        level: Assistance.recall,
        legible: false,
        shapeScore: 0,
        duration: record.duration,
        at: o.at,
        sessionId: sessionId,
        gap: record.gap,
        expected: record.expected,
      ),
      scheduler: _scheduler,
      config: config,
    );
  }

  /// A recall of a known item before its review is due.
  bool _isEarly(ItemState st, AttemptOutcome o) =>
      o.level == Assistance.recall && st.state.isAcquiredOrBetter && st.card != null && !st.isDue(o.at);

  /// Whether answering the open card is practice ahead of its due date.
  bool get isEarly {
    if (_issued.isEmpty || _issued.last.assistance != Assistance.recall) return false;
    final st = _state(_issuedKeys.last);
    return st != null && st.state.isAcquiredOrBetter && st.card != null && !st.isDue(_now());
  }

  /// A known item missed ahead of its due date, asked once more.
  Card? _nextRecheck() {
    for (final e in _rechecks.entries) {
      if (_issued.length < e.value || isSetAside(e.key)) continue;
      final st = _state(e.key);
      if (st == null) continue;
      final item = _items.values.where((i) => i.stateKey == e.key && _activeScripts.contains(i.script)).firstOrNull;
      if (item == null || !_canAsk(item) || st.isDue(_now()) || !_scriptAllowed(item.script) || _cardsSince(e.key) == 0) continue;
      final card = _toCard(_Cand(item, _Kind.extra, st.level, CardPurpose.consolidation));
      if (admits(card)) return card;
    }
    return null;
  }

  /// Mastered-or-fluent items in [script] (drives the novelty factor).
  int masteredCount(String script) {
    final keys = {for (final i in _byScript[script] ?? const []) i.stateKey};
    return keys
        .where((k) =>
            (_state(k)?.state.index ?? 0) >= MasteryState.mastered.index)
        .length;
  }

  /// Acquired-or-better letters (glyph items) of [script].
  int acquiredCount(String script) => {
        for (final i in _byScript[script] ?? const <LearningItem>[])
          if (_state(i.stateKey)?.state.isAcquiredOrBetter ?? false) i.stateKey
      }.length;

  // ------------------------------------------------------------ placement

  /// Teaching groups in order; items without a group form chunks of
  /// [PacingConfig.defaultFirstGroupSize].
  List<List<LearningItem>> _teachingGroups(List<LearningItem> sorted) {
    final out = <List<LearningItem>>[];
    final byName = <String, List<LearningItem>>{};
    List<LearningItem>? chunk;
    for (final i in sorted) {
      final g = i.teachingGroup;
      if (g != null) {
        final l = byName[g];
        if (l != null) {
          l.add(i);
        } else {
          out.add(byName[g] = [i]);
        }
        chunk = null;
      } else {
        if (chunk == null || chunk.length >= config.defaultFirstGroupSize) {
          out.add(chunk = []);
        }
        chunk.add(i);
      }
    }
    return out;
  }

  /// A record for a script the caller has none for: from the learner's
  /// item states when there are some (θ at the first unacquired letter, so
  /// the learner carries on where they are), else "never written it".
  ScriptProficiency _derivedProficiency(String script) {
    final letters = _byScript[script] ?? const <LearningItem>[];
    final anyState = letters.any((i) => _has(i.stateKey));
    if (!anyState) return ScriptProficiency.fromReport(script, SelfReport.never);
    final frontier = letters.firstWhere((i) => !(_state(i.stateKey)?.state.isAcquiredOrBetter ?? false),
        orElse: () => letters.last);
    return ScriptProficiency(script: script, theta: difficultyOf(frontier), placedAt: _now(), placedLevel: -1);
  }

  /// Probe positions: teaching groups in order (most typical item first:
  /// not a Latin look-alike), then word bands (2–3 and 4–7 letters).
  List<ProbePosition> _positions(String script) {
    final out = <ProbePosition>[];
    for (final g in _familiarGroups(script)) {
      final pick = [
        ...g.where((i) => i.lookalike != Lookalike.trueFriend && !isSetAside(i.stateKey)),
        ...g.where((i) => i.lookalike == Lookalike.trueFriend && !isSetAside(i.stateKey)),
        ...g.where((i) => isSetAside(i.stateKey)),
      ];
      out.add(ProbePosition(pick.take(2).toList()));
    }
    final unfamiliar = {for (final i in _byScript[script] ?? const <LearningItem>[]) if (i.unfamiliar) i.stateKey};
    final words = (_words[script] ?? const <LearningItem>[]).where((w) => !w.components.any((k) => unfamiliar.contains(k) || isSetAside(k)));
    final short = words.where((w) => w.components.length >= 2 && w.components.length <= 3).take(2).toList();
    final long = words.where((w) => w.components.length >= 4 && w.components.length <= 7).take(2).toList();
    if (short.isNotEmpty) out.add(ProbePosition(short, word: true));
    if (long.isNotEmpty) out.add(ProbePosition(long, word: true));
    return out;
  }

  /// The groups a placement decides on. Unfamiliar letters come after them,
  /// so a probe position is a group's index.
  List<List<LearningItem>> _familiarGroups(String script) =>
      [for (final g in _groups[script] ?? const <List<LearningItem>>[]) if (!g.first.unfamiliar) g];

  /// Where the gallop starts: "a little" at the second teaching group, "I
  /// can write it" at the first word band.
  int _probeStart(String script, SelfReport r) {
    final groups = _familiarGroups(script).length;
    return switch (r) {
      SelfReport.never => 0,
      SelfReport.little => math.min(1, math.max(0, groups - 1)),
      SelfReport.fluent => groups,
    };
  }

  void _startProbe(String script, {required int start, int lo = -1}) {
    final positions = _positions(script);
    if (positions.isEmpty) return;
    final p = PlacementProbe(
      script: script,
      positions: positions,
      start: start,
      lo: lo,
      maxCards: config.probeMaxCards(profile),
      passScore: config.probePassScore,
      borderlineScore: config.probeBorderlineScore,
    );
    _probes[script] = p;
    if (p.isDone) _credit(script, p);
  }

  /// Ends [probe]: the letters written in it become acquired (placed), with
  /// a first review due within 2 days. The others up to its level are only
  /// presumed known ([_presumed]) until they are written too.
  void _credit(String script, PlacementProbe probe) {
    _probes.remove(script);
    final now = _now();
    final groups = _familiarGroups(script);
    final top = math.min(probe.level, groups.length - 1);
    for (var gi = 0; gi <= top; gi++) {
      final score = probe.scoreAt(gi) ?? probe.levelScore;
      for (final i in groups[gi]) {
        final st = _state(i.stateKey);
        if (st == null || st.state.isAcquiredOrBetter) continue;
        final last = st.recent.lastOrNull;
        if (last == null || !last.legible || last.level != Assistance.recall) continue;
        final placed = ItemState.placed(st.key, now, score: score, scheduler: _scheduler, config: config);
        _states[st.key] = ItemState(
            key: placed.key, progress: placed.progress, card: placed.card, recent: st.recent).following(st);
        _changed.add(st.key);
      }
    }
    final p = _prof[script] ?? ScriptProficiency.fromReport(script, null);
    _prof[script] = p.copyWith(placedAt: now, placedLevel: probe.level, silent: false);
    _profChanged.add(script);
  }

  // ---- presumed letters

  final Map<String, int> _presumedMisses = {};
  final Set<String> _sweepAsked = {};

  /// Letters missed in a word: asked alone, as what they are, before a word
  /// counts for them again.
  final Set<String> _askAlone = {};

  /// The teaching group of a form in each script that has it.
  final Map<String, Map<String, int>> _groupsHolding = {};

  /// The teaching group of [key] in [script]. Languages that share a letter
  /// (é in French and Italian) teach it in different groups.
  int? _groupOf(String key, String script) => _groupsHolding[key]?[script];

  /// Presumed known, in [i]'s script or in another one with the same form
  /// (English and French share their base letters).
  bool _presumes(LearningItem i) {
    if (i.unfamiliar || _has(i.stateKey)) return false;
    return (_groupsHolding[i.stateKey] ?? const <String, int>{}).entries.any((e) {
      final p = _prof[e.key];
      return p != null && (e.value <= (p.placedLevel ?? -1) || _near.writes(e.key)) && !p.dropped.contains(e.value);
    });
  }

  /// Letters a placement says the learner knows, not written here yet.
  List<LearningItem> _presumed(String script) => [
    for (final i in _byScript[script] ?? const <LearningItem>[])
      if (_presumes(i) && !isSetAside(i.stateKey)) i,
  ];

  /// After two misses in one teaching group its other letters are presumed
  /// no longer.
  void _presumedMissed(String key) {
    for (final MapEntry(key: script, value: g) in (_groupsHolding[key] ?? const <String, int>{}).entries) {
      _missedIn(script, g);
    }
  }

  void _missedIn(String script, int g) {
    final p = _prof[script];
    if (p == null || g > (p.placedLevel ?? -1)) return;
    final n = _presumedMisses['$script|$g'] = (_presumedMisses['$script|$g'] ?? 0) + 1;
    if (n >= config.presumedMissesToDrop && !p.dropped.contains(g)) {
      _prof[script] = p.copyWith(dropped: {...p.dropped, g});
      _profChanged.add(script);
    }
  }

  /// Presumed letters are confirmed in words, as many at a time as fit;
  /// those no word holds, or missed in one, alone.
  Card? _nextSweep() {
    if (focus.mode == PracticeMode.review) return null;
    for (final script in _activeScripts) {
      if (!_scriptAllowed(script) || _probes.containsKey(script)) continue;
      final presumed = _presumed(script);
      if (presumed.isEmpty) continue;
      final writes = _near.writes(script);
      if (focus.mode.admitsWords && !writes) {
        final open = {for (final i in presumed) if (!_askAlone.contains(i.stateKey)) i.stateKey};
        LearningItem? best;
        var top = 0;
        for (final w in _words[script] ?? const <LearningItem>[]) {
          if (_sweepAsked.contains(w.stateKey) || w.components.length > config.sweepWordMaxLetters) continue;
          final letters = w.components.toSet();
          if (!letters.every((k) => open.contains(k) || (_state(k)?.state.isAcquiredOrBetter ?? false))) continue;
          final n = letters.where(open.contains).length;
          final score = 10 * n - w.components.length;
          if (n >= config.sweepMinLetters && score > top) {
            best = w;
            top = score;
          }
        }
        if (best != null) {
          _sweepAsked.add(best.stateKey);
          return Card(
            itemId: best.id,
            script: script,
            assistance: _askedWord(best),
            isNew: false,
            isReview: false,
            purpose: CardPurpose.placement,
            isWord: true,
          );
        }
      }
      if (!focus.mode.admitsLetters || _learningNow >= _batchCap) continue;
      for (final i in presumed) {
        if (_cardsSince(i.stateKey) < config.sweepAloneGap) continue;
        // What one writes anyway shows in the words.
        if (_near.inWords(i)) continue;
        if (writes && focus.mode.admitsWords && !_askAlone.contains(i.stateKey) && !_near.mayAskAlone) continue;
        return Card(
          itemId: i.id,
          script: script,
          assistance: Assistance.recall,
          isNew: false,
          isReview: false,
          purpose: CardPurpose.probeFirst,
        );
      }
    }
    return null;
  }

  /// The grader's verdict on each letter of [w]: every place it stands in is
  /// legible (null: the word was not legible, and not judged by letters).
  Map<String, bool>? _letterVerdicts(LearningItem w, AttemptOutcome o) {
    final each = o.letters?.length == w.components.length ? o.letters : null;
    final copied = o.level == Assistance.copy && silentScripts.contains(w.script);
    if (each == null && !o.legible || o.level != Assistance.recall && !copied) return null;
    final out = <String, bool>{};
    for (final (n, k) in w.components.indexed) {
      out[k] = (out[k] ?? true) && (each?[n] ?? true);
    }
    return out;
  }

  late final Map<String, LearningItem> _letterByKey = {
    for (final i in _items.values)
      if (!i.isWord) i.stateKey: i,
  };

  /// The answer to a word that asks for presumed letters: the ones written
  /// are placed, the others asked alone.
  void _confirmLetters(LearningItem w, AttemptOutcome o, AttemptRecord record, String? written) {
    final verdicts = _letterVerdicts(w, o);
    final probing = _probes.containsKey(w.script);
    if (verdicts == null) {
      // Nothing to tell from it: its letters are asked one by one.
      // Who writes the alphabet was stopped by the word or by a letter new to
      // them; three such words, and the letters are asked after all.
      if (_near.writes(w.script) && !_near.blank()) return;
      if (!probing) _askAlone.addAll(w.components.where((k) => !_has(k)));
      return;
    }
    for (final e in verdicts.entries) {
      final letter = _letterByKey[e.key];
      if (letter == null || _has(e.key) || probing && !e.value) continue;
      final p = _prof[w.script];
      if (p != null) {
        _prof[w.script] = p.update(b: difficultyOf(letter), score: e.value ? 1 : 0, weight: 1);
        _profChanged.add(w.script);
      }
      if (e.value) {
        final own = _hands.keyIn(letter, written);
        _states[own] = ItemState.placed(own, o.at,
            score: attemptScore(legible: true, timeRatio: record.timeRatio), scheduler: _scheduler, config: config);
        _changed.add(own);
      } else {
        _askAlone.add(e.key);
        // One slip in a word is no proof against years of writing.
        if (!_near.writes(w.script)) _presumedMissed(e.key);
      }
    }
  }

  // ---- letters reviewed in words

  /// A word that reviews letters due now: the one with the most of them, and
  /// not the same one every time. (In the first hand, whose letters are due.)
  Card? _reviewWord(Band? band) {
    if (!focus.mode.admitsWords || focus.mode == PracticeMode.review || !config.accelerates(profile)) return null;
    final now = _now();
    final scripts = _activeScripts;
    for (var k = 0; k < scripts.length; k++) {
      final idx = (_rr + k) % scripts.length;
      final script = scripts[idx];
      if (!_scriptAllowed(script)) continue;
      bool acquired(String key) => _state(key)?.state.isAcquiredOrBetter ?? false;
      final due = {
        for (final i in _byScript[script] ?? const <LearningItem>[])
          if (acquired(i.stateKey) && _state(i.stateKey)!.isDue(now) && !_askAlone.contains(i.stateKey) && !isSetAside(i.stateKey))
            i.stateKey,
      };
      if (due.isEmpty) continue;
      _Cand? best;
      var top = double.negativeInfinity;
      for (final w in _words[script] ?? const <LearningItem>[]) {
        if (isSetAside(w.stateKey) || _rechecks.containsKey(w.stateKey) || _cardsSince(w.stateKey) < config.reviewWordGap) continue;
        if (_wordRests(w.stateKey)) continue;
        final letters = w.components.toSet();
        final n = letters.where(due.contains).length;
        if (n == 0 || !letters.every((k) => acquired(k) || _near.on(script) && _spells(k))) continue;
        final st = _state(w.stateKey);
        final level = st == null
            ? _wordStart(w).level
            : st.state.isAcquiredOrBetter
            ? st.level
            : st.progress.levelForSession(sessionId);
        if (level != Assistance.recall || _pace.keepsFor(w, st, now)) continue;
        final score = _choice.reviews(w, n, st);
        if (score <= top) continue;
        final c = _Cand(w, st != null && st.state.isAcquiredOrBetter && st.isDue(now) ? _Kind.review : _Kind.word, level,
            CardPurpose.word);
        if (band != null && _chanceOf(c) < band.lo) continue;
        best = c;
        top = score;
      }
      if (best == null) continue;
      _rr = (idx + 1) % scripts.length;
      return _toCard(best);
    }
    return null;
  }

  /// A word written from memory reviews its letters that are due: a legible
  /// one is reviewed, one that is not is asked alone. Only that answer can
  /// count against it. A letter met but not acquired gets a recall too, so it
  /// need not come back alone to be learned.
  void _reviewLetters(LearningItem w, AttemptOutcome o, AttemptRecord record, String? written) {
    final verdicts = _letterVerdicts(w, o);
    for (final key in {...w.components, ..._partsOf(w, verdicts)}) {
      var st = _state(key);
      final letter = _letterByKey[key];
      if (letter == null) continue;
      if (st == null) {
        // A block the word taught: known now, or asked alone next.
        if (!_near.inWords(letter)) continue;
        if (!(verdicts?[key] ?? false)) {
          _askAlone.add(key);
          continue;
        }
        final own = _hands.keyIn(letter, written);
        _states[own] = ItemState.placed(own, o.at,
            score: attemptScore(legible: true, timeRatio: record.timeRatio), scheduler: _scheduler, config: config);
        _changed.add(own);
        continue;
      }
      // Seen once and written in a word: met, and not by its model.
      final seen = _near.seen(key);
      final known = st.state.isAcquiredOrBetter;
      if (known ? !st.isDue(o.at) : !st.met && !seen || !config.accelerates(profile)) continue;
      if (!(verdicts?[key] ?? false)) {
        if (known || _choice.turns) _askAlone.add(key);
        continue;
      }
      if (st.key != _hands.keyIn(letter, written)) {
        // Known in the other hand: not due any more, and that is all.
        _hands.credit(st.key, o.at);
        continue;
      }
      final expected = expectedTime(letter, baseline, config.noveltyFactor(masteredCount(letter.script)));
      if (seen) st = st.withProgress(st.progress.straightToRecall()).copyWith(met: true);
      _states[st.key] = st.record(
        AttemptRecord(
          level: Assistance.recall,
          legible: true,
          shapeScore: o.shapeScore,
          duration: expected * record.timeRatio,
          at: o.at,
          sessionId: sessionId,
          gap: 3,
          expected: expected,
          hinted: o.hinted,
        ),
        scheduler: _scheduler,
        config: config,
        cruising: isCruising,
      );
      _changed.add(st.key);
    }
  }

  /// The letters of the blocks of [w]; their verdicts join [verdicts].
  Set<String> _partsOf(LearningItem w, Map<String, bool>? verdicts) {
    if (!_near.on(w.script)) return const {};
    final blocks = {for (final k in w.components) if (_letterByKey[k]?.madeOf case final of? when of.isNotEmpty) k: of};
    if (verdicts != null) {
      for (final MapEntry(:key, value: of) in blocks.entries) {
        for (final k in of) {
          verdicts[k] = (verdicts[k] ?? true) && (verdicts[key] ?? false);
        }
      }
    }
    return {for (final of in blocks.values) ...of};
  }

  /// A letter written from memory before it was taught ([knew]), or not. Two
  /// in a row start the probe above them, once a session.
  void _knewUntaught(LearningItem item, bool knew) {
    final script = item.script;
    final g = _groupOf(item.stateKey, script);
    if (item.isWord || g == null || !config.accelerates(profile)) return;
    if (!knew) {
      _silentStreak[script] = 0;
      return;
    }
    final n = _silentStreak[script] = (_silentStreak[script] ?? 0) + 1;
    if (n >= config.silentProbeAfter && g > (_prof[script]?.placedLevel ?? -1) &&
        !_probes.containsKey(script) && _probedLate.add(script)) {
      _startProbe(script, start: g + 1, lo: g);
    }
  }

  final Set<String> _probedLate = {};

  Card? _nextPlacement() {
    if (_probes.isEmpty || focus.mode == PracticeMode.review) return null;
    final scripts = _activeScripts.where(_probes.containsKey).toList();
    if (scripts.isEmpty) return null;
    for (final pass in [0, 1]) {
      for (var k = 0; k < scripts.length; k++) {
        final s = scripts[(_rr + k) % scripts.length];
        if (pass == 0 && !_scriptAllowed(s)) continue;
        final p = _probes[s]!;
        final item = p.nextItem;
        // Words are not asked in "letters": what the letters showed counts.
        if (item == null || item.isWord && !focus.mode.admitsWords) {
          _credit(s, p);
          return _nextPlacement();
        }
        // In "words" the letters are asked another time.
        if (!item.isWord && !focus.mode.admitsLetters) continue;
        final rot = _activeScripts;
        _rr = (rot.indexOf(s) + 1) % rot.length;
        return Card(
          itemId: item.id,
          script: s,
          assistance: item.isWord ? _askedWord(item) : Assistance.recall,
          isNew: false,
          isReview: false,
          purpose: CardPurpose.placement,
          isWord: item.isWord,
        );
      }
    }
    return null;
  }

  /// The state an item starts from on its first attempt: words and
  /// probe-first letters start at recall on the fast track.
  ItemState _initialState(LearningItem item, CardPurpose purpose, [String? own]) {
    final key = own ?? item.stateKey;
    if (item.isWord) {
      return ItemState(key: item.stateKey, progress: _wordStart(item));
    }
    if (purpose == CardPurpose.probeFirst) {
      return ItemState(key: key, progress: MasteryProgress.probeFirst(fallback: Assistance.trace));
    }
    return ItemState(key: key, progress: const MasteryProgress(level: Assistance.trace));
  }

  /// Where a new word starts. Its letters are known, so it is written from
  /// its sound; but in a joined script the word can hold shapes the learner
  /// has never written (the first ب of باب), and then it is traced and
  /// copied first. A learner whose words are already good is not held back.
  /// Without a voice the word is copied first: it has no sound to go by.
  MasteryProgress _wordStart(LearningItem w) {
    if (silentScripts.contains(w.script)) return const MasteryProgress(level: Assistance.copy);
    if (w.joinedForms.isEmpty) return MasteryProgress.wordStart;
    final p = _prof[w.script];
    if (p != null && p.chance(wordDifficulty(2), word: true) >= config.probeFirstChance) {
      return MasteryProgress.wordStart;
    }
    final written = <String>{
      for (final o in _words[w.script] ?? const <LearningItem>[])
        if (o.id != w.id && (_state(o.stateKey)?.progress.legibleAttempts ?? 0) > 0) ...o.joinedForms,
    };
    return written.containsAll(w.joinedForms)
        ? MasteryProgress.wordStart
        : const MasteryProgress(level: Assistance.trace);
  }

  /// Whether a new item is introduced probe-first: the first group after
  /// a placement, or an item the learner probably writes (Elo chance ≥
  /// 0.6). A learner who said "never written it" first sees a few
  /// attempts' evidence before any probe-first card.
  bool _probeFirst(LearningItem item) {
    final p = _prof[item.script];
    if (p == null || item.unfamiliar) return false;
    final placed = p.placedLevel;
    final group = _groupOf(item.stateKey, item.script);
    if (placed != null && placed >= 0 && group == placed + 1) return true;
    // Two groups in a row that proved easy: the next one is probed whole.
    bool easy(int g) =>
        placed != null && g <= placed || _testedOutGroups.contains('${item.script}|$g');
    if (config.accelerates(profile) && group != null && group >= 2 && easy(group - 1) && easy(group - 2)) {
      return true;
    }
    if (p.selfReport == SelfReport.never && p.attempts < config.minAttemptsForStopNew) return false;
    return chanceOf(item) >= config.probeFirstChance;
  }

  // ------------------------------------------------------------ batches

  /// Letters being learned now: begun, not met, not set aside. A place is
  /// free as soon as one is met. (Children keep whole batches.)
  int get _learningNow {
    if (!config.accelerates(profile)) return _openBatch.length;
    final keys = <String>{}, stubborn = <String>{};
    for (final s in _activeScripts) {
      for (final i in _byScript[s] ?? const <LearningItem>[]) {
        final key = i.stateKey;
        if (isSetAside(key)) continue;
        if (isStubborn(key)) {
          stubborn.add(key);
          continue;
        }
        final st = _state(key)?.state ?? MasteryState.newItem;
        // A skipped introduction has given its place back.
        if (st == MasteryState.learning && !_state(key)!.met || st == MasteryState.newItem && _batch.contains(key)) keys.add(key);
      }
    }
    return keys.length + math.max(0, stubborn.length - 3);
  }

  /// Letters met and not acquired yet.
  int get _metNotAcquired => {
        for (final s in _activeScripts)
          for (final i in _byScript[s] ?? const <LearningItem>[])
            if (_state(i.stateKey) case final st? when st.met && st.state == MasteryState.learning) i.stateKey,
      }.length;

  int _freshRoom() => math.max(
      0,
      math.min(_batchCap - _learningNow,
          sessionNewItems - _introduced.length));

  /// A full batch that is acquired makes room for the next one, adapting
  /// its size: +1 when every first try was legible (≥ 95%), past
  /// [PacingConfig.batchQuickAbove] only when it was also quick; −1 after a
  /// drop-back. A clean and quick batch also raises [sessionNewItems].
  void _maybeRollBatch() {
    final adult = config.accelerates(profile);
    final open = [
      for (final k in _openBatch)
        if (!adult || _knows(k)) k,
    ];
    if (open.isEmpty || open.length < (adult ? _batchSize : _batchCap) ||
        !open.every(_knows)) {
      return;
    }
    final tries = [for (final k in open) _firstTry[k] ?? true];
    final acc = tries.where((t) => t).length / tries.length;
    if (_batchDropBack) {
      _batchSize = math.max(config.batchMin(profile), _batchSize - 1);
    } else if (acc >= config.batchGrowAccuracy) {
      final quick = _batchRatios.isNotEmpty && median(_batchRatios) <= config.batchQuickTimeRatio;
      if (quick || _batchSize < config.batchQuickAbove) {
        _batchSize = math.min(config.batchMax(profile), _batchSize + 1);
      }
      if (quick) _quickBatches++;
    }
    _batch.removeAll(open);
    _batchRatios.clear();
    _batchDropBack = false;
  }

  /// Whether new items may be introduced right now, ignoring the batch
  /// room and due reviews.
  ///
  /// With [assumeProgress] (for [plannedCards]), learning items are assumed
  /// to get acquired during the session, so only the limits, the stop-new
  /// rule and the recall accuracy gate count.
  bool _gatesOpen({bool assumeProgress = false}) {
    if (_stopNew) return false;
    if (_introduced.length >= sessionNewItems) return false;
    final active = _activeScripts;
    for (final k in assumeProgress || config.accelerates(profile) ? const <String>[] : _carriedLearning) {
      if (!active.any((s) => _byScript[s]?.any((i) => i.stateKey == k) ?? false)) continue;
      if (!isSetAside(k) && !(_state(k)?.state.isAcquiredOrBetter ?? false)) return false;
    }
    if (!assumeProgress && _learningNow >= _batchCap) return false;
    final acc = _recentAccuracy;
    if (acc != null && acc < config.recallAccuracyGate(profile)) return false;
    if (config.accelerates(profile) && _metNotAcquired >= config.metNotAcquiredMax) return false;
    return true;
  }

  // ------------------------------------------------------------ candidates

  /// [forPlan]: as [plannedCards] sees them, with the new items that will
  /// be introduced once due reviews and learning items are done.
  /// [relaxed]: the last resort, new items even with the accuracy gate
  /// closed or reviews due.
  List<_Cand> _candidates({bool forPlan = false, bool relaxed = false}) {
    final now = _now();
    final seen = <String>{};
    final out = <_Cand>[];
    final active = _activeScripts;
    for (final script in active) {
      for (final item in _byScript[script] ?? const <LearningItem>[]) {
        final key = item.stateKey;
        if (!_owns(script, key) || !seen.add(key)) continue;
        if (relaxed ? _putOff.contains(key) : isSetAside(key)) continue;
        final base = item.variantOf == null ? null : _items[item.variantOf];
        if (base != null &&
            active.contains(base.script) &&
            !(_state(base.stateKey)?.state.isAcquiredOrBetter ?? false)) {
          continue;
        }
        final st = _state(key);
        final state = st?.state ?? MasteryState.newItem;
        if (state == MasteryState.newItem) {
          if (!relaxed && !_introduced.contains(key) && (_presumes(item) || !_near.mayBegin(item))) continue;
          if (_introduced.contains(key)) {
            out.add(_Cand(item, _Kind.learning, st?.level ?? Assistance.trace));
          } else if (_probeFirst(item)) {
            out.add(_Cand(item, _Kind.fresh, Assistance.recall, CardPurpose.probeFirst));
          } else {
            out.add(_Cand(item, _Kind.fresh, st?.level ?? Assistance.trace));
          }
        } else if (state == MasteryState.learning) {
          final level = st!.progress.levelForSession(sessionId);
          out.add(_Cand(item, _Kind.learning,
              _near.seen(key) ? Assistance.recall : reader == null ? level : _helpFor(item, level)));
        } else if (st!.isDue(now)) {
          out.add(_Cand(item, _Kind.review, st.level, CardPurpose.review));
        }
      }
      if (!forPlan) {
        out.addAll(_wordCandidates(script, now, seen).where(
            (c) => relaxed ? !_putOff.contains(c.item.stateKey) : !isSetAside(c.item.stateKey)));
      }
    }
    final mode = focus.mode;
    if (mode != PracticeMode.mix) {
      final late = now.toUtc().subtract(config.catchUpAfter);
      final catchUp = !forPlan && mode != PracticeMode.review && (_catchUps + 1) * config.catchUpEvery <= _modeCards + 1;
      out.removeWhere((c) => mode == PracticeMode.review
          ? c.kind != _Kind.review
          : c.item.isWord != (mode == PracticeMode.words) &&
              !(catchUp && c.kind == _Kind.review && !_state(c.item.stateKey)!.due!.isAfter(late)));
    }
    final hasReviews = out.any((c) => c.kind == _Kind.review);
    if (relaxed) {
      final room = math.max(1, _freshRoom());
      final keep = _freshAllowed(out.where((c) => c.kind == _Kind.fresh), room);
      out.removeWhere((c) => c.kind == _Kind.fresh && !keep.contains(c));
    } else if (forPlan ? !_gatesOpen(assumeProgress: true) : hasReviews || !_gatesOpen()) {
      out.removeWhere((c) => c.kind == _Kind.fresh);
    } else {
      final keep = _freshAllowed(out.where((c) => c.kind == _Kind.fresh), _freshRoom());
      out.removeWhere((c) => c.kind == _Kind.fresh && !keep.contains(c));
    }
    return out;
  }

  /// Words of [script] spelled only with known letters (once the script has
  /// enough of them): due word reviews, words being learned, and the next few
  /// new words, short ones first. While there are hardly any new ones, also
  /// words with one letter still unknown, shown.
  Iterable<_Cand> _wordCandidates(String script, DateTime now, Set<String> seen) sync* {
    final words = _words[script];
    if (words == null || words.isEmpty) return;
    final letters = _byScript[script] ?? const <LearningItem>[];
    var fresh = 0;
    final writes = _near.writes(script);
    if (writes || {for (final i in letters) if (_knows(i.stateKey) || _near.seen(i.stateKey)) i.stateKey}.length >= config.wordsMinAcquiredLetters) {
      // 2–3 letter words from 3 acquired letters; longer ones once 80% of
      // the first teaching group is acquired (content unlocks).
      final first = (_groups[script] ?? const <List<LearningItem>>[]).firstOrNull ?? const <LearningItem>[];
      final firstAcquired = first.where((i) => _knows(i.stateKey)).length;
      final longOk = first.isNotEmpty && firstAcquired / first.length >= config.wordsUnlockAcquiredShare;
      final resting = <_Cand>[];
      final atOnce = _pace.atOnce(script);
      _Cand? waiting;
      var any = false;
      for (final w in reader == null ? words : _choice.ordered(script)) {
        if (w.components.length > 3 && !longOk && !writes && !(reader != null && w.familiarity >= 0.6)) continue;
        if (!seen.add(w.stateKey)) continue;
        if (!w.components.every(_spells)) continue;
        final st = _state(w.stateKey);
        final state = st?.state ?? MasteryState.newItem;
        if (state == MasteryState.newItem) {
          final c = _Cand(w, _Kind.word, st?.level ?? _wordStart(w).level, CardPurpose.word);
          if (_choice.elsewhere(w) > 0) {
            resting.add(c);
          } else if (!_putOff.contains(w.stateKey) && fresh++ < 3) {
            if (fresh <= atOnce) {
              any = true;
              yield c;
            } else {
              waiting ??= c;
            }
          }
        } else if (state == MasteryState.learning) {
          final c = _Cand(w, _Kind.word, st!.progress.levelForSession(sessionId), CardPurpose.word);
          if (_choice.rests(st) || _choice.elsewhere(w) > 0) {
            resting.add(c);
          } else {
            any = true;
            yield c;
          }
        } else if (st!.isDue(now)) {
          any = true;
          yield _Cand(w, _Kind.review, st.level, CardPurpose.review);
        }
      }
      if (fresh == 0) yield* resting;
      // Nothing else to ask: a new word all the same.
      if (!any && waiting != null) yield waiting;
    }
    if (fresh < config.shownWordsUnder) yield* _choice.shown(script);
  }

  /// Early reviews: the weakest acquired items of the active scripts
  /// (lowest FSRS retrievability, recent failures first), not due yet.
  /// Those asked least this session come first: practice ahead of the due
  /// date leaves the schedule alone, so by weakness only the same few
  /// letters would come back for ever.
  List<_Cand> _extraCandidates() {
    final now = _now();
    final asked = <String, int>{};
    for (final k in _issuedKeys) {
      asked.update(k, (n) => n + 1, ifAbsent: () => 1);
    }
    int times(_Cand c) => asked[c.item.stateKey] ?? 0;
    final seen = <String>{};
    final out = <(double, _Cand)>[], easy = <(double, _Cand)>[];
    for (final script in _activeScripts) {
      for (final item in [..._byScript[script] ?? const <LearningItem>[], ..._words[script] ?? const <LearningItem>[]]) {
        if (!_owns(script, item.stateKey) || !seen.add(item.stateKey)) continue;
        final st = _state(item.stateKey);
        if (!(item.isWord ? focus.mode.admitsWords : focus.mode.admitsLetters)) continue;
        if (st == null || !st.state.isAcquiredOrBetter || st.isDue(now) || isSetAside(item.stateKey) || !_canAsk(item)) continue;
        var weak = st.card == null ? 0.5 : _scheduler.retrievability(st.card!, now);
        weak -= 0.2 * st.progress.recentFailures.length;
        (_near.tooEasy(item) ? easy : out).add((weak, _Cand(item, _Kind.extra, st.level, CardPurpose.consolidation)));
      }
    }
    if (out.isEmpty) out.addAll(easy);
    out.sort((a, b) {
      final c = times(a.$2).compareTo(times(b.$2));
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    // Keep every script in the rotation even with a large review library.
    final counts = <String, int>{};
    return [
      for (final (_, c) in out)
        if (counts.update(c.item.script, (n) => n + 1, ifAbsent: () => 1) <= 6) c,
    ];
  }

  /// The new items the [room] slots go to: one slot at a time to the
  /// script with the fewest introduced items (ties: target order), each
  /// taking its next item in teaching order.
  Set<_Cand> _freshAllowed(Iterable<_Cand> fresh, int room) {
    final queues = <String, List<_Cand>>{};
    for (final c in fresh) {
      (queues[c.item.script] ??= []).add(c);
    }
    if (reader != null) {
      _freshRank.clear();
      for (final q in queues.values) {
        _easiestFirst(q);
        for (final (n, c) in q.indexed) {
          _freshRank[c.item.stateKey] = n;
        }
      }
    }
    final active = _activeScripts;
    final count = {for (final s in queues.keys) s: introducedIn(s)};
    final keep = <_Cand>{};
    for (var k = 0; k < room; k++) {
      String? best;
      for (final s in queues.keys) {
        if (queues[s]!.isEmpty) continue;
        if (best == null ||
            count[s]! < count[best]! ||
            count[s]! == count[best]! && active.indexOf(s) < active.indexOf(best)) {
          best = s;
        }
      }
      if (best == null) break;
      keep.add(queues[best]!.removeAt(0));
      count[best] = count[best]! + 1;
    }
    return keep;
  }

  /// Items of [script] introduced so far: with a state past new, or
  /// introduced this session. Count a shared form once for rotation.
  int introducedIn(String script) => {
        for (final i in _byScript[script] ?? const <LearningItem>[])
          if (_owns(script, i.stateKey) &&
              (_introduced.contains(i.stateKey) ||
              (_state(i.stateKey)?.state ?? MasteryState.newItem) !=
                  MasteryState.newItem))
            i.stateKey
      }.length;

  int _cardsSince(String key) {
    final i = _issuedKeys.lastIndexOf(key);
    return i < 0 ? 1 << 30 : _issuedKeys.length - 1 - i;
  }

  bool _ready(_Cand c) {
    if (_held(c.item.stateKey)) return false;
    if (_wordRests(c.item.stateKey)) return false;
    if (c.kind == _Kind.learning && isStubborn(c.item.stateKey)) return _cardsSince(c.item.stateKey) >= _stubbornGap(c.item.stateKey);
    final need = switch (c.kind) {
      _Kind.learning when _spaced(c) => config.metGap,
      _Kind.learning || _Kind.word when c.assistance == Assistance.recall => config.interleaveMinGap,
      _Kind.extra => 2,
      _ => 1,
    };
    return _cardsSince(c.item.stateKey) >= need +
        (config.accelerates(profile) ? config.gapGrowth * math.max(0, _askedToday(c.item.stateKey) - 2) : 0);
  }

  /// Times [key] was answered today, in any session.
  int _askedToday(String key) {
    final today = calendarDay(_now());
    return (_state(key)?.recent ?? const <AttemptRecord>[]).where((r) => calendarDay(r.at) == today).length;
  }

  /// A letter an adult has met comes back further apart.
  bool _spaced(_Cand c) => config.accelerates(profile) && (_state(c.item.stateKey)?.met ?? false);

  bool _scriptAllowed(String script) {
    if (_activeScripts.length < 2 || _issued.length < 2) return true;
    final n = _issued.length;
    return !(_issued[n - 1].script == script && _issued[n - 2].script == script);
  }

  /// Word cards wanted now: below the target share (a quarter of the
  /// cards; half when the learner's word tier is above the first words, or
  /// while an adult is cruising).
  bool _wantWord(String script) {
    final words = _words[script];
    if (words == null || words.isEmpty) return false;
    if (focus.mode == PracticeMode.words) return true;
    final p = _prof[script];
    final proficient = p != null && p.chance(wordDifficulty(2), word: true) >= config.probeFirstChance;
    var target = proficient ? config.wordShareProficient : config.wordShare;
    if (isCruising) target = math.max(target, config.wordShareCruising);
    if (config.accelerates(profile) && _lettersLeft(script)) target = math.min(target, _near.meeting(script));
    if (_near.writes(script)) target = config.wordShareWriting;
    return _wordCards < target * (_issued.length + 1);
  }

  /// Whether [script] has letters the learner has not met.
  bool _lettersLeft(String script) =>
      (_byScript[script] ?? const <LearningItem>[]).any((i) => !_introduced.contains(i.stateKey) && !_has(i.stateKey) && !_putOff.contains(i.stateKey));

  // ------------------------------------------------------------ reading the hand

  /// Letters not known yet whose model faded in before they were written.
  final Map<String, int> _waited = {};
  final Map<String, int> _freshRank = {};
  final Map<String, double> _readable = {};

  /// How much help the next card of a letter being learned gives: none when
  /// it probably comes from memory, or after two looks at the model since it
  /// last was asked; else the model beside the box.
  Assistance _helpFor(LearningItem item, Assistance level) {
    if (level != Assistance.recall || reader!.chance(_evidence(item)) >= 0.4) return level;
    var looks = 0;
    for (final r in _state(item.stateKey)!.recent.reversed) {
      if (r.level == Assistance.recall || looks == 2) break;
      if (r.legible && r.level != Assistance.demo) looks++;
    }
    return looks >= 2 ? level : Assistance.copy;
  }

  /// Everything known about how [item], a letter, is written.
  /// ([ordering]: to choose which comes first.)
  LetterEvidence _evidence(LearningItem item, {bool ordering = false}) {
    final key = item.stateKey;
    final h = reader!;
    var shown = 0, recalled = 0, missed = _waited[key] ?? 0;
    AttemptRecord? last;
    final recent = _state(key)?.recent ?? const <AttemptRecord>[];
    for (final r in recent.skip(math.max(0, recent.length - 6))) {
      if (r.level == Assistance.demo) continue;
      if (r.level == Assistance.recall) {
        r.legible ? recalled++ : missed++;
      } else if (r.legible) {
        shown++;
        last = r;
      }
    }
    var family = 0.0, n = 0;
    final g = _groupOf(key, item.script);
    for (final i in g == null ? const <LearningItem>[] : _groups[item.script]?[g] ?? const <LearningItem>[]) {
      final st = _state(i.stateKey);
      if (i.stateKey == key || st == null) continue;
      n++;
      family += st.state.isAcquiredOrBetter ? 1 : isStubborn(i.stateKey) ? -1 : 0;
    }
    return LetterEvidence(
      shown: math.min(4, shown).toDouble(),
      ease: last == null ? 0 : h.easeOf(last.timeRatio),
      promptness: last == null ? 0 : h.promptnessOf(last.initiationLatencyMs),
      family: family / (n + 1),
      lookalike: HandReader.lookalikeOf(item),
      strokes: ordering && squareScripts.contains(item.script) ? 0 : (item.strokeCount - 2).clamp(0, 4).toDouble(),
      recalled: math.min(3, recalled).toDouble(),
      missed: math.min(3, missed).toDouble(),
      script: h.skillIn(item.script),
    );
  }

  /// Learns from an answer about a letter, before it changes any state.
  void _read(LearningItem item, Card card, AttemptOutcome o, AttemptRecord r) {
    final h = reader!;
    final known = _state(item.stateKey)?.state.isAcquiredOrBetter ?? false;
    final memory = o.level == Assistance.recall;
    if (card.assistance == Assistance.recall && !known) {
      final came = memory && o.legible;
      h.learnRecall(item.script, _evidence(item), came: came);
      if (!memory) _waited[item.stateKey] = (_waited[item.stateKey] ?? 0) + 1;
    }
    if (!o.legible || o.level == Assistance.demo) return;
    if (known && memory) {
      final plain = expectedTime(item, _plain, config.noveltyFactor(masteredCount(item.script)));
      if (plain > Duration.zero) h.learnPace(o.duration.inMicroseconds / plain.inMicroseconds);
    } else if (card.assistance.index < Assistance.recall.index) {
      h.learnTempo(r.timeRatio, o.initiationLatencyMs);
    }
  }

  /// A letter written over its model as one writes what one knows is asked
  /// without it next; two such letters, or one beyond doubt, and the letters
  /// further on are tried too. The model fades in for who waits, so a wrong
  /// guess costs nothing.
  ItemState _readAhead(LearningItem item, AttemptOutcome o, ItemState updated) {
    if (!o.legible || o.level == Assistance.demo || o.level.index >= Assistance.recall.index ||
        updated.state != MasteryState.learning) {
      return updated;
    }
    final before = _states[updated.key];
    _states[updated.key] = updated;
    final p = reader!.chance(_evidence(item));
    before == null ? _states.remove(updated.key) : _states[updated.key] = before;
    final prof = _prof[item.script];
    if (item.lookalike == Lookalike.falseFriend && _near.on(item.script)) return updated;
    if (prof != null && prof.placedAt == null && !_probes.containsKey(item.script) && !item.unfamiliar) {
      _readable[item.stateKey] = p;
      final sure = [for (final i in _byScript[item.script]!) ?_readable[i.stateKey]];
      if (sure.any((v) => v >= 0.8) || sure.where((v) => v >= 0.6).length >= 2) {
        _startProbe(item.script, start: math.min(1, math.max(0, _familiarGroups(item.script).length - 1)));
      }
    }
    if (p < 0.5 || updated.level == Assistance.recall) return updated;
    return updated.withProgress(updated.progress.straightToRecall());
  }

  /// A letter that keeps not coming. It takes no place among the letters
  /// being learned: it returns now and then, further apart each time, while
  /// the others go on. At most three at a time are carried along like this.
  bool isStubborn(String key) {
    if (reader == null) return false;
    final st = _state(key);
    if (st == null || st.state != MasteryState.learning) return false;
    return _missesOf(key) >= 2;
  }

  int _missesOf(String key) =>
      (_waited[key] ?? 0) +
      (_state(key)?.recent ?? const <AttemptRecord>[]).where((r) => r.level == Assistance.recall && !r.legible).length;

  int _stubbornGap(String key) => math.min(16, 4 + 2 * _missesOf(key));

  /// Puts the letters of [q] that come next in an order for this learner:
  /// what they probably find easy, and what completes a word they already
  /// understand, first. Only the next few move, so the teaching order holds
  /// on the whole.
  void _easiestFirst(List<_Cand> q) {
    if (q.length < 2) return;
    final script = q.first.item.script;
    // The first words soon: further on in the list is a letter that makes one.
    final first = _near.of(script).script == 0
        ? const <String, double>{}
        : _near.opensFirstWords(script, {for (final c in q.take(16)) c.item.stateKey});
    final window = first.isNotEmpty ? 16 : squareScripts.contains(script) ? 2 : 5;
    final next = q.take(window).toList();
    final among = {for (final c in next) c.item.stateKey};
    final opens = _opensFriendlyWords(next.first.item.script, among);
    final cost = {
      for (final (n, c) in next.indexed)
        c: 0.35 * n -
            1.5 * reader!.chance(_evidence(c.item, ordering: true)) -
            math.max(opens[c.item.stateKey] ?? 0, 8 * (first[c.item.stateKey] ?? 0)) +
            ((_confusables[c.item.id] ?? const <String>[]).any((o) => isStubborn(_items[o]?.stateKey ?? '')) ? 1.5 : 0),
    };
    next.sort((a, b) => cost[a]!.compareTo(cost[b]!));
    q.setRange(0, next.length, next);
  }

  /// How much each letter of [among] does for a word the learner
  /// understands from another language: 1 when it is the last one missing.
  Map<String, double> _opensFriendlyWords(String script, Set<String> among) {
    final out = <String, double>{};
    for (final w in _words[script] ?? const <LearningItem>[]) {
      if (w.familiarity < 0.6 || w.components.length > 6 || _has(w.stateKey)) continue;
      final missing = {
        for (final k in w.components)
          if ((_state(k)?.state ?? MasteryState.newItem) == MasteryState.newItem && !_introduced.contains(k)) k,
      };
      if (missing.isEmpty || missing.length > 3) continue;
      for (final k in missing.where(among.contains)) {
        out[k] = math.max(out[k] ?? 0, w.familiarity / missing.length);
      }
    }
    return out;
  }

  // ------------------------------------------------------------ director

  /// A new round of [cards] cards.
  /// [goesOn]: the rest of one that a new session takes over.
  void startRound(int cards, {bool goesOn = false}) {
    director?.startRound(cards);
    if (!goesOn) heat.startRound();
  }

  /// How well this round is going.
  final Heat heat;

  /// Changes what is remembered about the item [key] beside its mastery
  /// (`fullShown`, `bestBeauty`).
  void amend(String key, ItemState Function(ItemState st) change) {
    final before = _states[key];
    if (before == null) return;
    final after = change(before);
    if (after.fullShown == before.fullShown && after.met == before.met && after.bestBeauty == before.bestBeauty) return;
    _states[key] = after;
    _changed.add(key);
  }

  /// [st] changed outside this session's cards (a scribble); it is stored
  /// already.
  void adopt(ItemState st) => _states[st.key] = st;

  /// The time [item] should take this learner to write.
  Duration expectedFor(LearningItem item) => expectedTime(item, baseline, config.noveltyFactor(masteredCount(item.script)));

  /// Folds an answer written outside this session's cards (a scribble) into
  /// the estimate of [script], as an answer on a card is: [b] on the scale of
  /// [difficultyOf], [timeRatio] against the expected time (null: not known).
  /// Everything there is asked from memory, so an answer that needed its model
  /// ([level]) says, as on a placement card, that it was not known.
  /// Returns the new record, for storage.
  ScriptProficiency wroteOutside(
    String script, {
    required double b,
    required bool word,
    required bool legible,
    required Assistance level,
    bool hinted = false,
    double? timeRatio,
  }) {
    final before = _prof[script] ?? _derivedProficiency(script);
    return _prof[script] = before.update(
      b: b,
      score: attemptScore(legible: legible && level.index >= Assistance.recall.index, timeRatio: timeRatio ?? 1),
      weight: evidenceWeight(level) * (hinted ? 0.8 : 1),
      word: word,
    );
  }

  /// The model or a hint was shown on the open card.
  void noteHint() => _hinted = true;

  /// Another try on a card already answered.
  void noteRetry({required bool legible}) {
    if (!legible && _retryMisses++ < 2) director?.observe(DirectorSignal.retryMiss);
  }

  /// How often this learner's unaided answers are legible, against what was
  /// estimated: 1 as estimated, less for a hand (or a grader) that slips.
  double _hitRate = 1;
  final List<double> _ratios = [];

  /// The estimated chance of the open card.
  double _asked = 0;

  void _tellDirector(AttemptOutcome o, double ratio, CardPurpose purpose) {
    final d = director;
    if (d == null || purpose == CardPurpose.placement || o.skipped || o.level == Assistance.demo) return;
    if (o.level.index >= Assistance.recall.index && _asked > 0) {
      _hitRate = (_hitRate + 0.05 * ((o.legible ? 1 : 0) - _asked)).clamp(0.75, 1.05);
    }
    if (!o.legible) return d.observe(DirectorSignal.miss);
    // A pause as long as this is someone who was away.
    if (ratio > 6) return;
    // Slow means slow for this learner: a slow hand is not a tired one.
    final usual = _ratios.length < 5 ? 1.0 : math.max(1.0, median(_ratios));
    final slow = ratio > config.hardTimeRatio * usual;
    _ratios.add(ratio);
    if (_ratios.length > 20) _ratios.removeAt(0);
    final latency = o.initiationLatencyMs;
    final past = _latencies[_items[o.itemId]?.isWord ?? false]!;
    final hesitated = latency != null &&
        latency > 3000 && latency < 10000 &&
        past.length >= 5 && latency > 2 * median(past.map((l) => l.toDouble()));
    if (latency != null) {
      past.add(latency.round());
      if (past.length > 20) past.removeAt(0);
    }
    d.observe(slow || _hinted
        ? DirectorSignal.slow
        : hesitated
        ? DirectorSignal.hesitated
        : DirectorSignal.clean);
  }

  /// Estimated chance that the first attempt at [card] is legible. An item
  /// that was taught, or is made of known letters, is never put so low that
  /// it would not be asked again.
  double successChance(Card card) {
    final item = _items[card.itemId]!;
    return _chance(item, _state(item.stateKey), card.assistance, isNew: card.isNew, facet: card.facet);
  }

  double _chance(LearningItem item, ItemState? st, Assistance level, {bool isNew = false, CardFacet facet = CardFacet.form}) {
    double shown(double p) => isNew ? math.min(p, 0.85) : p;
    switch (level) {
      case Assistance.demo:
        return 1;
      case Assistance.trace:
        return shown(0.97);
      case Assistance.copy:
        return shown(0.93);
      case Assistance.coverWriteCompare:
        return shown(0.88);
      case Assistance.recall || Assistance.free:
        break;
    }
    if (st != null && st.state.isAcquiredOrBetter) {
      final card = st.facetCard(facet.name) ?? st.card;
      final r = card == null ? 0.8 : _scheduler.retrievability(card, _now());
      var p = r - 0.1 * st.progress.consecutiveRecallFails;
      // A word is no surer than its letters: the weakest one decides, and
      // two shaky ones are worse than one.
      if (item.isWord) {
        var letters = 1.0;
        for (final key in item.components) {
          final l = _state(key);
          final lc = l?.card;
          if (l == null || lc == null) continue;
          letters *= math.min(1, _scheduler.retrievability(lc, _now()) + 0.05);
        }
        p = math.min(p, letters);
      }
      return (p * _hitRate).clamp(0.60, 0.99);
    }
    final elo = chanceOf(item).clamp(0.05, 0.95);
    if (item.isWord) return math.max(st == null ? _pace.chance(item.script, elo * _hitRate) : elo * _hitRate, 0.62);
    if (reader != null) return reader!.chance(_evidence(item));
    if (st != null && st.state == MasteryState.learning) {
      return math.max(elo, 0.80) * _hitRate - 0.1 * math.min(1, st.progress.consecutiveRecallFails);
    }
    return shown(elo);
  }

  double _chanceOf(_Cand c) => _chance(c.item, _state(c.item.stateKey), c.assistance,
      isNew: c.kind == _Kind.fresh, facet: _nextFacetFor(c));

  Card? _directed(Card? card, DirectorPhase phase) {
    if (card != null) _phase = phase;
    return card;
  }

  Card? _nextDirected(Director d) {
    final band = d.want(warm: heat.warm);
    final phase = band.phase;
    if (_contrastQueue.isNotEmpty) return _directed(_nextContrast(), DirectorPhase.peak);
    // Second-hand letters and whole groups tried out belong to the climb.
    if (phase == DirectorPhase.build && d.calm) {
      final card = _hands.next() ?? (_letterExtras ? _nextGroupTestOut() : null);
      if (card != null) return _directed(card, phase);
    }
    if (phase == DirectorPhase.build || phase == DirectorPhase.peak) {
      if (d.wantsMore && config.accelerates(profile)) {
        final more = _nextMore();
        if (more != null) {
          d.gaveMore();
          return _directed(more, phase);
        }
      }
      if (phase == DirectorPhase.peak) {
        final hard = _nextRegular(band: band, strict: true) ?? _nextStretch();
        if (hard != null) return _directed(hard, phase);
      }
      return _directed(_nextRegular(band: phase == DirectorPhase.peak ? null : band), DirectorPhase.build);
    }
    // An easy card: what is wanted anyway, else something well known.
    // Someone who slips however well they know it is helped by the model.
    if (phase == DirectorPhase.relief && _hitRate < 0.95) {
      final card = _nextRegular(band: band, strict: true, shown: true) ?? _nextEasy(null, shown: true);
      if (card != null) return _directed(card, phase);
    }
    final due = _candidates().where((c) => c.kind == _Kind.review).length;
    if (due >= d.left && phase == DirectorPhase.opening) return _directed(_nextRegular(band: band), phase);
    return _directed(_nextRegular(band: band, strict: true) ?? _nextEasy(band) ?? _nextEasy(null) ?? _nextRegular(band: band), phase);
  }

  /// For a learner to whom nothing is hard any more: a new letter whatever the
  /// share of words, or the longest word there is.
  Card? _nextMore() {
    final cands = _candidates().where((c) => _ready(c) && _scriptAllowed(c.item.script)).toList();
    final fresh = cands.where((c) => c.kind == _Kind.fresh).toList();
    if (fresh.isNotEmpty) return _toCard(_best(fresh));
    final words = cands.where((c) => c.kind == _Kind.word && !_has(c.item.stateKey)).toList();
    if (words.isEmpty) return null;
    return _toCard(words.reduce((a, b) => b.item.components.length > a.item.components.length ? b : a));
  }

  /// A card the learner nearly always writes, words first: a word goes over
  /// several letters at once.
  /// (Without a [band]: the surest there is.)
  /// With [shown] it is copied, the model in sight.
  Card? _nextEasy(Band? band, {bool shown = false}) {
    // Only relief may leave the chosen mode.
    for (final anyKind in [false, if (director!.strained) true]) {
      final known = <(double, _Cand)>[];
      final seen = <String>{};
      for (final script in _activeScripts) {
        if (!_scriptAllowed(script)) continue;
        for (final item in [..._words[script] ?? const <LearningItem>[], ..._byScript[script] ?? const <LearningItem>[]]) {
          if (!anyKind && !(item.isWord ? focus.mode.admitsWords : focus.mode.admitsLetters)) continue;
          if (_near.tooEasy(item)) continue;
          final st = _state(item.stateKey);
          if (st == null || !st.state.isAcquiredOrBetter || st.level != Assistance.recall) continue;
          if (isSetAside(item.stateKey) || _rechecks.containsKey(item.stateKey) || _cardsSince(item.stateKey) < 8) continue;
          if (!_canAsk(item) || !_owns(script, item.stateKey) || !seen.add(item.stateKey)) continue;
          // A due review is never spent on copying.
          if (shown && st.isDue(_now())) continue;
          final c = _Cand(item, st.isDue(_now()) ? _Kind.review : _Kind.extra, shown ? Assistance.copy : st.level,
              st.isDue(_now()) ? CardPurpose.review : CardPurpose.consolidation);
          final p = _chanceOf(c);
          if (shown || band == null ? p >= 0.80 : band.holds(p)) known.add((p, c));
        }
      }
      if (known.isEmpty) continue;
      known.sort((a, b) {
        if (band == null && !shown) return b.$1.compareTo(a.$1);
        final wa = a.$2.item.isWord, wb = b.$2.item.isWord;
        if (wa != wb) return wa ? -1 : 1;
        // Not the same surest few every time.
        if (config.accelerates(profile)) {
          final c = _askedToday(a.$2.item.stateKey).compareTo(_askedToday(b.$2.item.stateKey));
          if (c != 0) return c;
        }
        final c = _cardsSince(b.$2.item.stateKey).compareTo(_cardsSince(a.$2.item.stateKey));
        return c != 0 ? c : b.$1.compareTo(a.$1);
      });
      return _toCard(known.first.$2);
    }
    return null;
  }

  /// Something harder for a learner with no hard card left: a look-alike
  /// pair, a long new word, a known word asked another way, a speed strip.
  Card? _nextStretch() {
    if (focus.mode == PracticeMode.review) return null;
    final pair = _letterExtras ? _nextContrast() : null;
    if (pair != null) return pair;
    if (focus.mode.admitsWords) {
      LearningItem? asked;
      _Cand? long;
      for (final script in _activeScripts) {
        if (!_scriptAllowed(script)) continue;
        for (final w in _words[script] ?? const <LearningItem>[]) {
          final st = _state(w.stateKey);
          if (st == null || !st.state.isAcquiredOrBetter || isSetAside(w.stateKey) || _cardsSince(w.stateKey) < 8 || !_canAsk(w)) continue;
          if (!st.facets.containsKey(CardFacet.meaningToWrite.name) ||
              _heard(w) && !st.facets.containsKey(CardFacet.dictation.name)) {
            asked ??= w;
          }
        }
        for (final c in _wordCandidates(script, _now(), {})) {
          if (_state(c.item.stateKey) == null && !isSetAside(c.item.stateKey) &&
              c.item.components.length > (long?.item.components.length ?? 2)) {
            long = c;
          }
        }
      }
      if (long != null) return _toCard(long);
      // Known words asked another way are for who has nothing left to learn.
      if (asked != null && !_candidates().any((c) => c.kind != _Kind.extra && c.kind != _Kind.review)) {
        return _toCard(_Cand(asked, _Kind.extra, Assistance.recall, CardPurpose.consolidation));
      }
    }
    return _letterExtras ? _nextBurst() : null;
  }

  /// The candidates of [band] among those that can come now. Without
  /// [strict], the ones nearest to it when none is inside.
  List<_Cand> _banded(List<_Cand> all, Band band, {bool strict = false}) {
    var pool = all.where((c) => _ready(c) && _scriptAllowed(c.item.script)).toList();
    if (pool.isEmpty) pool = all.where(_ready).toList();
    if (pool.isEmpty) pool = all;
    final due = pool.where((c) => c.kind == _Kind.review).toList();
    // Due reviews are never pushed out of the round.
    if (due.isNotEmpty && due.length >= director!.left && band.phase == DirectorPhase.build) pool = due;
    final allowed = pool.where((c) => band.allowNew || c.kind != _Kind.fresh).toList();
    // While the learner is calm, new letters, what is due and the last steps of a letter
    // being learned never wait for a hard moment: that is the progress.
    final open = band.phase == DirectorPhase.build && director!.calm;
    final inside = allowed.where((c) {
      final p = _chanceOf(c);
      return band.holds(p) || open && (c.kind == _Kind.fresh || reader != null && c.kind == _Kind.learning) || open && c.kind != _Kind.extra && c.kind != _Kind.word && p >= director!.config.hardFrom;
    }).toList();
    if (inside.isNotEmpty || strict) return inside;
    if (allowed.isNotEmpty) pool = allowed;
    double off(_Cand c) => (_chanceOf(c) - band.target).abs();
    final best = pool.map(off).reduce(math.min);
    return pool.where((c) => off(c) <= best + 0.03).toList();
  }

  Card? _nextRegular({Band? band, bool strict = false, bool shown = false}) {
    _maybeRollBatch();
    if (!shown) {
      final word = _reviewWord(band);
      if (word != null) return word;
    }
    var cands = _candidates();
    var main = cands.where((c) => c.kind != _Kind.extra).toList();
    _pace.letWait(main);
    // One remaining word used to monopolise the queue. An immediate
    // repeat cannot satisfy its interleaved recall requirement. Fill the
    // gap with a known character, even across language boundaries.
    if (main.isEmpty || !main.any(_ready)) {
      main.addAll(_extraCandidates().where((c) => _cardsSince(c.item.stateKey) > 0));
    }
    if (main.isEmpty) main = _candidates(relaxed: true);
    if (main.isNotEmpty && main.every((c) => _cardsSince(c.item.stateKey) == 0)) {
      final alternatives = _candidates(relaxed: true)
          .where((c) => _ready(c) && !c.item.isWord);
      if (_introduced.length < sessionNewItems) main.addAll(alternatives);
    }
    // A genuinely single-card deck has no useful interleaving left.
    main.removeWhere((c) => _cardsSince(c.item.stateKey) == 0);
    if (main.isEmpty) return null;
    if (band != null) {
      main = _banded(main, band, strict: strict);
      if (shown) main = main.where((c) => c.assistance.index < Assistance.recall.index).toList();
      if (main.isEmpty) return null;
    }
    cands = main;
    final hasReview = cands.any((c) => c.kind == _Kind.review);
    final shareAfterLearning =
        _reviewCards / (_issued.length + 1); // if this card is not a review
    final order = shareAfterLearning >= config.reviewShare
        ? [_Kind.learning, _Kind.review, _Kind.word, _Kind.extra]
        : [_Kind.review, _Kind.learning, _Kind.word, _Kind.extra];

    // Passes: strict, then relax readiness, then relax interleaving.
    for (final pass in [0, 1, 2]) {
      if (!hasReview) {
        // Script-major: each script in turn gives its best card.
        final pick = _pickRoundRobin(
            cands.where((c) => pass >= 1 || _ready(c)), pass >= 2);
        if (pick != null) return _toCard(_choice.holding(pick) ?? pick);
        continue;
      }
      for (final kind in order) {
        final pick = _pickRoundRobin(cands.where((c) =>
            c.kind == kind && (pass >= 1 || _ready(c))), pass >= 2);
        if (pick != null) return _toCard(_choice.holding(pick) ?? pick);
      }
    }
    return null;
  }

  _Cand? _pickRoundRobin(Iterable<_Cand> pool, bool ignoreInterleave) {
    final list = pool.toList();
    if (list.isEmpty) return null;
    final scripts = _activeScripts;
    for (var k = 0; k < scripts.length; k++) {
      final idx = (_rr + k) % scripts.length;
      final s = scripts[idx];
      if (!ignoreInterleave && !_scriptAllowed(s)) continue;
      final inScript = list.where((c) => c.item.script == s).toList();
      if (inScript.isEmpty) continue;
      _rr = (idx + 1) % scripts.length;
      return _best(inScript, preferWords: _wantWord(s));
    }
    return null;
  }

  _Cand _best(List<_Cand> l, {bool preferWords = false}) {
    final preferFresh = l.any((c) => c.kind == _Kind.learning &&
            _state(c.item.stateKey)?.progress.fastTrack == true);
    double rank(_Kind k) => switch (k) {
          _Kind.word when preferWords => 0.5,
          _Kind.fresh when preferFresh => 0.75,
          _ => k.index.toDouble(),
        };
    int cmp(_Cand a, _Cand b) {
      if (a.kind != b.kind) return rank(a.kind).compareTo(rank(b.kind));
      switch (a.kind) {
        case _Kind.review:
          final da = _state(a.item.stateKey)!.due!;
          final db = _state(b.item.stateKey)!.due!;
          final c = da.compareTo(db);
          return c != 0 ? c : a.item.order.compareTo(b.item.order);
        case _Kind.learning:
          final c =
              _cardsSince(b.item.stateKey).compareTo(_cardsSince(a.item.stateKey));
          return c != 0 ? c : a.item.order.compareTo(b.item.order);
        case _Kind.word:
          // Unseen words, then the longest unseen active word.
          final c = _cardsSince(b.item.stateKey).compareTo(_cardsSince(a.item.stateKey));
          return c != 0 ? c : _choice.cost(a.item).compareTo(_choice.cost(b.item));
        case _Kind.fresh:
          final ra = _freshRank[a.item.stateKey], rb = _freshRank[b.item.stateKey];
          if (ra != null && rb != null && ra != rb) return ra.compareTo(rb);
          return a.item.order.compareTo(b.item.order);
        case _Kind.extra:
          return _cardsSince(b.item.stateKey).compareTo(_cardsSince(a.item.stateKey));
      }
    }

    l.sort(cmp);
    return l.first;
  }

  Card? _nextGroupTestOut() {
    for (var i = 0; i < _groupTestOutQueue.length; i++) {
      final c = _groupTestOutQueue[i];
      final item = _items[c.itemId];
      if (item == null || isSetAside(item.stateKey) || (_state(item.stateKey)?.state.isAcquiredOrBetter ?? false)) {
        _groupTestOutQueue.removeAt(i);
        i--;
        continue;
      }
      if (!_scriptAllowed(c.script)) continue;
      if (!_introduced.contains(item.stateKey) && _introduced.length >= sessionNewItems) {
        continue;
      }
      return _groupTestOutQueue.removeAt(i);
    }
    return null;
  }

  /// Schedules a 3-rep burst speed drill (`"write 3× smoothly"`) for an
  /// acquired/mastered item that is consistently accurate yet slow (median
  /// `timeRatio > 1.8` over recent recalls).
  Card? _nextBurst() {
    for (final script in _activeScripts) {
      if (!_scriptAllowed(script)) continue;
      for (final item in _byScript[script] ?? const <LearningItem>[]) {
        final st = _state(item.stateKey);
        if (st == null || !st.state.isAcquiredOrBetter) continue;
        if (st.state == MasteryState.fluent) continue;
        if (_burstScheduled.contains(item.stateKey)) continue;
        final ratios = st.progress.lastRecallRatios;
        if (ratios.length >= 3 && st.progress.consecutiveRecallFails == 0 && median(ratios) > 1.8) {
          _burstScheduled.add(item.stateKey);
          return Card(
            itemId: item.id,
            script: item.script,
            assistance: Assistance.recall,
            isNew: false,
            isReview: false,
            purpose: CardPurpose.burst,
            stripCount: 3,
          );
        }
      }
    }
    return null;
  }

  Card? _nextContrast() {
    if (_contrastQueue.isNotEmpty) return _contrastQueue.removeAt(0);
    if (_confusables.isEmpty) return null;
    for (final script in _activeScripts) {
      for (final item in _byScript[script] ?? const <LearningItem>[]) {
        final peers = _confusables[item.id];
        if (peers == null || peers.isEmpty) continue;
        final stA = _state(item.stateKey);
        if (stA == null || !stA.state.isAcquiredOrBetter) continue;
        for (final peerId in peers) {
          final peer = _items[peerId];
          if (peer == null || peer.script != script) continue;
          final stB = _state(peer.stateKey);
          if (stB == null || !stB.state.isAcquiredOrBetter) continue;
          final pairKey = item.id.compareTo(peer.id) < 0 ? '${item.id}|${peer.id}' : '${peer.id}|${item.id}';
          if (!_contrastedPairs.add(pairKey)) continue;
          _contrastQueue.add(Card(
            itemId: peer.id,
            script: peer.script,
            assistance: Assistance.recall,
            isNew: false,
            isReview: false,
            purpose: CardPurpose.contrast,
          ));
          return Card(
            itemId: item.id,
            script: item.script,
            assistance: Assistance.recall,
            isNew: false,
            isReview: false,
            purpose: CardPurpose.contrast,
          );
        }
      }
    }
    return null;
  }

  CardFacet _nextFacetFor(_Cand c) {
    if (!c.item.isWord) return CardFacet.form;
    final st = _state(c.item.stateKey);
    if (st == null || !st.state.isAcquiredOrBetter) return CardFacet.form;
    if (c.assistance != Assistance.recall && c.assistance != Assistance.free) return CardFacet.form;
    final now = _now();
    // Move acquired words past transliteration: meaning-to-write first, then
    // audio dictation (when audio is enabled), alternating as facets come due.
    if (!st.facets.containsKey(CardFacet.meaningToWrite.name) ||
        st.isFacetDue(CardFacet.meaningToWrite.name, now)) {
      return CardFacet.meaningToWrite;
    }
    if (_heard(c.item) &&
        (!st.facets.containsKey(CardFacet.dictation.name) || st.isFacetDue(CardFacet.dictation.name, now))) {
      return CardFacet.dictation;
    }
    return st.recent.length.isEven ? CardFacet.meaningToWrite : (_heard(c.item) ? CardFacet.dictation : CardFacet.meaningToWrite);
  }

  Card _toCard(_Cand c) => Card(
        itemId: c.item.id,
        script: c.item.script,
        assistance: c.assistance,
        isNew: c.kind == _Kind.fresh,
        isReview: c.kind == _Kind.review,
        purpose: c.purpose,
        isWord: c.item.isWord,
        facet: _nextFacetFor(c),
      );

  Card _issue(Card card) {
    _answered = false;
    _hinted = false;
    _retryMisses = 0;
    if (director != null) {
      _asked = successChance(card);
      director!.issued(_asked, directed: _phase != null);
    }
    final key = _items[card.itemId]!.stateKey;
    _hands.issued(card);
    _near.issued(card);
    _choice.issued(card);
    if (card.isNew && !card.isWord) {
      _introduced.add(key);
      _batch.add(key);
    }
    if (focus.mode == PracticeMode.letters || focus.mode == PracticeMode.words) {
      _modeCards++;
      if (card.isReview && !admits(card)) _catchUps++;
    }
    if (card.isReview) _reviewCards++;
    if (card.isWord) _wordCards++;
    _issued.add(card);
    _issuedKeys.add(key);
    return card;
  }

  int get _closingTarget => config.closingEasyCards;

  /// Easiest known items: highest mastery state, then highest
  /// retrievability. Falls back to this session's most legible items at
  /// the copy level when nothing is known yet.
  Card? _nextClosing() {
    final now = _now();
    final known = <LearningItem>[];
    final seen = <String>{};
    for (final s in _activeScripts) {
      for (final i in _byScript[s] ?? const <LearningItem>[]) {
        if (!seen.add(i.stateKey)) continue;
        final st = _state(i.stateKey);
        if (st != null && st.state.isAcquiredOrBetter) known.add(i);
      }
    }
    double ease(LearningItem i) {
      final st = _state(i.stateKey)!;
      final r = st.card == null ? 0.0 : _scheduler.retrievability(st.card!, now);
      return st.state.index * 10 + r;
    }

    if (known.isNotEmpty) {
      final asked = {for (final i in known) i: config.accelerates(profile) ? _askedToday(i.stateKey) : 0};
      known.sort((a, b) => asked[a] != asked[b] ? asked[a]!.compareTo(asked[b]!) : ease(b).compareTo(ease(a)));
      final top = known.take(_closingTarget).toList();
      final pick = _rotate(top);
      final st = _state(pick.stateKey)!;
      return Card(
          itemId: pick.id,
          script: pick.script,
          assistance: st.level,
          isNew: false,
          isReview: st.isDue(now),
          isClosing: true,
          purpose: CardPurpose.closing);
    }

    final practised = <LearningItem>[];
    for (final k in _outcomeKeys.toSet()) {
      final item = _items.values.firstWhere((i) => i.stateKey == k);
      if (!item.isWord && !isSetAside(k)) practised.add(item);
    }
    if (practised.isEmpty) return null;
    double rate(LearningItem i) {
      final p = _state(i.stateKey)!.progress;
      return p.attempts == 0 ? 0 : p.legibleAttempts / p.attempts;
    }

    practised.sort((a, b) => rate(b).compareTo(rate(a)));
    final pick = _rotate(practised.take(_closingTarget).toList());
    final level = _state(pick.stateKey)!.level;
    return Card(
        itemId: pick.id,
        script: pick.script,
        assistance:
            level.index < Assistance.copy.index ? level : Assistance.copy,
        isNew: false,
        isReview: false,
        isClosing: true,
        purpose: CardPurpose.closing);
  }

  /// Picks from [top] in turn, avoiding items already used in the closing
  /// run and (if possible) the script of the previous cards.
  LearningItem _rotate(List<LearningItem> top) {
    final start = _closingDone % top.length;
    for (var k = 0; k < top.length; k++) {
      final i = top[(start + k) % top.length];
      if (!_closingSeen.contains(i.stateKey) &&
          _cardsSince(i.stateKey) >= 1 &&
          _scriptAllowed(i.script)) {
        return i;
      }
    }
    for (var k = 0; k < top.length; k++) {
      final i = top[(start + k) % top.length];
      if (!_closingSeen.contains(i.stateKey) &&
          _cardsSince(i.stateKey) > 0) {
        return i;
      }
    }
    // Every item in the preferred set may have been used. Prefer any item
    // other than the immediately previous card so the closing run can still
    // avoid back-to-back repeats when there is another known item available.
    for (var k = 0; k < top.length; k++) {
      final i = top[(start + k) % top.length];
      if (_cardsSince(i.stateKey) > 0) {
        return i;
      }
    }
    return top[start];
  }
}
