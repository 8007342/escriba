// Level and pace: SIMULATED learners on the real decks.
//
// Research harness for docs/research/level-and-pace/ and the OpenSpec change
// find-your-level. Nobody here is a real person: each learner is a small
// probabilistic model (what they know beforehand, how fast an assisted card
// turns into memory, how quick and how clean their writing is, how often the
// grader wrongly refuses a good answer). The numbers compare planner rules
// with each other; they say nothing about how long a real person needs.
//
// Run (about a minute):
//   flutter test --no-pub -j 2 test/learning/level_and_pace_sim_test.dart
// The tables are printed. The group `find-your-level` holds the numbers the
// change must reach; it is skipped until the change is built. To run it then,
// pass the two new fields of AttemptOutcome where the answer is recorded
// (`letters: letters` and `skipped:` for "I don't know this one", as in
// docs/research/level-and-pace/prototype-sim.patch) and remove `skip`.
// Today's numbers and the prototype's are in
// docs/research/level-and-pace/baseline.txt and proposal.txt.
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
        orderCorrect: c.isWord ? null : legible && rnd.nextDouble() < (assisted ? 0.92 : 0.85),
        duration: expectedTime(item, baseline, novelty) * ratio,
        at: clock.t,
        initiationLatencyMs: waits ? 3500 : ((knows ? 500 : 1400) * (real ? math.exp(0.5 * gauss()) : 1)).round(),
        letters: letters,
        skipped: skipped,
      ));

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

