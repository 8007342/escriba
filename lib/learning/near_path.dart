part of 'session_planner.dart';

/// The pace by distance (r4-pace): what of a script the learner has already
/// from the languages they understand. Nothing here decides what is due, and
/// nothing is stored. Without a [Nearness] for a script all of it is off.
class _NearPath {
  _NearPath(this.p, Map<String, Nearness> given)
    : near = p.config.accelerates(p.profile) ? given : const {};

  final SessionPlanner p;
  final Map<String, Nearness> near;

  bool on(String script) => near.containsKey(script);
  Nearness of(String script) => near[script] ?? Nearness.none;

  /// The learner writes the letters of [script]: surely, or words from memory
  /// have shown it. And nothing has shown otherwise since.
  bool writes(String script) {
    final n = of(script), r = p._prof[script];
    if (!n.sameScript || (r?.dropped.length ?? 0) >= 2) return false;
    return n.writes || r?.placedAt != null && (r!.placedLevel ?? -1) >= p._familiarGroups(script).length;
  }

  /// A script in letters the learner surely writes needs no placement.
  void settle() {
    for (final s in p.targets) {
      final r = p._prof[s];
      if (r == null || !of(s).writes || r.placedAt != null) continue;
      p._prof[s] = r.copyWith(
        theta: math.max(r.theta, Elo.priorFluent),
        placedAt: p._now(),
        placedLevel: p._familiarGroups(s).length,
        silent: false,
      );
      p._profChanged.add(s);
    }
  }

  /// A letter that needs to be seen once, and then stands in words: one the
  /// own alphabet lacks, one the learner knows from another script, or a known
  /// one with a mark.
  bool brief(LearningItem i) {
    if (!on(i.script) || i.isWord) return false;
    return of(i.script).sameScript && i.unfamiliar ||
        i.lookalike == Lookalike.trueFriend ||
        i.accentOf != null && p._knows(i.accentOf!);
  }

  /// [key] was shown once like that, and has not been missed since.
  bool seen(String key) {
    final i = p._letterByKey[key], st = p._state(key);
    return i != null && st != null && st.state == MasteryState.learning && !st.met &&
        brief(i) && !p._askAlone.contains(key) && p._missesOf(key) == 0 &&
        st.recent.any((r) => r.legible && r.level != Assistance.demo);
  }

  /// Written for years: the letter needs no card before it stands in a word.
  bool takenForKnown(String key) {
    final i = p._letterByKey[key];
    return i != null && writes(i.script) && !p._askAlone.contains(key) && p._presumes(i);
  }

  /// A letter written for years teaches nothing alone while it is not due.
  bool tooEasy(LearningItem i) => !i.isWord && !i.unfamiliar && p.focus.mode == PracticeMode.mix && writes(i.script);

  /// A word nearly the same in a language the learner writes (taxi, foto):
  /// right at once from memory, it is known; spaced repetition goes on from
  /// there as for any other.
  bool halfKnown(LearningItem w) => w.familiarity >= config.sameWordFrom && writes(w.script) && p._wordStart(w).level == Assistance.recall;

  int _blanks = 0;

  /// Another word did not come at all. Whether that is enough to doubt the
  /// letters.
  bool blank() => ++_blanks >= 3;

  /// When the last new letter of a script came (cards issued).
  final Map<String, int> _newAt = {};
  void issued(Card card) {
    if (card.isNew && !card.isWord) _newAt[card.script] = p._issued.length;
    if (card.purpose == CardPurpose.probeFirst && !card.isWord) _aloneAt = p._issued.length;
  }

  int _aloneAt = 0;

  /// A letter no word asks for (k in Spanish) is asked alone now and then.
  bool get mayAskAlone => p._issued.length - _aloneAt >= config.rareLetterEvery;

  PacingConfig get config => p.config;

  /// Whether the new item [i] may come now.
  bool mayBegin(LearningItem i) {
    if (!on(i.script)) return true;
    if (writes(i.script) && p._issued.length - (_newAt[i.script] ?? -3) < config.passingLetterEvery) return false;
    if (i.lookalike == Lookalike.falseFriend && _falseFriends(i.script) >= config.falseFriendsAtOnce) return false;
    return !inWords(i);
  }

  int _falseFriends(String script) => (p._byScript[script] ?? const <LearningItem>[]).where((i) {
        if (i.lookalike != Lookalike.falseFriend || p.isSetAside(i.stateKey) || p.isStubborn(i.stateKey)) return false;
        final st = p._state(i.stateKey);
        return st == null ? p._introduced.contains(i.stateKey) : st.state == MasteryState.learning && !st.met;
      }).length;

  final Map<String, Set<String>> _held = {};

  /// A Korean block made of known letters that a word holds: it is learned
  /// there.
  bool inWords(LearningItem i) =>
      i.madeOf.isNotEmpty && on(i.script) && p.focus.mode == PracticeMode.mix &&
      !p._askAlone.contains(i.stateKey) && i.madeOf.every(p._knows) &&
      (_held[i.script] ??= {for (final w in p._words[i.script] ?? const <LearningItem>[]) ...w.components}).contains(i.stateKey);

  /// The share of word cards while there are letters to meet.
  double meeting(String script) => writes(script) ? config.wordShareWriting : config.wordShareMeeting + of(script).moreWords;

  /// How much each letter of [among] does for the first words: while hardly
  /// any can be written, 1 for the one that completes a short word, less the
  /// more are missing. A block counts by its letters.
  Map<String, double> opensFirstWords(String script, Set<String> among) {
    if (!on(script) || writes(script)) return const {};
    final out = <String, double>{};
    var can = 0;
    for (final w in p._words[script] ?? const <LearningItem>[]) {
      if (w.components.length > 4) continue;
      final parts = {
        for (final k in w.components)
          if (p._letterByKey[k]?.madeOf case final of? when of.isNotEmpty) ...of else k,
      };
      final missing = {for (final k in parts) if (!p._knows(k) && !p._has(k) && !p._introduced.contains(k)) k};
      if (missing.isEmpty) {
        if (++can >= config.firstWords) return const {};
        continue;
      }
      if (missing.length > 3) continue;
      for (final k in missing.where(among.contains)) {
        out[k] = math.max(out[k] ?? 0, 1 / missing.length);
      }
    }
    return out;
  }
}
