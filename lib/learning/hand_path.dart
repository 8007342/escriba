part of 'session_planner.dart';

/// How much a letter's shape in the second hand differs from the first.
enum HandShape {
  /// One shape to the eye: a single legible recall places it.
  same,

  /// Close: asked from memory first, taught only when that fails.
  near,

  /// Another shape altogether: shown beside the known one, then the ladder.
  fresh,
}

/// A second hand of a script (cursive next to block or print), as the
/// planner sees it.
class HandSpec {
  const HandSpec({required this.id, required this.joined, required this.shapes, this.wordsHere = true});

  /// The hand's id (`cyrl-cursive`), also the style key of its attempts.
  final String id;

  /// Whether its letters join: a word is then traced and copied first.
  final bool joined;

  /// The letters written in this hand, by first-hand state key.
  final Map<String, HandShape> shapes;

  /// Whether words are mostly asked in this hand (else mostly in the first).
  final bool wordsHere;

  /// Where the state of the letter [baseKey] in this hand is stored.
  String keyOf(String baseKey) => '$baseKey@$id';
}

/// Whether [key] belongs to a second hand. The first hand's rules never look
/// at such a state.
bool isHandKey(String key) => key.contains('@');

/// The second hands of a session (writing-hands spec).
///
/// It has its own letters, limits and accuracy window, and only ever asks for
/// a turn between the first hand's cards: nothing here can hold up a letter
/// of the first hand.
class _HandPath {
  _HandPath(this.p, this.hands)
    : _knownAtStart = {
        for (final e in p._states.entries)
          if (e.value.state.isAcquiredOrBetter) e.key,
      };

  final SessionPlanner p;
  final Map<String, HandSpec> hands;
  final Set<String> _knownAtStart;
  final List<bool> _recalls = [];
  final Map<String, int> _introduced = {}, _probed = {}, _wordTurns = {}, _wordSeen = {};
  int _reading = 0;

  bool _acquired(String key) => p._states[key]?.state.isAcquiredOrBetter ?? false;

  /// Every letter of the first hand is acquired.
  bool _firstDone(String script) => (p._byScript[script] ?? const <LearningItem>[]).every((i) => _acquired(i.stateKey));

  /// The second hand opens once the first one stands on its own feet.
  bool isOpen(String script) {
    final spec = hands[script];
    if (spec == null) return false;
    if (spec.shapes.keys.any((k) => p._states.containsKey(spec.keyOf(k)))) return true;
    if (p.profile == LearnerProfile.child) return _firstDone(script);
    final first = p._groups[script]?.firstOrNull ?? const <LearningItem>[];
    return p.acquiredCount(script) >= p.config.handOpensAfter &&
        first.where((i) => _acquired(i.stateKey)).length >= first.length * p.config.wordsUnlockAcquiredShare;
  }

  /// Whether the last cards leave room for one more in a second hand.
  bool _room(String script) {
    final max = _firstDone(script) ? p.config.handShareAfter : p.config.handShare(p.profile);
    final last = p._issued.reversed.take(9);
    return last.where((c) => c.hand != null || c.reads != null).length + 1 <= max * 10;
  }

  /// Cards since this letter was asked for in any hand.
  int _since(String baseKey, HandSpec spec) =>
      math.min(p._cardsSince(baseKey), p._cardsSince(spec.keyOf(baseKey)));

  /// Known before today, or placed: two new shapes for one sound do not
  /// start on the same day.
  bool _ready(String baseKey) =>
      _acquired(baseKey) &&
      (_knownAtStart.contains(baseKey) || (p._states[baseKey]?.progress.placed ?? false));

  Card? next() {
    for (final script in p._activeScripts) {
      if (!hands.containsKey(script) || !p._scriptAllowed(script) || !isOpen(script) || !_room(script)) continue;
      final mode = p.focus.mode;
      final review = mode == PracticeMode.review;
      final card = (mode.admitsLetters ? _letter(script, hands[script]!, reviewsOnly: review) : null) ??
          (mode.admitsWords && !review ? _read(script, hands[script]!) : null);
      if (card != null) return card;
    }
    return null;
  }

