// Variety: how many different words and letters a SIMULATED learner meets, and
// what they still know a week later.
//
// Nobody here is a real person. Unlike level_and_pace_sim.dart, these learners
// forget: every letter and every word has a memory that fades day by day and
// gets stronger with each recall, the more so the longer the pause was (the
// shape FSRS assumes, with numbers of our own, so that the planner is not
// graded by its own model). The numbers compare planner rules with each other.
// They cannot say what bores a person, nor how long anyone needs.
//
// Printed by variety_tables_test.dart; held by variety_test.dart.
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/sentence_words.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:escriba/scribbles/model.dart' show parseSentences;

import 'helpers.dart' show Clock, testScheduler;
import 'level_and_pace_sim.dart' show Deck;

/// The scripts of the tables and the language whose Scribbles give them words.
const varietyScripts = {
  'latn-es': 'es', 'hebr': 'he', 'arab': null, 'cyrl': null, 'jpan': 'ja', 'hans': null, 'hang': 'ko', 'deva': null, //
};

/// What the app gives a learner of [script] who understands English; with
/// [explained], the words of the Scribbles sentences too.
Deck varietyDeck(Catalog cat, String script, {bool explained = true, List<String> understood = const ['en']}) {
  final letters = learningItemsFor(cat, script, understood: understood);
  final lang = varietyScripts[script];
  final more = !explained || lang == null
      ? const <SentenceWord>[]
      : wordsOfSentences(parseSentences(File('assets/scribbles/$lang.json').readAsStringSync()), needsSound: !script.startsWith('latn'));
  return Deck(script, letters,
      [for (final w in wordEntriesFor(cat, script, letters, knownLanguages: understood, explained: more)) w.item]);
}

const cardsPerSession = 30, sessionsPerDay = 2;

/// The start of every learner's pace, as in the app.
const _baseline = Baseline(lettersPerMinute: 30, secondsPerStroke: 0.8);

class Forgetter {
  const Forgetter(this.name, {
    required this.learns,
    required this.speed,
    required this.shape,
    required this.slip,
    required this.holds,
    this.literate = false,
  });

  final String name;

  /// Chance that one card with the model in sight makes an unknown letter
  /// writable from memory the same day.
  final double learns;
  final double speed, shape, slip;

  /// Days until a letter recalled once is down to a 90% chance.
  final double holds;

  /// Writes the letters of the script already (Spanish for who reads English).
  final bool literate;
  Forgetter writing() => Forgetter(name, learns: learns, speed: speed, shape: shape, slip: slip, holds: holds, literate: true);
}

const weak = Forgetter('weak', learns: 0.22, speed: 2.0, shape: 0.80, slip: 0.14, holds: 0.7);
const average = Forgetter('average', learns: 0.40, speed: 1.35, shape: 0.87, slip: 0.07, holds: 1.5);
const strong = Forgetter('strong', learns: 0.70, speed: 1.0, shape: 0.93, slip: 0.04, holds: 3);

class _Memory {
  double strength = 0; // days to 90%
  double today = 0; // chance before the first recall
  DateTime? at;

  double chance(DateTime now) => strength <= 0
      ? today
      : math.exp(math.log(0.9) * now.difference(at!).inMinutes / 1440 / strength);

  void recalled(DateTime now, double holds) {
    strength = strength <= 0 ? holds : strength * (1 + 15 * (1 - chance(now))).clamp(1.0, 5.0);
    at = now;
  }

  void lost(DateTime now, double holds) {
    today = math.max(today, 0.4);
    strength = 0;
    at = now;
  }
}

class Variety {
  final words = <String>{}, letters = <String>{};
  int cards = 0, wordCards = 0, legible = 0, graded = 0;

  /// Different words met by the end of each session, the cards between two
  /// meetings of a word, how often the most asked word came in a session.
  final List<int> wordsBy = [], lettersBy = [], gaps = [], most = [];

  /// Words that could be written with the letters known, per session.
  final List<int> pool = [];

