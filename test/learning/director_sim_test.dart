// The director in the real planner, with SIMULATED learners on the real
// decks (practice-director). Nobody here is a real person; the table
// compares the order of cards with the director and without it.
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/scribbles/deck.dart' show topicsBeforeScribbles;
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart' show Clock, baseline, testScheduler;

class _Who {
  const _Who(this.name, {this.known = 0, required this.learn, required this.speed, required this.slip, required this.stay});
  final String name;
  final double known, learn, speed, slip;

  /// Days after which a fresh memory is at 90%; doubles with every recall.
  final double stay;
}

const _struggling = _Who('struggling', learn: 0.25, speed: 1.8, slip: 0.15, stay: 1.5);
const _middle = _Who('middle', learn: 0.5, speed: 1.2, slip: 0.07, stay: 3);
const _expert = _Who('expert', known: 0.9, learn: 0.8, speed: 0.8, slip: 0.03, stay: 8);

class _Stats {
  int asked = 0, legible = 0, cards = 0, hard = 0, rounds = 0, with3 = 0, worst = 0, runs = 0, introduced = 0;
  int endCards = 0, endBad = 0, roundsDue = 0, dueMissed = 0, afterTwo = 0, afterTwoBad = 0, easyRun = 0;
  double sumLongest = 0;
  final Map<String, int> phases = {};
  double get rate => legible / asked;
  double get with3Share => with3 / rounds;
  double get longest => sumLongest / rounds;
  double get hardShare => hard / cards;
  void add(_Stats o) {
    asked += o.asked; legible += o.legible; cards += o.cards; hard += o.hard; rounds += o.rounds; with3 += o.with3;
    worst = math.max(worst, o.worst); introduced += o.introduced; endCards += o.endCards; endBad += o.endBad;
    dueMissed += o.dueMissed; afterTwo += o.afterTwo; afterTwoBad += o.afterTwoBad; easyRun = math.max(easyRun, o.easyRun);
    sumLongest += o.sumLongest; acquired += o.acquired;
    for (final e in o.phases.entries) {
      phases[e.key] = (phases[e.key] ?? 0) + e.value;
    }
  }

  int acquired = 0;
  String get line =>
      '${(100 * rate).toStringAsFixed(1).padLeft(6)}%${(100 * with3Share).toStringAsFixed(1).padLeft(7)}%'
      '${longest.toStringAsFixed(2).padLeft(7)}${'$worst'.padLeft(6)}${(100 * hardShare).toStringAsFixed(1).padLeft(7)}%'
      '${'$easyRun'.padLeft(6)}${'$endBad/$endCards'.padLeft(10)}${'$dueMissed'.padLeft(6)}${'$afterTwoBad/$afterTwo'.padLeft(9)}${'$introduced'.padLeft(6)}${'$acquired'.padLeft(6)}  $phases';
}

typedef _Deck = (String, List<LearningItem>, List<LearningItem>);

