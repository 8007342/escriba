// Whole sessions of simulated learners, as the learner sees them: what the
// first 40 cards hold, and what ten days of 60 cards hold. The learners are
// those of level_and_pace_sim.dart; nobody here is a real person, so compare
// rows and do not read them as people.
import 'dart:math' as math;

import 'package:escriba/learning/learning.dart';

import '../level_and_pace_sim.dart';

const quick = Learner('quick', learnRate: 0.70, speed: 0.9, shape: 0.93, slip: 0.04, overnight: 0.95);
const steady = Learner('steady', learnRate: 0.40, speed: 1.35, shape: 0.80, slip: 0.08, overnight: 0.88);
const struggling = Learner('struggling', learnRate: 0.22, speed: 2.0, shape: 0.70, slip: 0.17, overnight: 0.75);

const simScripts = ['hans', 'arab', 'latn-es'];
const simDays = 10, cardsPerDay = 60;

/// What one learner saw.
class Seen {
  /// Among the first 40 cards: different items, letters met for the first
  /// time, and how often the most frequent item came.
  int different40 = 0, new40 = 0, most40 = 0;

  /// Over all days.
  int different = 0, letters = 0, words = 0, cards = 0, failed = 0;

  /// The most cards one letter took alone in one day, and over all days.
  int mostInDay = 0, mostAlone = 0;

  /// Cards whose item had been asked within the four cards before.
  int soonAgain = 0;

  /// Most letters begun and not acquired at one time, and most new in a day.
  int openAtOnce = 0, newInDay = 0;
  final List<String> firstLetters = [];
}

Seen watch(Deck deck, Learner who, {required int seed, PacingConfig config = const PacingConfig()}) {
  final out = Seen();
  final letterKeys = {for (final i in deck.letters) i.stateKey};
  final all = <String, int>{}, alone = <String, int>{}, today = <String, int>{}, met = <String>{};
  final last = <String>[];
  var day0 = 0, newToday = 0;
  final r = run([deck], who, seed: seed, config: config, reads: true, real: true, maxCards: simDays * cardsPerDay,
      onCard: (day, c, planner, legible) {
    if (day != day0) {
      today.clear();
      newToday = 0;
      day0 = day;
    }
    out.cards++;
    if (!legible) out.failed++;
    all.update(c.itemId, (n) => n + 1, ifAbsent: () => 1);
    if (last.contains(c.itemId)) out.soonAgain++;
    last.add(c.itemId);
    if (last.length > 4) last.removeAt(0);
    if (!c.isWord) {
      if (met.add(c.itemId)) {
        newToday++;
        out.firstLetters.add(c.itemId);
      }
      out.mostInDay = math.max(out.mostInDay, today.update(c.itemId, (n) => n + 1, ifAbsent: () => 1));
      alone.update(c.itemId, (n) => n + 1, ifAbsent: () => 1);
    }
    out.newInDay = math.max(out.newInDay, newToday);
    out.openAtOnce = math.max(out.openAtOnce,
        planner.states.entries.where((e) => letterKeys.contains(e.key) && e.value.state == MasteryState.learning).length);
    if (out.cards == 40) {
      out.different40 = all.length;
      out.new40 = met.length;
      out.most40 = all.values.reduce(math.max);
    }
  });
  assert(r.cards == out.cards);
  out
    ..different = all.length
    ..letters = met.length
    ..words = all.length - met.length
    ..mostAlone = alone.values.fold(0, math.max);
  return out;
}

double meanOf(Iterable<Seen> l, num Function(Seen) f) => l.map(f).reduce((a, b) => a + b) / l.length;

String seenRow(String label, List<Seen> l) {
  String c(num Function(Seen) f, [int w = 7]) => meanOf(l, f).toStringAsFixed(1).padLeft(w);
  return '${label.padRight(20)}|${c((s) => s.different40)}${c((s) => s.new40)}${c((s) => s.most40)} |'
      '${c((s) => s.different)}${c((s) => s.letters)}${c((s) => s.words)}${c((s) => s.mostInDay)}${c((s) => s.mostAlone)}'
      '${c((s) => 100 * s.soonAgain / s.cards)}${c((s) => 100 * s.failed / s.cards)}${c((s) => s.openAtOnce)}${c((s) => s.newInDay)}';
}

const seenHeader = '                    |  first 40 cards     |  ten days of 60 cards\n'
    'script learner      |  diff    new   most |   diff letters  words  inday  alone  soon%  fail%   open newday';
