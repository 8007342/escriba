part of 'session_planner.dart';

/// The learner's own results set the pace of new words (r4-pace D12, D13).
class _WordPace {
  _WordPace(this.p);

  final SessionPlanner p;
  PacingConfig get config => p.config;

  bool _on(String script) => config.atSight && p._near.on(script) && p._choice.turns && !p.silentScripts.contains(script);

  /// The state of [w] after the answer [r] to its first card, if that shows
  /// that nothing is left to learn now; else null.
  ItemState? atSight(LearningItem w, ItemState prior, Card? card, AttemptRecord r, {required bool unaided}) {
    if (!w.isWord || w.familiarity < config.sightFrom || !_on(w.script) || card?.assistance != Assistance.recall || r.level != Assistance.recall) return null;
    if (!unaided || !r.legible || r.hinted || prior.recent.isNotEmpty || prior.state.isAcquiredOrBetter) return null;
    final days = _wait(w, r);
    return days == null ? null : prior.learnedAtSight(r, days: days, scheduler: p._scheduler);
  }

  /// [now], the state of [w] after [r]: a word that took more than one answer
  /// and is learned with this one waits as long for its review as one learned
  /// at sight, if this answer was as good. It is known no less.
  ItemState finished(LearningItem w, ItemState prior, ItemState now, AttemptRecord r, {required bool unaided}) {
    if (!w.isWord || !_on(w.script) || !unaided || prior.state.isAcquiredOrBetter || !now.state.isAcquiredOrBetter) return now;
    if (!r.legible || r.hinted || r.level != Assistance.recall) return now;
    final days = _wait(w, r);
    return days == null ? now : now.firstReviewIn(r, days: days, scheduler: p._scheduler);
  }

  /// Days until the first review after the answer [r]; null when it was not
  /// quick or not readable enough.
  double? _wait(LearningItem w, AttemptRecord r) {
    final limit = p._near.writes(w.script) ? config.sightTimeRatio : config.sightTimeRatioNew;
    if (r.timeRatio > limit || r.shapeScore < config.sightShape) return null;
    final days = (w.familiarity >= config.sightNear ? config.sightNearDays : config.sightDays) *
        (gradeFor(r, config: config) == fsrs.Rating.easy ? config.sightEasy : 1) *
        _patience(w.script);
    return math.min(days, config.sightMostDays);
  }

  final Map<String, double> _patiences = {};

  /// How much longer the first review may wait for this learner, as the last
  /// first reviews of words learned at sight came out. Nothing extra is
  /// stored: the answers are there.
  double _patience(String script) => _patiences[script] ??= () {
    if (!config.sightAdapts) return 1.0;
    final later = <AttemptRecord>[];
    for (final w in p._words[script] ?? const <LearningItem>[]) {
      final st = p._state(w.stateKey);
      if (st == null || st.progress.recalls != 1 || !st.state.isAcquiredOrBetter || st.recent.length < 2 || st.progress.attempts > st.recent.length) continue;
      final first = st.recent.first, next = st.recent[1];
      if (next.at.difference(first.at) >= const Duration(hours: 36)) later.add(next);
    }
    if (later.length < 8) return 1.0;
    later.sort((a, b) => b.at.compareTo(a.at));
    final last = later.take(30).toList();
    final right = last.where((r) => r.legible && r.level == Assistance.recall && !r.hinted).length / last.length;
    return right >= 0.9 ? 2.0 : right >= 0.8 ? 1.4 : right >= 0.7 ? 1.0 : 0.6;
  }();

  /// Words to write right before a new one comes again.
  int _owed = 0;
  final Map<String, double> _rate = {};

  void wordAnswered(LearningItem w, {required bool isNew, required bool right}) {
    final script = w.script;
    if (!_on(script)) return;
    _owed = right ? math.max(0, _owed - 1) : math.min(3, _owed + config.newWordsAfterMiss);
    if (isNew) _rate[script] = (_rate[script] ?? 0.75) * 0.85 + (right ? 0.15 : 0);
  }

  /// The chance that a new word of [script] comes out right, by how the last
  /// ones went; [estimate] without any.
  double chance(String script, double estimate) => math.max(estimate, _rate[script] ?? 0);

  /// How much longer new words may be, as longer ones probably succeed.
  double longer(String script) {
    final r = p._prof[script];
    if (r == null || !_on(script)) return 0;
    return [for (final n in const [5, 7, 9]) if (r.chance(wordDifficulty(n), word: true) >= config.probeFirstChance) 1].length.toDouble();
  }

  /// Reviews take their part of the cards ([PacingConfig.reviewsAtMost]); past
  /// it, while new words go well, a word that is still probably known waits.
  /// No more than about half a round of them waits; then they come first again.
  void letWait(List<_Cand> cands) {
    if (p._reviewCards < config.reviewsAtMost * (p._issued.length + 1)) return;
    if (cands.where((c) => c.kind == _Kind.review && c.item.isWord).length > config.waitingAtMost) return;
    bool goesOn(String script) => cands.any((c) => c.kind == _Kind.word && c.item.script == script && p._ready(c));
    final now = p._now();
    cands.removeWhere((c) {
      if (c.kind != _Kind.review || !c.item.isWord || !_on(c.item.script) || _owed > 0 || !goesOn(c.item.script)) return false;
      final card = p._state(c.item.stateKey)?.card;
      return card != null && p._scheduler.retrievability(card, now) >= config.canWait;
    });
  }

  /// A learned word is not asked before its time only for letters the learner
  /// has written for years: a new word goes over them as well.
  bool keepsFor(LearningItem w, ItemState? st, DateTime now) =>
      st != null && st.state.isAcquiredOrBetter && !st.isDue(now) && _on(w.script) && p._near.writes(w.script);

  /// How far a word begun earlier stands before the new ones. One that was
  /// already right from memory lacks one answer: left for some days
  /// ([PacingConfig.leftBehind]), or begun in an older version, it comes before
  /// all of them. The others are mixed in among them.
  double headStart(LearningItem w) {
    final st = _on(w.script) ? p._state(w.stateKey) : null;
    if (st?.state != MasteryState.learning) return 0;
    final left = st!.recent.isNotEmpty && p._now().difference(st.recent.last.at) >= config.leftBehind;
    return left && st.progress.recalls > 0 ? 1e7 : 30000;
  }

  /// What a new word is worth against one known, where letters are due.
  double newWordFor(String script) => _on(script) && _owed == 0 ? 15 : 6;

  /// New words offered at a time.
  int atOnce(String script) => _on(script) && _owed > 0 ? 0 : config.newWordsAtOnce;
}