void main() {
  late Catalog cat;
  late Map<String, Deck> decks;
  setUpAll(() async {
    cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    decks = {};
    for (final s in ['cyrl', 'arab', 'hebr', 'hang', 'jpan']) {
      final letters = learningItemsFor(cat, s);
      decks[s] = Deck(s, letters, [for (final w in wordEntriesFor(cat, s, letters)) w.item]);
    }
  });

  const seeds = [1, 2, 3, 4, 5];
  const single = ['cyrl'];
  const several = ['cyrl', 'arab', 'hebr'];

  /// The second hand of [script] (Russian cursive), as the app builds it.
  HandSpec? hand(String script) {
    final h = ScriptInfo.of(script).secondHand;
    if (h == null) return null;
    return HandSpec(id: h.id, joined: h.joined, shapes: {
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
          int roundsPerDay = 2,
          int maxCards = 900}) =>
      [
        for (final seed in seeds)
          run([for (final s in scripts) decks[s]!], who,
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

  test('decks', () {
    for (final d in decks.values) {
      final groups = <String?>{for (final i in d.letters) i.teachingGroup};
      // ignore: avoid_print
      print('${d.script}: ${d.letters.length} letters in ${groups.length} groups, ${d.words.length} words');
    }
  });

  test('simulated learners, one script and three', () {
    final lines = <String>[header];
    for (final who in learners) {
      lines.add(row('${who.name}, no director / cyrl', runs(single, who, directed: false)));
    }
    for (final who in learners) {
      lines.add(row('${who.name} / cyrl', runs(single, who)));
      lines.add(row('${who.name} / cyrl+arab+hebr', runs(several, who)));
    }
    lines.add(row('returning expert, asked / cyrl', runs(single, learners.last, asked: true)));
    lines.add(row('half-knower, asked / cyrl', runs(single, learners[3], asked: true)));
    lines.add(row('patchy knower, asked / cyrl', runs(single, learners[4], asked: true)));
    lines.add(row('quick beginner, 4 rounds/day / cyrl', runs(single, learners[1], roundsPerDay: 4)));
    lines.add(row('quick beginner, two hands / cyrl', runs(single, learners[1], hands: true)));
    lines.add(row('expert, asked, two hands / cyrl', runs(single, learners.last, asked: true, hands: true)));
    lines.add(row('complete beginner / arab', runs(['arab'], learners[0])));
    lines.add(row('complete beginner / hang', runs(['hang'], learners[0])));
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('uneven people: asked and fixed rules, then read from the hand', () {
    final lines = <String>[header];
    for (final who in learners) {
      for (final scripts in [single, several]) {
        for (final reads in [false, true]) {
          lines.add(row('${reads ? 'READ ' : 'asked'} ${who.name}/${scripts.length}', runs(scripts, who, reads: reads, real: true, maxCards: 600)));
        }
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 5)));

  // Medians and means over the five seeds. In brackets: the prototype, then
  // today's planner.
  group('find-your-level', () {
    double mean(List<Result> rs, num Function(Result) f) => rs.map(f).reduce((a, b) => a + b) / rs.length;
    final beginner = learners[0], quick = learners[1], slow = learners[2];
    final half = learners[3], patchy = learners[4], expert = learners[5];

    test('a returning expert is placed without being asked', () {
      final one = runs(single, expert, maxCards: 300);
      expect(med(one.map((r) => r.placed)), lessThanOrEqualTo(20)); // 12, 154
      expect(med(one.map((r) => r.lAll)), lessThanOrEqualTo(30)); // 20, 164
      expect(mean(one, (r) => r.wrongCredit), 0);
      final three = runs(several, expert, maxCards: 300);
      // One refused answer is enough to double it: many short runs.
      final all = [for (var seed = 1; seed <= 25; seed++) run([for (final s in several) decks[s]!], expert, seed: seed, maxCards: 120).lAll];
      expect(med(all), lessThanOrEqualTo(45)); // 28, 508
      expect(mean(three, (r) => r.acquiredAt300), greaterThanOrEqualTo(100)); // 106, 58
    });

    test('a learner who knows part of a script is placed, and nothing they do not know is credited', () {
      final h = runs(single, half, maxCards: 300);
      expect(med(h.map((r) => r.placed)), lessThanOrEqualTo(15)); // 8, 88
      expect(mean(h, (r) => r.wrongCredit), lessThanOrEqualTo(0.5)); // 0, 0
      final p = runs(single, patchy, asked: true, maxCards: 300);
      expect(mean(p, (r) => r.wrongCredit), lessThanOrEqualTo(1)); // 0.2, 11
      expect(med(p.map((r) => r.placed)), lessThanOrEqualTo(220)); // 169, 3 with 11 letters wrong
      final j = runs(['jpan'], half, maxCards: 300);
      expect(mean(j, (r) => r.shortRounds), lessThanOrEqualTo(3)); // 1.4, 0.4
      expect(mean(j, (r) => r.failed) / 300, lessThanOrEqualTo(0.20)); // 0.14, 0.07
    });

    test('a beginner gets new letters as fast as they are learned', () {
      final q = runs(single, quick);
      expect(mean(q, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(26)); // 31.2, 14.0
      expect(med(q.map((r) => r.lAll)), lessThanOrEqualTo(360)); // 284, over 900
      expect(med(q.map((r) => r.plateau)), lessThanOrEqualTo(80)); // 34, 339
      final b = runs(single, beginner);
      expect(mean(b, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(20)); // 24.2, 17.0
      expect(med(b.map((r) => r.lAll)), lessThanOrEqualTo(500)); // 398, over 900
    });

    test('one script alone is not far behind three', () {
      final one = mean(runs(single, quick, maxCards: 300), (r) => r.acquiredAt300);
      final three = mean(runs(several, quick, maxCards: 300), (r) => r.acquiredAt300);
      expect(one / three, greaterThanOrEqualTo(0.75)); // 0.84, 0.54
    });

    test('a second hand does not take the first hand\'s new letters', () {
      final q = runs(single, quick, hands: true, maxCards: 300);
      expect(mean(q, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(26)); // 31.0, 12.6
    });

    test('a day does not open on a row of letters to review', () {
      final e = runs(single, expert, asked: true, maxCards: 600);
      expect(med(e.map((r) => r.openRun)), lessThanOrEqualTo(2)); // 0, 10
      expect(mean(e, (r) => r.letterReviewCards) / 300, lessThanOrEqualTo(0.03)); // 0.00, 0.13
      final h = runs(single, half, maxCards: 600);
      expect(med(h.map((r) => r.openRun)), lessThanOrEqualTo(2)); // 0, 10
    });

    test('a learner who needs more time loses nothing', () {
      final s = runs(single, slow, maxCards: 300);
      expect(mean(s, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(10)); // 11.6, 11.6
      expect(mean(s, (r) => r.failed) / 300, lessThanOrEqualTo(0.27)); // 0.25, 0.23
    });
  });
}