_Stats _run(List<_Deck> decks, _Who who, {required bool on, required int seed, int rounds = 60, int warm = 10}) {
  final rnd = math.Random(seed);
  final clock = Clock(DateTime(2026, 12, 1, 9));
  final byId = {for (final d in decks) for (final i in [...d.$2, ...d.$3]) i.id: i};
  // Memory: how well a letter is learned (1: known), its strength in days
  // and when it was last written; and how hard its shape is for the hand.
  final learned = <String, double>{}, strength = <String, double>{}, last = <String, DateTime>{};
  final shape = {for (final i in byId.values) i.stateKey: 0.12 * math.pow(math.Random(i.stateKey.hashCode).nextDouble(), 3)};
  for (final d in decks) {
    for (final (k, i) in d.$2.indexed) {
      if (k < d.$2.length * who.known) {
        learned[i.stateKey] = 1;
        strength[i.stateKey] = 200;
        last[i.stateKey] = clock.t;
      }
    }
  }
  double recalls(String key) {
    final t = learned[key] ?? 0;
    if (t < 1) return t;
    final days = clock.t.difference(last[key]!).inMinutes / 1440;
    return math.pow(1 + 19 / 81 * days / strength[key]!, -0.5).toDouble();
  }

  var states = <String, ItemState>{};
  var prof = <String, ScriptProficiency>{};
  final director = on ? Director() : null;
  final out = _Stats();
  SessionPlanner? p;
  var session = 0;
  for (var r = 0; r < rounds; r++) {
    p ??= SessionPlanner(
      itemsByScript: {for (final d in decks) d.$1: d.$2},
      wordsByScript: {for (final d in decks) d.$1: d.$3},
      states: states, proficiency: prof, targets: [for (final d in decks) d.$1],
      baseline: baseline, now: clock.now, sessionId: 's${session++}', scheduler: testScheduler(), director: director,
    );
    p.startRound(30);
    final dueKeys = {for (final e in p.states.entries) if (e.value.state.isAcquiredOrBetter && e.value.isDue(clock.t)) e.key};
    final before = p.introducedCount;
    var streak = 0, longest = 0, easy = 0, n = 0;
    final seen = <String>{};
    for (; n < 30; n++) {
      final c = p.next();
      if (c == null) break;
      final item = byId[c.itemId]!;
      final est = p.successChance(c);
      final assisted = c.assistance.index < Assistance.recall.index;
      seen.add(item.stateKey);
      final counted = r >= warm;
      if (counted) {
        out.cards++;
        final hard = est <= 0.85 || p.openPhase == DirectorPhase.peak;
        if (hard) out.hard++;
        easy = est > 0.95 ? easy + 1 : 0;
        out.easyRun = math.max(out.easyRun, easy);
        if (on) out.phases[p.openPhase?.name ?? '-'] = (out.phases[p.openPhase?.name ?? '-'] ?? 0) + 1;
        if (n < 2 || n >= 28) {
          out.endCards++;
          if (c.isNew || !(assisted || est >= 0.9)) out.endBad++;
        }
        if (streak >= 2) {
          out.afterTwo++;
          if (!assisted && est < 0.95 && c.purpose != CardPurpose.closing) out.afterTwoBad++;
        }
      }
      // The answer.
      final key = item.stateKey;
      final double chance;
      List<bool>? letters;
      if (item.isWord && !assisted) {
        final each = math.pow(1 - who.slip, 1 / math.max(1, item.components.length)).toDouble();
        letters = [for (final k in item.components) rnd.nextDouble() < math.max(0.05, recalls(k) * each)];
        chance = letters.every((x) => x) ? 1 : 0;
      } else {
        final t = switch (c.assistance) {
          Assistance.recall || Assistance.free => recalls(key),
          Assistance.coverWriteCompare => math.max(recalls(key), 0.85),
          _ => 1.0,
        };
        chance = t * (1 - (assisted ? who.slip * 0.4 : who.slip)) * (1 - shape[key]!);
      }
      final ok = rnd.nextDouble() < chance;
      final skipped = c.isProbe && !item.isWord && !ok && (learned[key] ?? 0) < 1;
      clock.advance(const Duration(seconds: 15));
      // Whatever is written legibly is practised, in a word as well.
      for (final key in !ok || c.assistance == Assistance.demo ? const <String>[] : item.isWord ? item.components.toSet() : {item.stateKey}) {
        if ((learned[key] ?? 0) < 1) {
          learned[key] = assisted ? math.min(0.95, 1 - (1 - (learned[key] ?? 0)) * (1 - who.learn)) : 1;
          strength[key] = who.stay;
        } else {
          strength[key] = strength[key]! * (last[key]!.difference(clock.t).inHours.abs() > 12 ? 2 : 1.05);
        }
        last[key] = clock.t;
      }
      if (counted && c.assistance != Assistance.demo && !skipped) {
        out.asked++;
        if (ok) out.legible++;
        streak = ok ? 0 : streak + 1;
        longest = math.max(longest, streak);
      }
      final novelty = p.config.noveltyFactor(p.masteredCount(c.script));
      p.recordOutcome(AttemptOutcome(
        itemId: c.itemId, script: c.script, level: c.assistance, legible: ok,
        shapeScore: ok ? 0.86 + 0.1 * rnd.nextDouble() : 0.4,
        duration: expectedTime(item, baseline, novelty) * (who.speed * (0.8 + 0.4 * rnd.nextDouble())),
        at: clock.t, initiationLatencyMs: 700 + rnd.nextInt(500), letters: letters, skipped: skipped,
      ));
    }
    if (r >= warm) {
      out.rounds++;
      out.sumLongest += longest;
      out.worst = math.max(out.worst, longest);
      if (longest >= 3) out.with3++;
      final admitted = dueKeys.where((k) => !p!.isSetAside(k));
      if (admitted.length <= 20) out.dueMissed += admitted.where((k) => !seen.contains(k)).length;
    }
    out.introduced += p.introducedCount - before;
    if (r == rounds - 1) out.acquired = p.states.values.where((s) => s.state.isAcquiredOrBetter).length;
    if (r.isOdd || p.isFinished || n < 30) {
      states = {...p.states};
      prof = {...p.proficiency};
      p = null;
    }
    if (r.isOdd) clock.advance(const Duration(hours: 23));
  }
  return out;
}

