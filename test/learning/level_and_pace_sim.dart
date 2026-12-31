// Level and pace: SIMULATED learners on the real decks.
//
// Research harness for docs/research/level-and-pace/ and the OpenSpec change
// find-your-level. Nobody here is a real person: each learner is a small
// probabilistic model (what they know beforehand, how fast an assisted card
// turns into memory, how quick and how clean their writing is, how often the
// grader wrongly refuses a good answer). The numbers compare planner rules
// with each other; they say nothing about how long a real person needs.
//
// The tables are printed by level_and_pace_tables_test.dart and
// level_and_pace_reader_test.dart; level_and_pace_sim_test.dart and the latter
// hold the numbers the app must reach. Files of their own run side by side.
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart' show Clock, baseline, testScheduler;

/// A simulated learner.
class Learner {
  const Learner(
    this.name, {
    this.known = 0,
    this.patchy = false,
    required this.learnRate,
    required this.speed,
    required this.shape,
    required this.slip,
    required this.overnight,
    this.report,
  });

  final String name;

  /// Share of each script's letters known before the first card: the first
  /// ones in teaching order, or with [patchy] two of every three all along.
  final double known;
  final bool patchy;

  /// Chance that one assisted card (trace, copy, cover-write-compare) of an
  /// unknown letter makes it recallable; chances accumulate.
  final double learnRate;

  /// Writing time as a multiple of the expected time, for known items.
  final double speed;
  final double shape;

  /// Chance that a known item is graded illegible (slips and the grader's
  /// false negatives together).
  final double slip;

  /// Chance that a letter learned today is still recallable tomorrow.
  final double overnight;

  /// What the learner would answer if asked (the app asks nobody today).
  final SelfReport? report;
}

const learners = [
  Learner('complete beginner', learnRate: 0.40, speed: 1.35, shape: 0.87, slip: 0.07, overnight: 0.88),
  Learner('quick beginner', learnRate: 0.70, speed: 1.0, shape: 0.93, slip: 0.04, overnight: 0.95),
  Learner('slow learner', learnRate: 0.22, speed: 2.0, shape: 0.80, slip: 0.14, overnight: 0.75),
  Learner('half-knower', known: 0.5, learnRate: 0.50, speed: 1.1, shape: 0.90, slip: 0.06, overnight: 0.92, report: SelfReport.little),
  Learner('patchy knower', known: 0.67, patchy: true, learnRate: 0.50, speed: 1.1, shape: 0.90, slip: 0.06, overnight: 0.92, report: SelfReport.little),
  Learner('returning expert', known: 1, learnRate: 0.9, speed: 0.8, shape: 0.94, slip: 0.06, overnight: 1, report: SelfReport.fluent),
];

class Deck {
  Deck(this.script, this.letters, this.words);
  final String script;
  final List<LearningItem> letters;
  final List<LearningItem> words;
}

/// What one run measured. Cards are counted over all scripts practised; the
/// letter milestones are those of the reference script (the first one).
class Result {
  int cards = 0;
  int? firstWord, l10, l20, lAll, placed;
  int wrongCredit = 0;
  int acquiredAt300 = 0, acquiredRefAt300 = 0, introducedAt300 = 0;
  /// The first 300 cards by kind.
  /// Word cards among the first 150 whose word the learner understands from
  /// a language they know.
  int friendlyWords = 0;

  int wordCards = 0, letterReviewCards = 0, probeCards = 0, ladderCards = 0, handCards = 0;

  /// The first ten cards of each day from the second on: how many there
  /// were, how many asked for a letter alone, and the longest run of such
  /// cards a day opened with.
  int openers = 0, openerLetters = 0, openRun = 0;

  /// The longest run of cards without a new letter while some were left.
  int plateau = 0;

  /// Rounds that stopped before their 30 cards.
  int shortRounds = 0;

  /// Answers graded illegible among the first 300 cards.
  int failed = 0;
  final List<int> newPerRound = [];
}

const roundCards = 30;

