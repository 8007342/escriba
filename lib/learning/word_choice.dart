part of 'session_planner.dart';

/// Which word is asked, so that letters are repeated and words are not
/// (r3-variety). Nothing here decides what is due or known.
class _WordChoice {
  _WordChoice(this.p);

  final SessionPlanner p;
  PacingConfig get config => p.config;

  /// As the app plans for adults; the fixed rules keep the words as listed.
  bool get _adult => p.reader != null && config.accelerates(p.profile);

  /// Words take turns, and letters are practised in them.
  bool get turns => _adult && config.letterInWordShare > 0;

  final Map<String, double> _costs = {};
  final Map<String, List<LearningItem>> _ordered = {};

  /// Short words first, and sooner those the learner understands on hearing
  /// them, which count as two letters shorter; each session moves them a
  /// little. (A fixed planner takes the words as they are listed.)
  double cost(LearningItem w) => p.reader == null
      ? w.order.toDouble()
      : _costs.putIfAbsent(
          w.stateKey,
          () =>
              w.order + _tooShort(w) -
              (p._pace.begun(w) ? 100000 : 0) -
              200000 * (w.familiarity >= 0.6 ? w.familiarity : 0) +
              100000 * config.wordOrderNudge * (stableCardId('${p.sessionId}|${w.stateKey}') % 1009) / 1009,
        );

  /// For who writes the alphabet: words of about the length that suits the
  /// language first, shorter ones with the longer.
  double _tooShort(LearningItem w) {
    final n = w.components.length, first = (p._near.writes(w.script) ? p._near.of(w.script).firstLength : 2.0) + p._pace.longer(w.script);
    return n >= first ? 0 : 150000 * (first - n);
  }

  List<LearningItem> ordered(String script) => _ordered.putIfAbsent(
      script, () => [...?p._words[script]]..sort((a, b) => cost(a).compareTo(cost(b))));

  /// More words of [script] to choose from; those already there stay.
  void add(String script, Iterable<LearningItem> words) {
    final list = p._words[script] ??= [];
    for (final w in words) {
      if (!w.isWord || p._items.containsKey(w.id)) continue;
      list.add(p._items[w.id] = w);
    }
    list.sort((a, b) => a.order.compareTo(b.order));
    p._difficulty.addAll(difficultyPriors(p._byScript[script] ?? const [], list));
    _ordered.remove(script);
    _spelled = null;
  }

  /// Times [key] came today, or in this session.
  int today(String key) => math.max(p._askedToday(key), p._issuedKeys.where((k) => k == key).length);

  /// The words of each spelling: two languages may write one the same.
  Map<String, List<String>>? _spelled;

  /// Times [w] came today in another language, where it is written the same.
  int elsewhere(LearningItem w) {
    if (!turns || p._words.length < 2 || w.text == null) return 0;
    final by = _spelled ??= () {
      final m = <String, List<String>>{};
      for (final l in p._words.values) {
        for (final i in l) {
          if (i.text != null) (m[i.text!] ??= []).add(i.stateKey);
        }
      }
      return m;
    }();
    return by[w.text]!.fold(0, (n, k) => k == w.stateKey ? n : n + today(k));
  }

  /// Written today, with help or without: the next time teaches more tomorrow.
  bool rests(ItemState st) {
    final last = st.recent.lastOrNull;
    return turns && last != null && last.legible &&
        calendarDay(last.at) == calendarDay(p._now());
  }

  /// A word copied once is asked from memory next: its letters are practised
  /// by themselves, and rungs of one word are the same word again.
  bool skipsRungs(LearningItem w, AttemptOutcome o, ItemState st) =>
      turns && w.isWord && o.legible && o.level != Assistance.recall &&
      o.level != Assistance.demo && st.state == MasteryState.learning && !p.silentScripts.contains(w.script);

  int? _shownAt;

  void issued(Card card) {
    if (card.isWord && card.assistance.index < Assistance.recall.index &&
        !p._items[card.itemId]!.components.every(p._spells)) {
      _shownAt = p._issued.length;
    }
  }

  bool _writtenOnce(String key) {
    final of = p._letterByKey[key]?.madeOf ?? const <String>[];
    return of.isNotEmpty ? of.every(_writtenOnce) : p._state(key)?.recent.any((r) => r.legible) ?? false;
  }