void main() {
  test('a chosen mode holds with the director on', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final letters = learningItemsFor(cat, 'cyrl');
    final clock = Clock(DateTime(2026, 12, 1, 9));
    for (final mode in const [PracticeMode.letters, PracticeMode.words, PracticeMode.review]) {
      final p = SessionPlanner(
        itemsByScript: {'cyrl': letters},
        wordsByScript: {'cyrl': [for (final w in wordEntriesFor(cat, 'cyrl', letters)) w.item]},
        states: {for (final i in letters.take(14)) i.stateKey: ItemState.placed(i.stateKey, clock.t, score: 0.9, scheduler: testScheduler())},
        targets: const ['cyrl'], baseline: baseline, now: clock.now, scheduler: testScheduler(),
        focus: PracticeFocus(mode: mode), director: Director(),
      )..startRound(30);
      for (var n = 0; n < 30; n++) {
        final c = p.next();
        if (c == null) break;
        expect(p.admits(c), isTrue, reason: '$mode card $n: ${c.itemId}');
        clock.advance(const Duration(seconds: 15));
        p.recordOutcome(AttemptOutcome(itemId: c.itemId, script: c.script, level: c.assistance, legible: true, shapeScore: 0.9,
            duration: const Duration(milliseconds: 1500), at: clock.t));
      }
    }
  });

  test('simulated learners: the director smooths the hard stretches and keeps the learning', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final decks = <_Deck>[
      for (final s in ['arab', 'cyrl'])
        () {
          final letters = learningItemsFor(cat, s);
          // The limits below were tuned on the words of these topics; more
          // words move them by chance.
          return (s, letters, [
            for (final w in wordEntriesFor(cat, s, letters))
              if (w.domainId == null || w.domainId == worldWords || topicsBeforeScribbles.contains(w.domainId)) w.item,
          ]);
        }(),
    ];
    final got = <String, (_Stats, _Stats)>{};
    final long = <String, int>{};
    final lines = ['learner        on  legible  3+runs  longest worst  hard  easyrun badends due  after2  new  acq'];
    for (final who in const [_struggling, _middle, _expert]) {
      final off = _Stats(), on = _Stats();
      for (final seed in const [1, 2, 3, 4, 5, 6]) {
        off.add(_run(decks, who, on: false, seed: seed));
        on.add(_run(decks, who, on: true, seed: seed));
      }
      // The worst stretch of one run says little: the share of many runs
      // with one of more than four.
      long[who.name] = [for (var seed = 1; seed <= 48; seed++) _run(decks, who, on: true, seed: seed).worst].where((w) => w > 4).length;
      got[who.name] = (off, on);
      lines..add('${who.name.padRight(14)}off ${off.line}')..add('${who.name.padRight(14)}on  ${on.line}');
    }
    // ignore: avoid_print
    print(lines.join('\n'));
    for (final (name, (off, on)) in [for (final e in got.entries) (e.key, e.value)]) {
      // Letters met and items learned: only who struggles pays for the
      // relief, with fewer items in as many cards.
      expect(on.introduced, greaterThanOrEqualTo(0.93 * off.introduced), reason: name);
      expect(on.acquired, greaterThanOrEqualTo((name == 'struggling' ? 0.78 : 0.95) * off.acquired), reason: name);
      // After two misses in a row the next card is an easy one.
      expect(on.afterTwoBad, lessThanOrEqualTo(0.08 * on.afterTwo + 1), reason: name);
      // The same share as 2 in 24, on twice the runs (measured on 120 for the
      // struggling learner: 6, and 3 before nf-pace-and-hands).
      expect(long[name], lessThanOrEqualTo(4), reason: name);
      expect(on.rate, inInclusiveRange(0.82, 0.95), reason: name);
      // Both ends of a round are easy.
      expect(on.endBad / on.endCards, lessThan(0.5 * off.endBad / off.endCards + 0.08), reason: name);
    }
    final (soff, son) = got['struggling']!;
    expect(son.with3Share, lessThanOrEqualTo(soff.with3Share));
    expect(son.afterTwoBad / son.afterTwo, lessThan(0.25 * soff.afterTwoBad / soff.afterTwo));
    expect(got['middle']!.$2.with3Share, lessThanOrEqualTo(0.035));
    expect(got['expert']!.$2.with3Share, lessThanOrEqualTo(0.03));
    // The expert gets something to chew on.
    expect(got['expert']!.$2.hardShare, greaterThan(0.18));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