/// Practises [decks] for up to [maxCards] cards as the app does: rounds of 30
/// cards, [roundsPerDay] a day; a planner lives until the day ends or it
/// finishes (80 cards), then a new one starts from the stored states.
Result run(
  List<Deck> decks,
  Learner who, {
  required int seed,
  PacingConfig config = const PacingConfig(),
  int maxCards = 900,
  int roundsPerDay = 2,
  bool asked = false,
  bool directed = true,
  bool reads = false,
  bool real = false,
  Map<String, HandSpec> hands = const {},
  bool orderJudged = true,
  void Function(int day, Card card, SessionPlanner planner, bool legible)? onCard,
}) {
  // [reads]: the app reads the hand (HandReader) and asks nothing; a hidden
  // model fades in for who does not start writing. [real]: people are less
  // even: times scatter widely, and one letter in six is stubborn.
  final reader = reads ? HandReader() : null;
  final rnd = math.Random(seed);
  final hard = math.Random(seed * 7919);
  final stubborn = <String>{for (final d in decks) for (final i in d.letters) if (hard.nextDouble() < 1 / 6) i.stateKey};
  double gauss() => math.sqrt(-2 * math.log(1 - rnd.nextDouble())) * math.cos(2 * math.pi * rnd.nextDouble());
  final clock = Clock(DateTime(2026, 12, 1, 9));
  final byId = {for (final d in decks) for (final i in [...d.letters, ...d.words]) i.id: i};
  final ref = decks.first;

  // What the learner really knows: 1.0 known, else the chance of a recall.
  final truth = <String, double>{};
  final fresh = <String>{}; // learned today, not slept on yet
  for (final d in decks) {
    final keys = [for (final i in d.letters) if (!i.unfamiliar) i.stateKey];
    for (var k = 0; k < keys.length; k++) {
      final knows = who.patchy ? k % 3 != 2 : k < (keys.length * who.known).round();
      if (knows) {
        truth[keys[k]] = 1;
        final h = hands[d.script];
        if (h != null && (who.known >= 1 || h.shapes[keys[k]] == HandShape.same)) truth[h.keyOf(keys[k])] = 1;
      }
    }
  }
  final knownAtStart = {for (final e in truth.entries) if (e.value >= 1 && !isHandKey(e.key)) e.key};
  final refKeys = {for (final i in ref.letters) if (!i.unfamiliar) i.stateKey};
  final refKnown = knownAtStart.intersection(refKeys);

  var states = <String, ItemState>{};
  var prof = <String, ScriptProficiency>{
    for (final d in decks) d.script: ScriptProficiency.fromReport(d.script, asked ? who.report : SelfReport.never),
  };
  final out = Result();
  final director = directed ? Director() : null;
  SessionPlanner? planner;
  var session = 0;
  SessionPlanner open() => SessionPlanner(
        itemsByScript: {for (final d in decks) d.script: d.letters},
        wordsByScript: {for (final d in decks) d.script: d.words},
        states: states,
        proficiency: prof,
        targets: [for (final d in decks) d.script],
        baseline: baseline,
        config: config,
        now: clock.now,
        sessionId: 's${session++}',
        scheduler: testScheduler(),
        hands: hands,
        squareScripts: const {'hans', 'hant', 'jpan'},
        director: director,
        reader: reader,
      );

  bool acquired(String key) => planner!.states[key]?.state.isAcquiredOrBetter ?? false;
  int acquiredLetters(Iterable<String> keys) => keys.where(acquired).length;

  var round = 0, day = 0, inDay = 0, sinceNew = 0;
  var opening = true;
  bool lettersLeft() => decks.any((d) => d.letters.any((i) => !i.unfamiliar && !planner!.states.containsKey(i.stateKey)));
  while (out.cards < maxCards) {
    planner ??= open();
    planner.startRound(roundCards);
    var introduced0 = planner.introducedCount;
    var inRound = 0;
    while (inRound < roundCards && out.cards < maxCards) {
      var c = planner!.next();
      if (c == null && planner.endedAtLimit) {
        // A long session goes on in a new one, as in the app.
        states = {...planner.states};
        prof = {...planner.proficiency};
        introduced0 -= planner.introducedCount;
        planner = open()..startRound(roundCards - inRound);
        c = planner.next();
      }
      if (c == null) break;
      final item = byId[c.itemId]!;
      final key = c.hand == null || c.isWord ? item.stateKey : '${item.stateKey}@${c.hand}';
      out.cards++;
      inRound++;

      // The card, counted.
      final letterReview = !c.isWord && (c.isReview || c.purpose == CardPurpose.consolidation || c.purpose == CardPurpose.closing);
      if (c.isWord) out.firstWord ??= out.cards;
      if (out.cards <= 300) {
        if (c.hand != null || c.reads != null) out.handCards++;
        if (c.isWord) {
          out.wordCards++;
          if (out.cards <= 150 && item.familiarity >= 0.6) out.friendlyWords++;
        } else if (letterReview) {
          out.letterReviewCards++;
        } else if (c.isProbe) {
          out.probeCards++;
        } else {
          out.ladderCards++;
        }
      }
      inDay++;
      if (day > 0 && inDay <= 10) {
        out.openers++;
        if (!c.isWord) out.openerLetters++;
        if (c.isWord) opening = false;
        if (opening) out.openRun = math.max(out.openRun, inDay);
      }
      if (c.isNew && !c.isWord && c.hand == null) sinceNew = 0;
      if (lettersLeft()) out.plateau = math.max(out.plateau, ++sinceNew);

      // The answer.
      double chance;
      List<bool>? letters;
      if (c.isWord && c.assistance == Assistance.recall) {
        // Each letter on its own: a known one slips now and then (the whole
        // word 1.5 times as often as a letter alone), an unknown one is
        // right by luck one time in twenty.
        final keys = c.reads != null || c.hand != null
            ? [for (final k in item.components) '$k@${c.reads ?? c.hand}']
            : item.components;
        final each = math.pow(1 - 1.5 * who.slip, 1 / keys.length).toDouble();
        letters = [for (final k in keys) rnd.nextDouble() < ((truth[k] ?? 0) >= 1 ? each : 0.05)];
        chance = letters.every((ok) => ok) ? 1 : 0;
      } else if (c.isWord) {
        chance = 1 - who.slip;
      } else {
        final t = truth[key] ?? 0;
        chance = switch (c.assistance) {
          Assistance.recall || Assistance.free => t >= 1 ? 1 - who.slip : (c.isProbe ? 0 : t * (1 - who.slip)),
          Assistance.coverWriteCompare => math.max(t, 0.6) * (1 - who.slip),
          _ => 1 - who.slip,
        };
      }
      // Whoever does not know it waits, and writes over the model.
      final waits = reads && c.assistance == Assistance.recall && c.hand == null && c.reads == null &&
          (c.isWord ? item.components.any((k) => (truth[k] ?? 0) < 1) : rnd.nextDouble() >= (truth[key] ?? 0));
      if (waits) {
        chance = 1 - who.slip;
        letters = null;
      }
      final legible = rnd.nextDouble() < chance;
      final skipped = c.isProbe && !c.isWord && !legible && (truth[key] ?? 0) < 1;
      if (!legible && out.cards <= 300) out.failed++;
      final knows = c.isWord || (truth[key] ?? 0) >= 1;
      final assisted = waits || c.assistance.index < Assistance.recall.index;
      if (!c.isWord && c.assistance != Assistance.demo) {
        final t = truth[key] ?? 0;
        if (t < 1) {
          if (assisted && legible) {
            truth[key] = 1 - (1 - t) * (1 - who.learnRate * (real && stubborn.contains(key) ? 0.25 : 1));
          } else if (!assisted && legible) {
            truth[key] = 1; // a successful recall settles it
            fresh.add(key);
          }
        }
      }
      final novelty = config.noveltyFactor(planner.masteredCount(c.script));
      final ratio = who.speed * (knows ? 1.0 : 1.25) * (real ? math.exp(0.25 * gauss()) : 0.9 + 0.2 * rnd.nextDouble());
      clock.advance(const Duration(seconds: 15));
      planner.recordOutcome(AttemptOutcome(
        itemId: c.itemId,
        script: c.script,
        level: waits ? Assistance.trace : c.assistance,
        legible: legible,
        shapeScore: legible ? (who.shape - 0.04 + 0.08 * rnd.nextDouble()).clamp(0.0, 1.0) : 0.4,
        orderCorrect: c.isWord || !orderJudged ? null : legible && rnd.nextDouble() < (assisted ? 0.92 : 0.85),
        duration: expectedTime(item, baseline, novelty) * ratio,
        at: clock.t,
        initiationLatencyMs: waits ? 3500 : ((knows ? 500 : 1400) * (real ? math.exp(0.5 * gauss()) : 1)).round(),
        letters: letters,
        skipped: skipped,
      ));
      onCard?.call(day, c, planner, legible);

      // Milestones of the reference script.
      final got = acquiredLetters(refKeys);
      if (got >= 10) out.l10 ??= out.cards;
      if (got >= 20) out.l20 ??= out.cards;
      if (got >= refKeys.length) out.lAll ??= out.cards;
      if (refKnown.isNotEmpty && acquiredLetters(refKnown) >= (0.9 * refKnown.length).ceil()) out.placed ??= out.cards;
      if (out.cards == 300) {
        out.acquiredRefAt300 = got;
        out.acquiredAt300 = {for (final d in decks) for (final i in d.letters) i.stateKey}.where(acquired).length;
        out.introducedAt300 = {
          for (final d in decks)
            for (final i in d.letters)
              if ((planner.states[i.stateKey]?.state ?? MasteryState.newItem) != MasteryState.newItem) i.stateKey
        }.length;
      }
    }
    out.newPerRound.add(planner!.introducedCount - introduced0);
    if (inRound < roundCards && out.cards < maxCards) out.shortRounds++;
    round++;
    final dayOver = round % roundsPerDay == 0;
    if (dayOver || planner.isFinished || inRound < roundCards) {
      states = {...planner.states};
      prof = {...planner.proficiency};
      // Wrong credit: acquired in the app, not known to the learner.
      out.wrongCredit = math.max(out.wrongCredit, [
        for (final e in states.entries)
          if (e.value.state.isAcquiredOrBetter && e.value.progress.placed && (truth[e.key] ?? 0) < 1 && !e.key.startsWith('word.')) e.key
      ].length);
      planner = null;
      if (dayOver) {
        clock.advance(const Duration(hours: 23));
        day++;
        inDay = 0;
        opening = true;
        for (final k in fresh) {
          if (rnd.nextDouble() > who.overnight) truth[k] = 0.5;
        }
        fresh.clear();
      }
    }
  }
  return out;
}

