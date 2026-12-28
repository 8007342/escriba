import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart' show Clock, baseline, rec, testScheduler;

/// Practises [script]'s real deck: [rounds] of 30 cards, two a day, by a
/// learner who writes legibly except every [missEvery]th card, at an
/// ordinary pace. Returns the cards with their written text.
List<({Card card, String text, int strokes})> practise(Catalog cat, String script,
    {PacingConfig config = const PacingConfig(asksNewScripts: false), int rounds = 4, int missEvery = 9, double shape = 0.85, double ratio = 1.3}) {
  final letters = learningItemsFor(cat, script);
  final words = [for (final w in wordEntriesFor(cat, script, letters)) w.item];
  final byId = {for (final i in [...letters, ...words]) i.id: i};
  final clock = Clock(DateTime(2026, 12, 1, 9));
  var states = <String, ItemState>{};
  var prof = {script: ScriptProficiency.fromReport(script, SelfReport.never)};
  final out = <({Card card, String text, int strokes})>[];
  for (var r = 0; r < rounds; r++) {
    final p = SessionPlanner(
      config: config,
      itemsByScript: {script: letters},
      wordsByScript: {script: words},
      states: states,
      proficiency: prof,
      targets: [script],
      baseline: baseline,
      now: clock.now,
      sessionId: 'r$r',
      scheduler: testScheduler(),
    );
    for (var i = 0; i < 30; i++) {
      final c = p.next();
      if (c == null) break;
      final item = byId[c.itemId]!;
      out.add((card: c, text: item.text ?? cat.item(item.id)!.glyph, strokes: item.strokeCount));
      clock.advance(const Duration(seconds: 15));
      final ok = out.length % missEvery != 0;
      p.recordOutcome(AttemptOutcome(
        itemId: c.itemId,
        script: script,
        level: c.assistance,
        legible: ok,
        shapeScore: shape,
        orderCorrect: ok,
        duration: expectedTime(item, baseline, 1.5) * ratio,
        at: clock.t,
      ));
    }
    states = {...p.states};
    prof = {...p.proficiency};
    clock.advance(r.isEven ? const Duration(hours: 9) : const Duration(hours: 15));
  }
  return out;
}

void main() {
  late Catalog cat;
  setUpAll(() async => cat = await Catalog.load((f) => File('assets/content/$f').readAsString()));

  for (final script in ['hans', 'hant']) {
    test('$script: two days reach real characters and three-character words', () {
      final run = practise(cat, script);
      final singles = run.where((c) => c.strokes == 1).length;
      expect(singles / run.length, lessThan(0.1), reason: '$singles one-stroke cards of ${run.length}');
      expect(run.where((c) => !c.card.isWord).map((c) => c.text).toSet().length, greaterThanOrEqualTo(18));
      final words = run.where((c) => c.card.isWord).map((c) => c.text).toList();
      expect(words.toSet().length, greaterThanOrEqualTo(10));
      expect(run.take(30).any((c) => c.text.runes.length >= 3), isTrue, reason: 'a longer word in the first round');
      // A slip must not turn one word into the whole session.
      for (final w in words.toSet()) {
        expect(words.where((x) => x == w).length, lessThanOrEqualTo(12), reason: w);
      }
    });
  }

  test('every script meets words early and keeps moving', () {
    for (final script in ['arab', 'jpan', 'hang', 'cyrl', 'hebr']) {
      final run = practise(cat, script);
      expect(run.take(45).any((c) => c.card.isWord), isTrue, reason: script);
      expect(run.map((c) => c.text).toSet().length, greaterThanOrEqualTo(20), reason: script);
    }
  });

  test('a word written badly once is back on its feet in three cards', () {
    final t = DateTime(2026, 12, 1);
    AttemptRecord r(Assistance l, {bool ok = true}) => rec(l, t, legible: ok, shape: 0.8);
    final p = replayMastery([
      r(Assistance.recall, ok: false),
      r(Assistance.copy),
      r(Assistance.recall),
      r(Assistance.recall),
    ], from: MasteryProgress.wordStart, quick: true);
    expect(p.state, MasteryState.acquired);
  });
}