  /// Short words with exactly one letter not known yet, begun or among the
  /// next ones, to write with the model in sight: for who can write hardly any
  /// word so far.
  Iterable<_Cand> shown(String script) sync* {
    if (!_adult || config.shownWordsUnder == 0) return;
    final at = _shownAt;
    if (at != null && p._issued.length - at < config.shownWordEvery && p.focus.mode != PracticeMode.words) return;
    final begun = <String>{}, next = <String>{};
    var known = 0;
    for (final i in p._byScript[script] ?? const <LearningItem>[]) {
      final key = i.stateKey;
      if (p._knows(key)) {
        known++;
      } else if (p.isSetAside(key) || p.isStubborn(key)) {
        continue;
      } else if (p._has(key) || p._introduced.contains(key)) {
        begun.add(key);
      } else if (next.length < 5 && !i.unfamiliar) {
        next.add(key);
      }
    }
    if (known < 2) {
      // The very first word: of letters begun, all of them in sight.
      if (!p._near.on(script) || p._near.of(script).script == 0) return;
      for (final w in ordered(script)) {
        if (w.components.length > 3 || p._has(w.stateKey) || p._issuedKeys.contains(w.stateKey)) continue;
        if (!w.components.every((k) => p._spells(k) || _writtenOnce(k))) continue;
        yield _Cand(w, _Kind.word, p._wordStart(w).level == Assistance.trace ? Assistance.trace : Assistance.copy, CardPurpose.word);
        return;
      }
      return;
    }
    for (final reach in [begun, next]) {
      var n = 0;
      for (final w in ordered(script)) {
        if (n == 2) return;
        if (w.components.length > config.shownWordMaxLetters || p._has(w.stateKey) || p._issuedKeys.contains(w.stateKey) || elsewhere(w) > 0) continue;
        final missing = {for (final k in w.components) if (!p._spells(k)) k};
        if (missing.length != 1 || !reach.contains(missing.single)) continue;
        n++;
        final start = p._wordStart(w).level;
        yield _Cand(w, _Kind.word, start == Assistance.trace ? start : Assistance.copy, CardPurpose.word);
      }
    }
  }

  /// A word that holds the letter of [c] in its place: first one never asked,
  /// then the one asked longest ago, none of today. Null where the letter is
  /// better asked alone: not met yet, missed, or no such word.
  _Cand? holding(_Cand c) {
    final key = c.item.stateKey;
    if (!_adult || p.focus.mode != PracticeMode.mix || c.item.isWord || c.assistance != Assistance.recall ||
        c.kind != _Kind.learning && c.kind != _Kind.extra && !(c.kind == _Kind.review && p._near.writes(c.item.script)) ||
        !p._knows(key) && !p._near.seen(key) ||
        p._askAlone.contains(key) || p._rechecks.containsKey(key) || p.isStubborn(key) ||
        p._wordCards >= (p._near.writes(c.item.script) ? 1 : config.letterInWordShare + p._near.of(c.item.script).moreWords) * (p._issued.length + 1)) {
      return null;
    }
    _Cand? best;
    var top = double.infinity;
    for (final w in ordered(c.item.script)) {
      if (!w.components.contains(key) || !w.components.every(p._spells)) continue;
      final id = w.stateKey;
      if (p.isSetAside(id) || p._wordRests(id) || p._held(id) || p._rechecks.containsKey(id) || today(id) > 0) continue;
      final st = p._state(id);
      final due = st != null && st.isDue(p._now());
      if (!due && elsewhere(w) > 0) continue;
      final level = st == null
          ? p._wordStart(w).level
          : st.state.isAcquiredOrBetter
          ? st.level
          : st.progress.levelForSession(p.sessionId);
      // Only what is written from memory says something about the letter.
      if (level != Assistance.recall) continue;
      // In days: a word never asked, or due, comes before any other.
      final last = st?.recent.lastOrNull?.at;
      final score = st == null || due ? -1.0 : 1000.0 - (last == null ? 0 : p._now().difference(last).inDays);
      if (score >= top) continue;
      top = score;
      best = _Cand(w, due ? _Kind.review : _Kind.word, level, due ? CardPurpose.review : CardPurpose.word);
      if (score < 0) break;
    }
    return best;
  }

  /// How well [w], holding [due] letters due now, serves to review them: the
  /// most of them first, then a word not met yet, then a short one; those of
  /// today come after the others.
  double reviews(LearningItem w, int due, ItemState? st) => !turns
      ? 10.0 * due - w.components.length + (st == null ? 0 : 1)
      : 10.0 * due - w.components.length + (st == null || p._pace.begun(w) ? p._pace.newWordFor(w.script) : 0) - 12 * (today(w.stateKey) + elsewhere(w));
}