  /// Word cards that repeat a word of the same day.
  int sameDay = 0;

  /// The longest run of cards that all came in the 30 cards before them.
  int stale = 0;

  /// Words that asked for a letter not known in the app, and the most such
  /// letters in one word.
  int withNew = 0, mostNew = 0;

  /// Letters and words still written from memory a week after the last card:
  /// the sum of the chances.
  double lettersKept = 0, wordsKept = 0;

  /// The letters alone, without blocks made of others; and all of them, where
  /// a block can also be put together from its letters, as the learner does.
  double plainKept = 0, writable = 0;

  /// And right after the last card.
  double get wordsNow => nowBy.last;

  /// The same after each session.
  final List<double> nowBy = [];
  /// Letters the planner takes for known after each session.
  final List<int> known = [];
  int wordsAcquired = 0;

  /// With two languages, by script: cards, different words, and the letters
  /// and words kept; the smallest share of a language in one day.
  final Map<String, int> cardsOf = {};
  final Map<String, Set<String>> wordsOf = {};
  final Map<String, double> lettersKeptOf = {}, wordsKeptOf = {};
  double leastShare = 1;

  /// Words written the same in both languages: cards that asked for one,
  /// those that asked for it on a day the other language had asked for it
  /// too, and the same within 30 cards.
  int twins = 0, twinDay = 0, twinSoon = 0;

  /// Items whose review is due at the start of each session: letters, words.
  final List<(int, int)> due = [];
  Map<String, ItemState> states = {};

  /// Cards until the first word, that one included, and cards that asked for
  /// a letter alone, per session; cards on what was due, per session.
  int firstWord = 0;
  final List<int> alone = [], reviews = [];
}

