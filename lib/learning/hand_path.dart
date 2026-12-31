part of 'session_planner.dart';

/// How much a letter's shape in the second hand differs from the first.
enum HandShape {
  /// One shape to the eye: a single legible recall places it.
  same,

  /// Close.
  near,

  /// Another shape altogether.
  fresh,
}

/// Which of a script's two hands the cards show. Either is right on any card.
enum HandChoice {
  /// The one the learner writes in.
  auto,
  first,
  second,
}

/// A second hand of a script (cursive next to block or print), as the
/// planner sees it.
class HandSpec {
  const HandSpec({required this.id, required this.shapes, this.choice = HandChoice.auto, this.startsSecond});

  /// The hand's id (`cyrl-cursive`), also the style key of its attempts.
  final String id;

  /// The letters written in this hand, by first-hand state key.
  final Map<String, HandShape> shapes;

  final HandChoice choice;

  /// With [HandChoice.auto]: the hand the model was in last (null: not
  /// known, so it is read from the letters written last).
  final bool? startsSecond;

  /// Where the state of the letter [baseKey] in this hand is stored.
  String keyOf(String baseKey) => '$baseKey@$id';
}

/// Whether [key] is the state of a letter in a second hand.
bool isHandKey(String key) => key.contains('@');

/// The letter behind [key], in whichever hand.
String baseKeyOf(String key) => key.split('@').first;

/// The better of two states of one letter, one per hand; [here] when neither is.
ItemState betterHand(ItemState here, ItemState there) {
  int rank(ItemState s) => 100 * s.state.index + (s.met ? 50 : 0) + s.level.index;
  return rank(there) > rank(here) ? there : here;
}

/// [states] with every letter counted by the better of its hands, for
/// whatever asks "does the learner know this letter".
Map<String, ItemState> byBetterHand(Map<String, ItemState> states) {
  if (!states.keys.any(isHandKey)) return states;
  final out = {for (final e in states.entries) if (!isHandKey(e.key)) e.key: e.value};
  for (final e in states.entries.where((e) => isHandKey(e.key))) {
    out.update(baseKeyOf(e.key), (s) => betterHand(s, e.value), ifAbsent: () => e.value);
  }
  return out;
}

/// The two hands of the scripts that have two (either-hand spec).
///
/// The planner asks for letters and words; this says in which hand the model
/// is shown, keeps the record of the hand written, and, once the learner has
/// changed hands, teaches the letters they know only in the other one.
class _Hands {
  _Hands(this.p, Map<String, HandSpec> hands) : hands = {} {
    hands.forEach(add);
  }

  /// A second hand of [script] that can be written from now on.
  void add(String script, HandSpec spec) {
    hands[script] = spec;
    choices[script] = spec.choice;
    for (final k in spec.shapes.keys) {
      _second[k] = spec.keyOf(k);
      final scripts = _scriptsOf[k] ??= [];
      if (!scripts.contains(script)) scripts.add(script);
    }
    model[script] = switch (spec.choice) {
      HandChoice.first => false,
      HandChoice.second => true,
      HandChoice.auto => spec.startsSecond ?? _wroteSecond(spec),
    };
  }

  final SessionPlanner p;
  final Map<String, HandSpec> hands;
  final Map<String, HandChoice> choices = {};

  /// Whether the model of a script is in its second hand now.
  final Map<String, bool> model = {};
  final Map<String, String> _second = {};
  final Map<String, List<String>> _scriptsOf = {};
  final Map<String, int> _otherInARow = {};
  final Map<String, int> _taught = {};
  int _reading = 0;

