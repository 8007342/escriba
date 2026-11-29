import 'dart:math' as math;

import 'assistance.dart';
import 'baseline.dart';
import 'item_state.dart';
import 'mastery.dart';
import 'models.dart';
import 'pacing_config.dart';
import 'scheduling.dart';
import 'stats.dart';

/// One prompt card the session presents.
class Card {
  const Card({
    required this.itemId,
    required this.script,
    required this.assistance,
    required this.isNew,
    required this.isReview,
    this.isClosing = false,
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

  @override
  String toString() =>
      'Card($itemId, $script, ${assistance.name}${isNew ? ', new' : ''}'
      '${isReview ? ', review' : ''}${isClosing ? ', closing' : ''})';
}

enum _Kind { review, learning, fresh }

class _Cand {
  _Cand(this.item, this.kind, this.assistance);
  final LearningItem item;
  final _Kind kind;
  final Assistance assistance;
}

/// Plans one practice session (practice-session "Session shape",
/// "Interleaved target scripts"; mastery-pacing "New-item limits"; D7, D8).
///
/// Call [next] (or iterate [cards], which is lazy) for the next card, and
/// [recordOutcome] after each attempt; the next card depends on outcomes.
///
/// Selection, recomputed for every card:
/// 1. Candidates per active script (the pinned script, else the targets):
///    due reviews, learning items (introduced, not acquired), and new items
///    in teaching order. Shared Simplified/Traditional items (same
///    `sharedId`) appear once; a Traditional variant (`variantOf`) waits
///    until its Simplified item is acquired when both scripts are active.
/// 2. Priority: due reviews → learning items → new items. When reviews are
///    due, a learning card is allowed only while reviews keep at least 70%
///    of the session's cards.
/// 3. New items need: fewer than the per-session limit introduced, every
///    item still learning at session start now acquired, recent recall
///    accuracy ≥ 85%, no due reviews left, and the stop-new rule not hit.
///    The remaining new-item slots are spread over the active scripts one
///    at a time, the script with the fewest items introduced so far (ever,
///    this session included) first, ties in target order. With fewer slots
///    than scripts, each script gets at most one new item and the scripts
///    left out come first in the next session, so new items rotate through
///    all targets across sessions.
/// 4. Scripts rotate round-robin; no script gets a third consecutive card
///    while another script has a candidate. Without due reviews the
///    rotation is over scripts, not kinds: each script in turn gives its
///    next learning card, else its new item, so every script with a card
///    available takes part instead of the first introduced ones cycling
///    their ladders. A learning item waits for other cards in between (2
///    before a recall, so recalls interleave).
/// 5. Once ≥ 5 graded attempts are in and session accuracy is below 70%,
///    new items stop and the session switches to a closing run of the
///    easiest known items, ending after a legible one.
class SessionPlanner {
  SessionPlanner({
    required Map<String, List<LearningItem>> itemsByScript,
    required Map<String, ItemState> states,
    required List<String> targets,
    this.pinnedScript,
    required this.baseline,
    this.config = const PacingConfig(),
    this.profile = LearnerProfile.adult,
    DateTime Function()? now,
    String? sessionId,
    ReviewScheduler? scheduler,
  })  : _now = now ?? DateTime.now,
        _scheduler = scheduler ?? ReviewScheduler(config: config),
        _states = Map.of(states),
        targets = List.unmodifiable(targets) {
    this.sessionId =
        sessionId ?? 'session-${_now().toUtc().microsecondsSinceEpoch}';
    for (final entry in itemsByScript.entries) {
      final list = [...entry.value]..sort((a, b) => a.order.compareTo(b.order));
      _byScript[entry.key] = list;
      for (final i in list) {
        _items[i.id] = i;
      }
    }
    _carriedLearning = {
      for (final i in _items.values)
        if (_activeScripts.contains(i.script) &&
            _states[i.stateKey]?.state == MasteryState.learning)
          i.stateKey
    };
  }

  final List<String> targets;
  final String? pinnedScript;
  final Baseline baseline;
  final PacingConfig config;
  final LearnerProfile profile;
  late final String sessionId;

  final DateTime Function() _now;
  final ReviewScheduler _scheduler;
  final Map<String, ItemState> _states;
  final Map<String, List<LearningItem>> _byScript = {};
  final Map<String, LearningItem> _items = {};
  late final Set<String> _carriedLearning;

  final List<Card> _issued = [];
  final List<String> _issuedKeys = [];
  final List<String> _outcomeKeys = [];
  final Set<String> _introduced = {};
  int _reviewCards = 0;
  int _rr = 0;
  int _graded = 0;
  int _legible = 0;
  bool _stopNew = false;
  bool _closing = false;
  int _closingDone = 0;
  bool _ended = false;

  List<String> get _activeScripts =>
      pinnedScript != null ? [pinnedScript!] : targets;

  /// Current item states, keyed by `LearningItem.stateKey`.
  Map<String, ItemState> get states => Map.unmodifiable(_states);

  /// Cards issued so far.
  List<Card> get issued => List.unmodifiable(_issued);

  /// Legible share of graded (non-demo) attempts this session; 1.0 before any.
  double get sessionAccuracy => _graded == 0 ? 1.0 : _legible / _graded;

  /// Whether the stop-new rule has triggered.
  bool get newItemsStopped => _stopNew;

  /// Whether the session is in its closing (end-on-a-win) run.
  bool get isClosing => _closing;

  bool get isFinished => _ended;

  /// Number of new items introduced this session.
  int get introducedCount => _introduced.length;

  /// Cards this session is expected to take: those issued so far plus an
  /// estimate of what is left if every attempt from now on is legible (one
  /// card per due review; the remaining ladder rungs for each learning
  /// item and for the new items that will be introduced), capped at
  /// [PacingConfig.maxSessionCards]. Failed attempts add cards, so the
  /// estimate can grow during the session; it never falls below the cards
  /// issued.
  int get plannedCards {
    if (_ended) return _issued.length;
    var left = 0;
    if (_closing) {
      left = math.max(1, _closingTarget - _closingDone);
    } else {
      final cands = _candidates(forPlan: true);
      final room = math.max(0, config.newItemsPerSession(profile) - _introduced.length);
      var fresh = 0;
      for (final c in cands) {
        switch (c.kind) {
          case _Kind.review:
            left += 1;
          case _Kind.learning:
            left += _rungsLeft(c);
          case _Kind.fresh:
            if (fresh++ < room) left += _rungsLeft(c);
        }
      }
    }
    return math.min(config.maxSessionCards, _issued.length + left);
  }

  /// Legible cards an item still needs before it is acquired.
  int _rungsLeft(_Cand c) {
    final p = _states[c.item.stateKey]?.progress;
    final sameRun = p != null && p.ladderSession == sessionId;
    int left(int need, int have) => math.max(0, need - (sameRun ? have : 0));
    final recalls = left(config.recallsToAcquire, p?.recalls ?? 0);
    final cover = config.coverWriteComparesToAdvance;
    final copies = config.copiesToAdvance;
    return switch (c.assistance) {
      Assistance.demo => 1 + config.tracesToAdvance + copies + cover + config.recallsToAcquire,
      Assistance.trace => left(config.tracesToAdvance, p?.traces ?? 0) + copies + cover + recalls,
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
  Card? next() {
    if (_ended) return null;
    if (_issued.length >= config.maxSessionCards) {
      _ended = true;
      return null;
    }
    final card = _closing ? _nextClosing() : _nextRegular();
    if (card == null) {
      _ended = true;
      return null;
    }
    _issue(card);
    return card;
  }

  /// Records an attempt's outcome and returns the item's updated state
  /// (for storage under `item.stateKey`).
  ItemState recordOutcome(AttemptOutcome o) {
    final item = _items[o.itemId] ??
        (throw ArgumentError('Unknown item ${o.itemId}'));
    final key = item.stateKey;
    final last = _outcomeKeys.lastIndexOf(key);
    final gap = last < 0 ? null : _outcomeKeys.length - 1 - last;
    final expected = expectedTime(
        item, baseline, config.noveltyFactor(masteredCount(item.script)));
    final record = AttemptRecord.fromOutcome(o,
        sessionId: sessionId, expected: expected, gap: gap);
    final updated = (_states[key] ?? ItemState(key: key))
        .record(record, scheduler: _scheduler, config: config);
    _states[key] = updated;
    _outcomeKeys.add(key);

    if (o.level != Assistance.demo) {
      _graded++;
      if (o.legible) _legible++;
    }
    final wasClosingCard = _issued.isNotEmpty &&
        _issued.last.isClosing &&
        _issuedKeys.last == key;
    if (wasClosingCard) {
      _closingDone++;
      if (o.legible && _closingDone >= _closingTarget) _ended = true;
      if (_closingDone >= _closingTarget * 2) _ended = true;
    }
    if (!_stopNew &&
        _graded >= config.minAttemptsForStopNew &&
        sessionAccuracy < config.stopNewBelowAccuracy) {
      _stopNew = true;
      _closing = true;
    }
    return updated;
  }

  /// Mastered-or-fluent items in [script] (drives the novelty factor).
  int masteredCount(String script) {
    final keys = {for (final i in _byScript[script] ?? const []) i.stateKey};
    return keys
        .where((k) =>
            (_states[k]?.state.index ?? 0) >= MasteryState.mastered.index)
        .length;
  }

  /// Whether new items may be introduced right now, ignoring the limit
  /// and due reviews.
  ///
  /// With [assumeProgress] (for [plannedCards]), learning items are assumed
  /// to get acquired during the session, so only the limit, the stop-new
  /// rule and the recall accuracy gate count.
  bool _gatesOpen({bool assumeProgress = false}) {
    if (_stopNew) return false;
    if (_introduced.length >= config.newItemsPerSession(profile)) return false;
    for (final k in assumeProgress ? const <String>[] : _carriedLearning) {
      if (!(_states[k]?.state.isAcquiredOrBetter ?? false)) return false;
    }
    final acc = recentRecallAccuracy(_states.values,
        window: config.recentRecallWindow);
    if (acc != null && acc < config.recallAccuracyGate) return false;
    return true;
  }

  /// [forPlan]: as [plannedCards] sees them, with the new items that will
  /// be introduced once due reviews and learning items are done.
  List<_Cand> _candidates({bool forPlan = false}) {
    final now = _now();
    final seen = <String>{};
    final out = <_Cand>[];
    final active = _activeScripts;
    for (final script in active) {
      for (final item in _byScript[script] ?? const <LearningItem>[]) {
        final key = item.stateKey;
        if (!seen.add(key)) continue; // shared item: practised once
        final base = item.variantOf == null ? null : _items[item.variantOf];
        if (base != null &&
            active.contains(base.script) &&
            !(_states[base.stateKey]?.state.isAcquiredOrBetter ?? false)) {
          continue;
        }
        final st = _states[key];
        final state = st?.state ?? MasteryState.newItem;
        if (state == MasteryState.newItem) {
          if (_introduced.contains(key)) {
            out.add(_Cand(item, _Kind.learning, st?.level ?? Assistance.demo));
          } else {
            out.add(_Cand(item, _Kind.fresh, st?.level ?? Assistance.demo));
          }
        } else if (state == MasteryState.learning) {
          out.add(_Cand(
              item, _Kind.learning, st!.progress.levelForSession(sessionId)));
        } else if (st!.isDue(now)) {
          out.add(_Cand(item, _Kind.review, st.level));
        }
      }
    }
    final hasReviews = out.any((c) => c.kind == _Kind.review);
    if (forPlan ? !_gatesOpen(assumeProgress: true) : hasReviews || !_gatesOpen()) {
      out.removeWhere((c) => c.kind == _Kind.fresh);
    } else {
      final keep = _freshAllowed(out.where((c) => c.kind == _Kind.fresh));
      out.removeWhere((c) => c.kind == _Kind.fresh && !keep.contains(c));
    }
    return out;
  }

  /// The new items the remaining slots go to: one slot at a time to the
  /// script with the fewest introduced items (ties: target order), each
  /// taking its next item in teaching order.
  Set<_Cand> _freshAllowed(Iterable<_Cand> fresh) {
    final room = config.newItemsPerSession(profile) - _introduced.length;
    final queues = <String, List<_Cand>>{};
    for (final c in fresh) {
      (queues[c.item.script] ??= []).add(c);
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
            count[s] == count[best] && active.indexOf(s) < active.indexOf(best)) {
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
  /// introduced this session.
  int introducedIn(String script) => {
        for (final i in _byScript[script] ?? const <LearningItem>[])
          if (_introduced.contains(i.stateKey) ||
              (_states[i.stateKey]?.state ?? MasteryState.newItem) !=
                  MasteryState.newItem)
            i.stateKey
      }.length;

  int _cardsSince(String key) {
    final i = _issuedKeys.lastIndexOf(key);
    return i < 0 ? 1 << 30 : _issuedKeys.length - 1 - i;
  }

  bool _ready(_Cand c) {
    final need = c.kind == _Kind.learning && c.assistance == Assistance.recall
        ? config.interleaveMinGap
        : 1;
    return _cardsSince(c.item.stateKey) >= need;
  }

  bool _scriptAllowed(String script) {
    if (_activeScripts.length < 2 || _issued.length < 2) return true;
    final n = _issued.length;
    return !(_issued[n - 1].script == script && _issued[n - 2].script == script);
  }

  Card? _nextRegular() {
    final cands = _candidates();
    if (cands.isEmpty) return null;
    final hasReview = cands.any((c) => c.kind == _Kind.review);
    final shareAfterLearning =
        _reviewCards / (_issued.length + 1); // if this card is not a review
    final order = hasReview
        ? (shareAfterLearning >= config.reviewShare
            ? [_Kind.learning, _Kind.review]
            : [_Kind.review, _Kind.learning])
        : [_Kind.learning, _Kind.fresh];

    // Passes: strict, then relax readiness, then relax interleaving.
    for (final pass in [0, 1, 2]) {
      if (!hasReview) {
        // Script-major: each script in turn, its learning card before its
        // new item.
        final pick = _pickRoundRobin(
            cands.where((c) => pass >= 1 || _ready(c)), pass >= 2);
        if (pick != null) return _toCard(pick);
        continue;
      }
      for (final kind in order) {
        final pick = _pickRoundRobin(cands.where((c) =>
            c.kind == kind && (pass >= 1 || _ready(c))), pass >= 2);
        if (pick != null) return _toCard(pick);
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
      return _best(inScript);
    }
    return null;
  }

  _Cand _best(List<_Cand> l) {
    int cmp(_Cand a, _Cand b) {
      if (a.kind != b.kind) return a.kind.index.compareTo(b.kind.index);
      switch (a.kind) {
        case _Kind.review:
          final da = _states[a.item.stateKey]!.due!;
          final db = _states[b.item.stateKey]!.due!;
          final c = da.compareTo(db);
          return c != 0 ? c : a.item.order.compareTo(b.item.order);
        case _Kind.learning:
          final c =
              _cardsSince(b.item.stateKey).compareTo(_cardsSince(a.item.stateKey));
          return c != 0 ? c : a.item.order.compareTo(b.item.order);
        case _Kind.fresh:
          return a.item.order.compareTo(b.item.order);
      }
    }

    l.sort(cmp);
    return l.first;
  }

  Card _toCard(_Cand c) => Card(
        itemId: c.item.id,
        script: c.item.script,
        assistance: c.assistance,
        isNew: c.kind == _Kind.fresh,
        isReview: c.kind == _Kind.review,
      );

  void _issue(Card card) {
    final key = _items[card.itemId]!.stateKey;
    if (card.isNew) _introduced.add(key);
    if (card.isReview) _reviewCards++;
    _issued.add(card);
    _issuedKeys.add(key);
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
        final st = _states[i.stateKey];
        if (st != null && st.state.isAcquiredOrBetter) known.add(i);
      }
    }
    double ease(LearningItem i) {
      final st = _states[i.stateKey]!;
      final r = st.card == null ? 0.0 : _scheduler.retrievability(st.card!, now);
      return st.state.index * 10 + r;
    }

    if (known.isNotEmpty) {
      known.sort((a, b) => ease(b).compareTo(ease(a)));
      final top = known.take(_closingTarget).toList();
      final pick = _rotate(top);
      final st = _states[pick.stateKey]!;
      return Card(
          itemId: pick.id,
          script: pick.script,
          assistance: st.level,
          isNew: false,
          isReview: st.isDue(now),
          isClosing: true);
    }

    final practised = <LearningItem>[];
    for (final k in _outcomeKeys.toSet()) {
      final item = _items.values.firstWhere((i) => i.stateKey == k);
      practised.add(item);
    }
    if (practised.isEmpty) return null;
    double rate(LearningItem i) {
      final p = _states[i.stateKey]!.progress;
      return p.attempts == 0 ? 0 : p.legibleAttempts / p.attempts;
    }

    practised.sort((a, b) => rate(b).compareTo(rate(a)));
    final pick = _rotate(practised.take(_closingTarget).toList());
    final level = _states[pick.stateKey]!.level;
    return Card(
        itemId: pick.id,
        script: pick.script,
        assistance:
            level.index < Assistance.copy.index ? level : Assistance.copy,
        isNew: false,
        isReview: false,
        isClosing: true);
  }

  /// Picks from [top] in turn, avoiding the item and (if possible) the
  /// script of the previous cards.
  LearningItem _rotate(List<LearningItem> top) {
    final start = _closingDone % top.length;
    for (var k = 0; k < top.length; k++) {
      final i = top[(start + k) % top.length];
      if (_cardsSince(i.stateKey) >= 1 && _scriptAllowed(i.script)) return i;
    }
    return top[start];
  }
}