Variety practise(
  Deck deck,
  Forgetter who, {
  required int seed,
  int sessions = 30,
  PacingConfig config = const PacingConfig(),
  PracticeMode mode = PracticeMode.mix,
  Deck? also,
  Map<String, ItemState>? stored,
  DateTime? start,
  bool shapes = false,
  SelfReport? report,
  Map<String, Nearness> nearness = const {},
  void Function(int session, Card card, LearningItem item)? onCard,
  bool meanings = false,
}) {
  final out = Variety();
  final rnd = math.Random(seed);
  double gauss() => math.sqrt(-2 * math.log(1 - rnd.nextDouble())) * math.cos(2 * math.pi * rnd.nextDouble());
  final clock = Clock(start ?? DateTime(2026, 12, 1, 9));
  final decks = [deck, ?also];
  final allLetters = [for (final d in decks) ...d.letters];
  final byId = {for (final d in decks) for (final i in [...d.letters, ...d.words]) (d.script, i.id): i};
  final byKey = {for (final i in allLetters) i.stateKey: i};
  final letters = <String, _Memory>{for (final i in allLetters) i.stateKey: _Memory()};
  final words = <String, _Memory>{};
  // One letter in six is a hard one for this person.
  final hard = {for (final i in allLetters) if (rnd.nextDouble() < 1 / 6) i.stateKey};
  if (who.literate) {
    for (final i in allLetters) {
      if (i.unfamiliar) continue;
      letters[i.stateKey]!
        ..strength = 1000
        ..at = clock.t;
    }
  }
  // Letters whose shape the learner writes already: the same letter, or a known
  // one with a mark, needs to be seen once, one that means something else there is learned half as fast.
  final friend = {for (final i in allLetters) if (shapes && (i.lookalike == Lookalike.trueFriend || i.accentOf != null || who.literate && i.unfamiliar && i.strokeCount < 5)) i.stateKey};
  final falseFriend = {for (final i in allLetters) if (shapes && i.lookalike == Lookalike.falseFriend) i.stateKey};
  // A Korean block is nearly as well known as its letters.
  final madeOf = {for (final i in allLetters) if (i.madeOf.isNotEmpty) i.stateKey: i.madeOf};
  double able(String key, DateTime now) {
    final own = letters[key]!.chance(now), of = madeOf[key];
    return of == null ? own : math.max(own, of.fold(0.95, (p, k) => p * letters[k]!.chance(now)));
  }

  final reader = HandReader(), director = Director();
  // Who comes with stored progress remembers what it says was learned.
  for (final MapEntry(:key, value: st) in (stored ?? const <String, ItemState>{}).entries) {
    final last = st.recent.lastOrNull;
    if (last == null || !st.state.isAcquiredOrBetter && !st.met) continue;
    (letters[key] ?? (words[key] ??= _Memory()))
      ..strength = who.holds * 4
      ..at = last.at;
  }
  var states = {...?stored};
  var prof = {for (final d in decks) d.script: ScriptProficiency.fromReport(d.script, report ?? (who.literate ? SelfReport.fluent : SelfReport.never))};
  SessionPlanner open(int n) => SessionPlanner(
    itemsByScript: {for (final d in decks) d.script: d.letters},
    wordsByScript: {for (final d in decks) d.script: d.words},
    states: states,
    proficiency: prof,
    targets: [for (final d in decks) d.script],
    baseline: _baseline,
    config: config,
    now: clock.now,
    sessionId: 's$n',
    scheduler: testScheduler(),
    nearness: nearness,
    squareScripts: const {'hans', 'hant', 'jpan'},
    director: director,
    reader: reader,
    focus: PracticeFocus(mode: mode),
  );
  bool spells(SessionPlanner p, String k) => who.literate && nearness.isNotEmpty && !p.states.containsKey(k) || (p.states[k]?.recent.any((r) => r.legible) ?? false) && nearness.isNotEmpty && byKey[k]!.lookalike == Lookalike.trueFriend || _knows(p, k) || madeOf[k] != null && madeOf[k]!.every((j) => _knows(p, j));
  SessionPlanner? planner;
  var opened = 0, run = 0;
  final lastAt = <String, int>{}, dayOf = <String, int>{};
  final twins = also == null ? const <String>{} : {for (final w in deck.words) w.text}.intersection({for (final w in also.words) w.text});
  final twinAt = <(String, String), (int, int)>{};
  var today = <String, int>{};

  for (var session = 0; session < sessions; session++) {
    if (session % sessionsPerDay == 0) {
      planner = null;
    }
    final day = session ~/ sessionsPerDay;
    planner ??= open(opened++);
    planner.startRound(cardsPerSession);
    out.due.add((
      {for (final i in allLetters) if (states[i.stateKey]?.isDue(clock.t) ?? false) i.stateKey}.length,
      {for (final d in decks) for (final w in d.words) if (states[w.stateKey]?.isDue(clock.t) ?? false) w.stateKey}.length,
    ));
    final inSession = <String, int>{};
    out.alone.add(0);
    out.reviews.add(0);
    for (var n = 0; n < cardsPerSession; n++) {
      var c = planner!.next();
      if (c == null) {
        states = {...planner.states};
        prof = {...planner.proficiency};
        planner = open(opened++)..startRound(cardsPerSession - n);
        c = planner.next();
        if (c == null) break;
      }
      final item = byId[(c.script, c.itemId)]!, key = item.stateKey, now = clock.t;
      onCard?.call(session, c, item);

      // Counted.
      final ago = lastAt[key] == null ? null : out.cards - lastAt[key]!;
      run = ago != null && ago <= 30 ? run + 1 : 0;
      out.stale = math.max(out.stale, run);
      if (planner.states[key]?.isDue(now) ?? false) out.reviews.last++;
      if (!item.isWord) out.alone.last++;
      if (item.isWord) {
        out.wordCards++;
        if (out.firstWord == 0) out.firstWord = out.cards + 1;
        if (ago != null) {
          out.gaps.add(ago);
          if (dayOf[key] == day) out.sameDay++;
        }
        dayOf[key] = day;
        out.words.add(key);
        inSession[key] = (inSession[key] ?? 0) + 1;
        final unknown = {
          for (final k in item.components)
            if (!spells(planner, k)) k,
        }.length;
        if (unknown > 0 && c.purpose != CardPurpose.placement) {
          out.withNew++;
          out.mostNew = math.max(out.mostNew, unknown);
        }
      } else {
        out.letters.add(key);
      }
      today.update(c.script, (n) => n + 1, ifAbsent: () => 1);
      out.cardsOf.update(c.script, (n) => n + 1, ifAbsent: () => 1);
      if (item.isWord) {
        (out.wordsOf[c.script] ??= {}).add(key);
        if (twins.contains(item.text)) {
          out.twins++;
          final other = twinAt[(decks.firstWhere((d) => d.script != item.script).script, item.text!)];
          if (other != null && other.$1 == day) out.twinDay++;
          if (other != null && out.cards - other.$2 <= 30) out.twinSoon++;
          twinAt[(item.script, item.text!)] = (day, out.cards);
        }
      }
      lastAt[key] = out.cards++;

      // The answer. Whoever does not know it waits, and writes over the model.
      final memory = c.assistance == Assistance.recall;
      final parts = item.isWord ? item.components : [key];
      final knows = [for (final k in parts) rnd.nextDouble() < able(k, now)];
      // With [meanings], a word asked by what it means has to come to mind.
      final had = item.isWord ? words[key] : null;
      final forgot = meanings && memory && c.facet == CardFacet.meaningToWrite && had != null && had.strength > 0 && rnd.nextDouble() > had.chance(now);
      final waits = memory && knows.contains(false) || forgot;
      final slips = rnd.nextDouble() < who.slip * (item.isWord ? 1.5 : 1);
      final legible = !slips;
      final each = [for (final _ in parts) true];
      if (slips) each[rnd.nextInt(each.length)] = false;
      final alone = memory && !waits;
      if (legible || item.isWord) {
        for (final (i, k) in parts.indexed) {
          final m = letters[k]!;
          if (!each[i]) continue;
          if (alone) {
            m.recalled(now, who.holds);
          } else if (!knows[i] || m.strength <= 0) {
            // A model in sight teaches; inside a word it is one letter of
            // several, and teaches half as much.
            if (m.strength > 0) m.lost(now, who.holds);
            m.today = friend.contains(k)
                ? 0.95
                : 1 - (1 - m.today) * (1 - who.learns * (item.isWord ? 0.5 : 1) * (hard.contains(k) ? 0.3 : 1) * (falseFriend.contains(k) ? 0.5 : 1));
          }
        }
      }
      if (item.isWord && legible) {
        // The word itself: how it goes and what it means.
        final m = words[key] ??= _Memory();
        // [meanings]: a word nearly the same in a known language stays longer.
        final holds = who.holds * (meanings && item.familiarity >= 0.6 ? 1 + 3 * item.familiarity : 1);
        if (meanings) {
          if (forgot) m.strength = 0;
        } else if (m.strength > 0 && rnd.nextDouble() > m.chance(now)) {
          m.strength = 0;
        }
        alone || m.strength > 0 ? m.recalled(now, holds) : (m..strength = holds / 2..at = now);
      }
      final ratio = who.speed * (waits ? 1.25 : 1) * math.exp(0.25 * gauss());
      clock.advance(const Duration(seconds: 15));
      if (memory) {
        out.graded++;
        if (legible && !waits) out.legible++;
      }
      planner.recordOutcome(AttemptOutcome(
        itemId: c.itemId,
        script: c.script,
        level: waits ? Assistance.trace : c.assistance,
        legible: legible,
        shapeScore: legible ? (who.shape - 0.04 + 0.08 * rnd.nextDouble()).clamp(0.0, 1.0) : 0.4,
        orderCorrect: item.isWord ? null : legible && rnd.nextDouble() < 0.9,
        duration: expectedTime(item, _baseline, config.noveltyFactor(planner.masteredCount(c.script))) * ratio,
        at: clock.t,
        initiationLatencyMs: waits ? 3500 : (600 * math.exp(0.5 * gauss())).round(),
        letters: item.isWord && memory && !waits ? each : null,
      ));
    }
    out.wordsBy.add(out.words.length);
    out.nowBy.add(words.values.fold(0, (a, m) => a + (m.strength <= 0 ? 0 : m.chance(clock.t))));
    out.lettersBy.add(out.letters.length);
    out.most.add(inSession.values.fold(0, math.max));
    if (session % sessionsPerDay == sessionsPerDay - 1) {
      for (final d in decks) {
        out.leastShare = math.min(out.leastShare, (today[d.script] ?? 0) / (cardsPerSession * sessionsPerDay));
      }
      today = {};
    }
    final p = planner!;
    out.known.add(deck.letters.where((i) => _knows(p, i.stateKey)).length);
    final can = {for (final i in deck.letters) if (spells(p, i.stateKey)) i.stateKey};
    out.pool.add(deck.words.where((w) => w.components.every(can.contains)).length);
    states = {...p.states};
    prof = {...p.proficiency};
    clock.advance(session % sessionsPerDay == sessionsPerDay - 1 ? const Duration(hours: 13) : const Duration(hours: 10));
  }
  final later = clock.t.add(const Duration(days: 7));
  out.lettersKept = letters.values.where((m) => m.strength < 1000).fold(0, (a, m) => a + (m.at == null || m.strength <= 0 ? 0 : m.chance(later)));
  final learned = [for (final i in deck.letters) if (letters[i.stateKey]!.strength < 1000) i];
  out.plainKept = learned.where((i) => i.madeOf.isEmpty).fold(0, (a, i) => a + (letters[i.stateKey]!.strength <= 0 ? 0 : letters[i.stateKey]!.chance(later)));
  out.writable = learned.fold(0, (a, i) => a + (letters[i.stateKey]!.at == null && i.madeOf.isEmpty ? 0 : able(i.stateKey, later)));
  out.wordsKept = words.values.fold(0, (a, m) => a + (m.strength <= 0 ? 0 : m.chance(later)));
  for (final d in decks) {
    double kept(Iterable<String> keys, Map<String, _Memory> of) => keys.toSet().fold(0, (a, k) {
          final m = of[k];
          return a + (m == null || m.at == null || m.strength <= 0 || m.strength >= 1000 ? 0 : m.chance(later));
        });
    out.lettersKeptOf[d.script] = kept(d.letters.map((i) => i.stateKey), letters);
    out.wordsKeptOf[d.script] = kept(d.words.map((i) => i.stateKey), words);
  }
  out.states = states;
  out.wordsAcquired = deck.words.where((w) => states[w.stateKey]?.state.isAcquiredOrBetter ?? false).length;
  return out;
}