int? med(Iterable<int?> xs) {
  final l = [for (final x in xs) x ?? 1 << 20]..sort();
  final m = l[l.length ~/ 2];
  return m >= 1 << 20 ? null : m;
}

String cell(Object? v, [int w = 6]) => (v == null ? '>cap' : '$v').padLeft(w);

/// One row of the table: medians over [seeds] runs.
String row(String label, List<Result> rs) {
  double mean(num Function(Result) f) => rs.map(f).reduce((a, b) => a + b) / rs.length;
  final cards = mean((r) => r.cards);
  final rounds = mean((r) => r.newPerRound.take(10).fold<int>(0, (a, b) => a + b) / math.min(10, r.newPerRound.length));
  final openers = mean((r) => r.openers == 0 ? 0 : r.openerLetters / r.openers);
  String pct(num Function(Result) f) => '${(100 * mean(f) / math.min(300, cards)).round()}%'.padLeft(5);
  return '${label.padRight(34)}'
      '${cell(med(rs.map((r) => r.firstWord)))}${cell(med(rs.map((r) => r.l10)))}${cell(med(rs.map((r) => r.l20)))}'
      '${cell(med(rs.map((r) => r.lAll)))}${cell(med(rs.map((r) => r.placed)))}'
      '${cell(mean((r) => r.wrongCredit).toStringAsFixed(1))}'
      '${cell(mean((r) => r.acquiredRefAt300).toStringAsFixed(1), 7)}${cell(mean((r) => r.acquiredAt300).toStringAsFixed(1), 7)}'
      '${cell(rounds.toStringAsFixed(1), 7)}'
      '${pct((r) => r.wordCards)}${pct((r) => r.letterReviewCards)}${pct((r) => r.ladderCards)}${pct((r) => r.probeCards)}'
      '${pct((r) => r.handCards)}'
      '${cell('${(100 * openers).round()}%', 6)}${cell(med(rs.map((r) => r.openRun)), 5)}'
      '${cell(med(rs.map((r) => r.plateau)), 6)}${cell(mean((r) => r.shortRounds).toStringAsFixed(1), 6)}${pct((r) => r.failed)}';
}