  Card? _letter(String script, HandSpec spec, {bool reviewsOnly = false}) {
    final now = p._now();
    LearningItem? due, learning, fresh;
    var active = 0;
    for (final item in p._byScript[script] ?? const <LearningItem>[]) {
      final shape = spec.shapes[item.stateKey];
      if (shape == null) continue;
      final key = spec.keyOf(item.stateKey);
      final st = p._states[key];
      final spaced = _since(item.stateKey, spec) >= p.config.handGap;
      if (st != null && st.state.isAcquiredOrBetter) {
        if (st.isDue(now) && spaced && !p.isSetAside(key) && (due == null || st.due!.isBefore(p._states[spec.keyOf(due.stateKey)]!.due!))) {
          due = item;
        }
      } else if (st != null && st.recent.isNotEmpty) {
        if (p.isSetAside(key)) continue;
        active++;
        if (spaced && (learning == null || p._cardsSince(key) > p._cardsSince(spec.keyOf(learning.stateKey)))) learning = item;
      } else if (fresh == null && spaced && !p.isSetAside(key) && _ready(item.stateKey) && _hasPlace(script, shape)) {
        fresh = item;
      }
    }
    if (due != null) return _card(due, spec, p._states[spec.keyOf(due.stateKey)]!.level, CardPurpose.review);
    if (reviewsOnly) return null;
    if (learning != null) {
      final st = p._states[spec.keyOf(learning.stateKey)]!;
      return _card(learning, spec, st.progress.levelForSession(p.sessionId), CardPurpose.ladder);
    }
    if (fresh == null || active >= p.config.handLearning(p.profile) || _struggling) return null;
    return spec.shapes[fresh.stateKey] == HandShape.fresh
        ? _card(fresh, spec, Assistance.trace, CardPurpose.ladder, isNew: true)
        : _card(fresh, spec, Assistance.recall, CardPurpose.probeFirst, isNew: true);
  }

  bool _hasPlace(String script, HandShape shape) => shape == HandShape.same
      ? (_probed[script] ?? 0) < p.config.handProbes(p.profile)
      : (_introduced[script] ?? 0) < p.config.handNewItems(p.profile);

  /// Most recent recalls in second hands failed: go on with the letters
  /// begun, but open no more.
  bool get _struggling =>
      _recalls.length >= p.config.minAttemptsForStopNew &&
      _recalls.where((ok) => ok).length < _recalls.length * p.config.stopNewBelowAccuracy;

  Card _card(LearningItem item, HandSpec spec, Assistance level, CardPurpose purpose, {bool isNew = false}) => Card(
    itemId: item.id,
    script: item.script,
    assistance: level,
    isNew: isNew,
    isReview: purpose == CardPurpose.review,
    purpose: purpose,
    hand: spec.id,
  );

  // ---------------------------------------------------------------- words

  bool _writable(LearningItem w) => w.text != null && !_marks.hasMatch(w.text!);
  static final _marks = RegExp(r'\p{M}', unicode: true);

  /// A word drawn in the second hand, to be written in the first.
  Card? _read(String script, HandSpec spec) {
    if (_reading * p.config.handReadingEvery > p._wordCards) return null;
    final met = {
      for (final k in spec.shapes.keys)
        if (p._states[spec.keyOf(k)]?.recent.isNotEmpty ?? false) k
        else if (_acquired(spec.keyOf(k))) k,
    };
    if (met.length < p.config.handReadingAfter) return null;
    final now = p._now();
    final facet = 'reading@${spec.id}';
    LearningItem? pick;
    for (final w in p._words[script] ?? const <LearningItem>[]) {
      if (!_writable(w) || p.isSetAside(w.stateKey) || p._cardsSince(w.stateKey) < p.config.handGap) continue;
      if (!w.components.every((k) => met.contains(k) && _acquired(k))) continue;
      final st = p._states[w.stateKey];
      if (st?.isFacetDue(facet, now) ?? false) {
        pick = w;
        break;
      }
      if (st?.facetCard(facet) == null) pick ??= w;
    }
    if (pick == null) return null;
    return Card(
      itemId: pick.id,
      script: script,
      assistance: Assistance.recall,
      isNew: false,
      isReview: false,
      purpose: CardPurpose.word,
      isWord: true,
      facet: CardFacet.reading,
      reads: spec.id,
    );
  }

  /// [card], a word, in the hand it is asked in: the second one three times
  /// in four once every letter is acquired there (one in four when the
  /// learner prefers the first).
  Card word(Card card, LearningItem w) {
    final spec = hands[card.script];
    if (spec == null || !_writable(w) || !isOpen(card.script)) return card;
    // The share is there for the first hand's new letters; without any left,
    // words follow the learner's choice alone.
    if (!_firstDone(card.script) && !_room(card.script)) return card;
    if (!w.components.every((k) => _acquired(spec.keyOf(k)))) return card;
    final turn = _wordTurns[card.script] = (_wordTurns[card.script] ?? 0) + 1;
    if ((turn % 4 != 0) != spec.wordsHere) return card;
    return card.inHand(spec.id, _wordLevel(spec, w, card.assistance));
  }

  /// The first two times a joined word is asked for it is traced, then copied.
  Assistance _wordLevel(HandSpec spec, LearningItem w, Assistance level) {
    if (!spec.joined || (p._states[w.stateKey]?.facets.containsKey('form@${spec.id}') ?? false)) return level;
    return switch (_wordSeen[w.stateKey] ?? 0) { 0 => Assistance.trace, 1 => Assistance.copy, _ => level };
  }