bool _knows(SessionPlanner p, String key) {
  final st = p.states[key];
  return st != null && (st.state.isAcquiredOrBetter || st.met);
}

double avg(Iterable<num> xs) => xs.isEmpty ? 0 : xs.fold<double>(0, (a, b) => a + b) / xs.length;
num middle(List<num> xs) => xs.isEmpty ? 0 : (xs..sort())[xs.length ~/ 2];

/// words 1, 3, 5, 30: different words met by the end of that session.
/// pool: words that could be written with the letters known then. lett:
/// different letters met. share: word cards among all. gap: cards between two
/// meetings of a word (the middle one). day: word cards that repeat a word of
/// the same day. max: how often the most asked word came in one session, the
/// first ten on average. stale: the longest run of cards that had all come in
/// the 30 cards before them. new: word cards with a letter not known yet (most
/// such letters in one word). right: answers from memory that were right.
/// kept: letters and words still written from memory a week after the end.
/// known: letters the planner takes for known after sessions 5 and 30; wacq:
/// words it takes for learned.
const varietyHeader = 'script   learner   deck |words1    3    5   30|pool1    3    5   30|lett  share  gap  day  max stale    new  right| letters kept  words kept known5  30  wacq';

String varietyRow(Deck d, Forgetter who, List<Variety> r) {
  String n(num v, [int w = 5]) => v.round().toString().padLeft(w);
  String pct(num v, [int w = 5]) => '${(100 * v).round()}%'.padLeft(w);
  double at(List<int> Function(Variety) f, int s) => avg(r.map((v) => f(v)[math.min(s, f(v).length) - 1]));
  return '${d.script.padRight(8)} ${who.name.padRight(8)}${n(d.words.length, 6)} |'
      '${n(at((v) => v.wordsBy, 1), 6)}${n(at((v) => v.wordsBy, 3))}${n(at((v) => v.wordsBy, 5))}${n(at((v) => v.wordsBy, 30))}|'
      '${n(at((v) => v.pool, 1))}${n(at((v) => v.pool, 3))}${n(at((v) => v.pool, 5))}${n(at((v) => v.pool, 30))}|'
      '${n(avg(r.map((v) => v.letters.length)), 4)}${pct(avg(r.map((v) => v.wordCards / v.cards)), 7)}'
      '${n(avg(r.map((v) => middle([...v.gaps]))))}${pct(avg(r.map((v) => v.wordCards == 0 ? 0 : v.sameDay / v.wordCards)))}'
      '${avg(r.map((v) => avg(v.most.take(10)))).toStringAsFixed(1).padLeft(5)}${n(avg(r.map((v) => v.stale)), 6)}'
      '${pct(avg(r.map((v) => v.withNew / math.max(1, v.wordCards))), 6)}(${r.map((v) => v.mostNew).fold(0, math.max)})'
      '${pct(avg(r.map((v) => v.legible / math.max(1, v.graded))), 6)}|'
      '${avg(r.map((v) => v.lettersKept)).toStringAsFixed(1).padLeft(12)}${avg(r.map((v) => v.wordsKept)).toStringAsFixed(1).padLeft(12)}${n(at((v) => v.known, 5), 6)}${n(at((v) => v.known, 30))}${n(avg(r.map((v) => v.wordsAcquired)), 6)}';
}