/// word1: cards until the first word. L10, L20, Lall: cards until 10, 20 and
/// all letters of the first script are acquired. placed: cards until 90% of
/// the letters the learner knew beforehand are. wrong: letters credited by
/// placement that the learner did not know. ref@300, all@300: letters
/// acquired after 300 cards in the first script and in all. new/rd: new
/// letters per round over the first ten rounds. word, lrev, ladr, prob, hand:
/// share of the first 300 cards that were words, reviews of a letter alone,
/// ladder cards of a letter, probes, cards in a second hand. open: share of
/// letters alone among a day's first ten cards (from day 2); run: the longest
/// run of them a day opened with. flat: longest run of cards without a new
/// letter while letters were left. short: rounds that ended before 30 cards.
/// fail: share of the first 300 answers graded illegible.
const header = 'learner / scripts                   word1   L10   L20  Lall placed wrong  ref@300 all@300 new/rd'
    ' word lrev ladr prob hand  open  run  flat short fail';

late Catalog cat;
late Map<String, Deck> decks;

/// The same scripts for someone who understands English.
late Map<String, Deck> friendlyDecks;

  Future<void> loadDecks() async {
    cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    decks = {};
    friendlyDecks = {};
    for (final s in ['cyrl', 'arab', 'hebr', 'hang', 'jpan', 'hans', 'latn-es']) {
      final letters = learningItemsFor(cat, s);
      decks[s] = Deck(s, letters, [for (final w in wordEntriesFor(cat, s, letters)) w.item]);
      friendlyDecks[s] = Deck(s, letters, [for (final w in wordEntriesFor(cat, s, letters, knownLanguages: const ['en'])) w.item]);
    }
  }

  const fiveSeeds = [1, 2, 3, 4, 5];