  /// The hand of the last three letters written, by majority.
  bool _wroteSecond(HandSpec spec) {
    final last = <(DateTime, bool)>[
      for (final k in spec.shapes.keys) ...[
        if (p._states[k]?.recent.lastOrNull case final r?) (r.at, false),
        if (p._states[spec.keyOf(k)]?.recent.lastOrNull case final r?) (r.at, true),
      ],
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return last.take(3).where((e) => e.$2).length >= 2;
  }

  /// The learner's choice on the hand tag or the Alphabets page.
  void choose(String script, HandChoice choice) {
    if (!hands.containsKey(script) || choices[script] == choice) return;
    choices[script] = choice;
    _otherInARow.remove(script);
    if (choice != HandChoice.auto) model[script] = choice == HandChoice.second;
  }

  // ------------------------------------------------------------ states

  /// The state of [key] that counts: the one in the hand shown once the
  /// letter is acquired there, else the better of the two.
  ItemState? state(String key) {
    final first = p._states[key];
    final other = _second[key];
    if (other == null) return first;
    final second = p._states[other];
    if (second == null || first == null) return second ?? first;
    final inSecond = _scriptsOf[key]!.any((s) => model[s]!);
    final (here, there) = inSecond ? (second, first) : (first, second);
    return here.state.isAcquiredOrBetter ? here : betterHand(here, there);
  }

  /// The hand an answer to [card] was written in (null: the first).
  String? written(Card? card, AttemptOutcome o) => card == null
      ? null
      : !o.inOtherHand
      ? card.hand
      : card.hand == null
      ? hands[card.script]?.id
      : null;

  /// Where [item], written in [hand], is recorded.
  String keyIn(LearningItem item, String? hand) {
    final spec = hands[item.script];
    return hand == null || spec == null || item.isWord || !spec.shapes.containsKey(item.stateKey)
        ? item.stateKey
        : spec.keyOf(item.stateKey);
  }

  bool _same(LearningItem item) => hands[item.script]?.shapes[item.stateKey] == HandShape.same;

  /// How a letter begun in one hand starts in the other, where it is written
  /// for the first time: from memory when that is what was asked.
  ItemState? begun(LearningItem item, String own, Assistance level) {
    if (item.isWord || state(item.stateKey) == null) return null;
    return ItemState(
      key: own,
      progress: level == Assistance.recall
          ? MasteryProgress.probeFirst(fallback: Assistance.copy)
          : MasteryProgress(level: level == Assistance.demo ? Assistance.trace : level),
    );
  }

  /// Known in the other hand and one shape in both: one recall is enough.
  bool places(LearningItem item, String own, AttemptOutcome o) =>
      o.legible &&
      o.level == Assistance.recall &&
      o.scheduled &&
      !item.isWord &&
      p._states[own] == null &&
      _same(item) &&
      (state(item.stateKey)?.state.isAcquiredOrBetter ?? false);

  /// Written from memory in one hand, a letter due in the other one need not
  /// be asked again now.
  void refreshOther(LearningItem item, String own, DateTime at) {
    for (final key in [item.stateKey, ?_second[item.stateKey]]) {
      if (key != own) credit(key, at);
    }
  }

  // ------------------------------------------------------------ the model

  static final _marks = RegExp(r'\p{M}', unicode: true);

  /// Whether every letter of [item] has a shape in the second hand.
  bool writable(LearningItem item) {
    final spec = hands[item.script];
    if (spec == null) return false;
    if (!item.isWord) return spec.shapes.containsKey(item.stateKey);
    return !_marks.hasMatch(item.text ?? '') && item.components.every(spec.shapes.containsKey);
  }

  /// [card] with its model in the hand of its script.
  Card shown(Card card) {
    if (card.hand != null || card.reads != null || !(model[card.script] ?? false)) return card;
    final item = p._items[card.itemId]!;
    return writable(item) ? card.inHand(hands[card.script]!.id) : card;
  }

  /// Follows the hand the learner writes in: after some answers in a row in
  /// the other one the next cards show it.
  void answered(Card card, LearningItem item, AttemptOutcome o) {
    final script = card.script;
    if (!o.legible || !hands.containsKey(script)) return;
    // A shape both hands share tells nothing.
    final shapes = hands[script]!.shapes;
    final letters = item.isWord ? item.components : [item.stateKey];
    if (!o.inOtherHand && letters.every((k) => shapes[k] == HandShape.same)) return;
    if (!o.inOtherHand) {
      _otherInARow.remove(script);
      return;
    }
    final n = _otherInARow[script] = (_otherInARow[script] ?? 0) + 1;
    if (n < p.config.handFollowsAfter || choices[script] != HandChoice.auto) return;
    _otherInARow.remove(script);
    model[script] = card.hand == null;
  }

  // ------------------------------------------------------------ teaching

  Card? next() {
    final mode = p.focus.mode;
    if (mode == PracticeMode.review) return null;
    for (final script in p._activeScripts) {
      if (!hands.containsKey(script) || !p._scriptAllowed(script)) continue;
      final card = (mode.admitsLetters ? _teach(script) : null) ?? (mode.admitsWords ? _read(script) : null);
      if (card != null) return card;
    }
    return null;
  }

  /// A letter known in one hand only, in the hand the learner has changed to:
  /// what looks alike first. At most one card in three.
  Card? _teach(String script) {
    final spec = hands[script]!;
    final second = model[script]!;
    if (!second && choices[script] != HandChoice.first) return null;
    if (p._issued.reversed.take(2).any((c) => c.teaches)) return null;
    LearningItem? learning, fresh;
    var active = 0;
    for (final shape in HandShape.values) {
      for (final item in p._byScript[script] ?? const <LearningItem>[]) {
        final base = item.stateKey;
        if (spec.shapes[base] != shape || p.isSetAside(base)) continue;
        final here = p._states[second ? spec.keyOf(base) : base], there = p._states[second ? base : spec.keyOf(base)];
        if (!(there?.state.isAcquiredOrBetter ?? false) || (here?.state.isAcquiredOrBetter ?? false)) continue;
        if (here != null) active++;
        if (p._cardsSince(base) < p.config.metGap) continue;
        if (here == null) {
          fresh ??= item;
        } else if (learning == null || p._cardsSince(base) > p._cardsSince(learning.stateKey)) {
          learning = item;
        }
      }
    }
    if (learning == null && (active >= p.config.handLearning(p.profile) || (_taught[script] ?? 0) >= p.config.handNewItems(p.profile))) {
      return null;
    }
    final item = learning ?? fresh;
    if (item == null) return null;
    final here = p._states[second ? spec.keyOf(item.stateKey) : item.stateKey];
    return Card(
      itemId: item.id,
      script: item.script,
      assistance: here == null
          ? (spec.shapes[item.stateKey] == HandShape.fresh ? Assistance.copy : Assistance.recall)
          : here.progress.levelForSession(p.sessionId),
      isNew: false,
      isReview: false,
      hand: second ? spec.id : null,
      teaches: true,
    );
  }

  /// A word drawn in the second hand, to be read and written in the first,
  /// for who writes the first and has met some letters of the second.
  Card? _read(String script) {
    final spec = hands[script]!;
    if (model[script]! || _reading * p.config.handReadingEvery > p._wordCards) return null;
    final met = {
      for (final k in spec.shapes.keys)
        if (p._states[spec.keyOf(k)] case final st? when st.recent.isNotEmpty || st.state.isAcquiredOrBetter) k,
    };
    if (met.length < p.config.handReadingAfter) return null;
    final now = p._now();
    final facet = 'reading@${spec.id}';
    LearningItem? pick;
    for (final w in p._words[script] ?? const <LearningItem>[]) {
      if (!writable(w) || p.isSetAside(w.stateKey) || p._cardsSince(w.stateKey) < p.config.recheckGap) continue;
      if (!w.components.every((k) => met.contains(k) && (state(k)?.state.isAcquiredOrBetter ?? false))) continue;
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

  /// Takes back what [issued] counted.
  void released(Card card) => _count(card, -1);
  void issued(Card card) => _count(card, 1);

  void _count(Card card, int by) {
    if (card.reads != null) _reading += by;
    if (card.teaches && p._states[keyIn(p._items[card.itemId]!, card.hand)] == null) {
      _taught[card.script] = (_taught[card.script] ?? 0) + by;
    }
  }

  // ------------------------------------------------------------ reading

  /// The answer to a word read in the second hand.
  ItemState read(Card card, LearningItem w, AttemptOutcome o, AttemptRecord record) {
    final key = w.stateKey;
    final st = p._states[key] ?? ItemState(key: key, progress: p._wordStart(w));
    if (!o.legible) {
      // Read wrongly or written badly: nobody can tell, so nothing is held
      // against reading.
      if (o.level != Assistance.demo) p._failed(key);
      return st;
    }
    p._failRun.remove(key);
    if (o.level != Assistance.recall) return st;
    final updated = st.withFacetReview('reading@${card.reads}', record, p._scheduler);
    _store(updated);
    for (final k in w.components.toSet()) {
      credit(state(k)?.key ?? k, o.at);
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
  void credit(String key, DateTime at) {
    final st = p._states[key];
    if (st == null) return;
    final credited = st.softCredit(at, p._scheduler);
    if (!identical(credited, st)) _store(credited);
  }

  void _store(ItemState st) {
    p._states[st.key] = st;
    p._changed.add(st.key);
  }
}