/// For two languages. share: of the cards, and least: its smallest share of
/// one day, in any run. words: different ones met; kept: letters and words still
/// written from memory a week after the end. both: cards with a word the two
/// languages write the same; day, soon: of those, the ones the other language
/// had asked the same day, and within 30 cards.
const pairHeader = 'pair               learner  |  share  least |   words  lett kept word kept |  both   day  soon';

String pairRow(Deck a, Deck b, Forgetter who, List<Variety> r) {
  String two(double Function(Variety v, String script) f, [int digits = 0]) =>
      [for (final d in [a, b]) avg(r.map((v) => f(v, d.script))).toStringAsFixed(digits)].join('/');
  String n(num Function(Variety v) f) => avg(r.map(f)).toStringAsFixed(1).padLeft(6);
  return '${'${a.script}+${b.script}'.padRight(18)} ${who.name.padRight(8)}|'
      '${two((v, s) => 100 * (v.cardsOf[s] ?? 0) / v.cards).padLeft(7)}${'${(100 * r.map((v) => v.leastShare).reduce(math.min)).round()}%'.padLeft(7)} |'
      '${two((v, s) => (v.wordsOf[s]?.length ?? 0).toDouble()).padLeft(8)}${two((v, s) => v.lettersKeptOf[s]!).padLeft(10)}${two((v, s) => v.wordsKeptOf[s]!).padLeft(10)} |'
      '${n((v) => v.twins)}${n((v) => v.twinDay)}${n((v) => v.twinSoon)}';
}

/// The pairs of the tables, and the language the learner reads already.
const varietyPairs = [('latn-fr', 'latn-it', 'en'), ('latn-es', 'latn-en', 'fr'), ('cyrl', 'hebr', 'en')];