  // ------------------------------------------------------------ outcomes

  /// Takes back what [issued] counted.
  void released(Card card) => _count(card, -1);
  void issued(Card card) => _count(card, 1);

  void _count(Card card, int by) {
    if (card.reads != null) _reading += by;
    if (!card.isNew || card.isWord) return;
    final shape = hands[card.script]!.shapes[p._items[card.itemId]!.stateKey];
    final count = shape == HandShape.same ? _probed : _introduced;
    count[card.script] = (count[card.script] ?? 0) + by;
  }

  /// A letter written in the second hand: its own state and nothing else.
  ItemState letter(Card card, LearningItem item, AttemptOutcome o, AttemptRecord record) {
    final spec = hands[card.script]!;
    final key = spec.keyOf(item.stateKey);
    final shape = spec.shapes[item.stateKey] ?? HandShape.fresh;
    final first = p._states[key];
    final probe = card.purpose == CardPurpose.probeFirst;
    ItemState updated;
    if (o.legible && o.level == Assistance.recall && (card.purpose == CardPurpose.claim || probe && shape == HandShape.same)) {
      final placed = ItemState.placed(key, o.at,
          score: attemptScore(legible: true, timeRatio: record.timeRatio), scheduler: p._scheduler, config: p.config);
      updated = ItemState(key: key, progress: placed.progress, card: placed.card, recent: [...?first?.recent, record]).following(first);
    } else {
      final prior = first ??
          ItemState(
            key: key,
            progress: probe
                ? MasteryProgress.probeFirst(fallback: Assistance.copy)
                : MasteryProgress(level: card.assistance == Assistance.recall ? Assistance.copy : card.assistance),
          );
      updated = prior.record(record,
          scheduler: p._scheduler, config: p.config, rungSkip: p.effectiveRungSkip, quick: item.isQuick, cruising: p.isCruising);
    }
    _store(updated);
    if (o.level == Assistance.recall || o.level == Assistance.free) {
      _recalls.add(o.legible);
      if (_recalls.length > 10) _recalls.removeAt(0);
      if (o.legible && shape == HandShape.same) _credit(item.stateKey, o.at);
    }
    if (o.legible) {
      p._failRun.remove(key);
    } else {
      p._failed(key);
    }
    return updated;
  }

  /// A word asked in the second hand, or read in it.
  ItemState wordOutcome(Card card, LearningItem w, AttemptOutcome o, AttemptRecord record) {
    final key = w.stateKey;
    final st = p._states[key] ?? ItemState(key: key, progress: p._wordStart(w));
    final spec = hands[card.script]!;
    if (card.hand != null) _wordSeen[key] = (_wordSeen[key] ?? 0) + 1;
    if (!o.legible) {
      // Read wrongly or written badly: nobody can tell, so nothing is held
      // against reading. In the second hand the word itself is not in doubt.
      if (o.level != Assistance.demo) p._failed(key);
      return st;
    }
    p._failRun.remove(key);
    if (o.level != Assistance.recall) return st;
    final facet = card.reads != null ? 'reading@${card.reads}' : 'form@${card.hand}';
    var updated = card.reads != null
        ? st
        : st.record(record, scheduler: p._scheduler, config: p.config, rungSkip: p.effectiveRungSkip, quick: true, schedule: !p._isEarly(st, o), facet: card.facet.name);
    updated = updated.withFacetReview(facet, record, p._scheduler);
    _store(updated);
    for (final k in w.components.toSet()) {
      _credit(card.hand == null ? k : spec.keyOf(k), o.at);
    }
    return updated;
  }

  /// "I can't read it".
  ItemState unread(Card card, LearningItem w, AttemptRecord record) {
    final st = p._states[w.stateKey] ?? ItemState(key: w.stateKey, progress: p._wordStart(w));
    final updated = st.withFacetReview('reading@${card.reads}', record, p._scheduler);
    _store(updated);
    return updated;
  }

  /// Refreshes a due review of [key] without moving its ladder.
  void _credit(String key, DateTime at) {
    final st = p._states[key];
    if (st == null) return;
    final credited = st.softCredit(at, p._scheduler);
    if (!identical(credited, st)) _store(credited);
  }

  /// A same-shape letter written in the first hand is as good as reviewed in
  /// the second.
  void firstHandRecall(LearningItem item, DateTime at) {
    final spec = hands[item.script];
    if (spec?.shapes[item.stateKey] == HandShape.same) _credit(spec!.keyOf(item.stateKey), at);
  }

  void _store(ItemState st) {
    p._states[st.key] = st;
    p._changed.add(st.key);
  }
}