final twentySeeds = [for (var i = 1; i <= 20; i++) i];
  const single = ['cyrl'];
  const several = ['cyrl', 'arab', 'hebr'];

  /// The second hand of [script] (Russian cursive), as the app builds it.
  HandSpec? hand(String script) {
    final h = ScriptInfo.of(script).secondHand;
    if (h == null) return null;
    return HandSpec(id: h.id, shapes: {
      for (final i in decks[script]!.letters)
        i.stateKey: ?switch (cat.item(i.id)?.glyph) {
          final g? when g.runes.length == 1 => h.shapeOf(g),
          _ => null,
        },
    });
  }

  List<Result> runs(List<String> scripts, Learner who,
          {PacingConfig config = const PacingConfig(),
          bool asked = false,
          bool hands = false,
          bool directed = true,
          bool reads = false,
          bool real = false,
          bool friendly = false,
          Iterable<int> seeds = fiveSeeds,
          int roundsPerDay = 2,
          int maxCards = 900}) =>
      [
        for (final seed in seeds)
          run([for (final s in scripts) (friendly ? friendlyDecks : decks)[s]!], who,
              seed: seed,
              config: config,
              asked: asked,
              directed: directed,
              reads: reads,
              real: real,
              roundsPerDay: roundsPerDay,
              maxCards: maxCards,
              hands: hands ? {for (final s in scripts) s: ?hand(s)} : const {}),
      ];


double mean(Iterable<Result> rs, num Function(Result) f) => rs.map(f).reduce((a, b) => a + b) / rs.length;
