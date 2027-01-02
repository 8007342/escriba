// How soon Scribbles moves on for SIMULATED learners. Nobody here is a real
// person: each has a true ability on the planner's scale that grows with every
// scribble, and writes the answer unaided with the chance it gives. Who cannot
// waits for the model and copies it. The numbers are printed.
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/help_credit.dart';
import 'package:escriba/learning/learning.dart';
import 'package:escriba/scribbles/deck.dart';
import 'package:escriba/scribbles/level.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/scribble_config.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../learning/helpers.dart' show baseline;
import 'scribble_helpers.dart';

typedef Run = ({double length, int several, int whole});

void main() {
  late SessionPlanner Function(ScriptProficiency p) planner;
  final sentences = withSteps(loadShippedSentences('es'), const ['en']);
  const track = 'latn-es';
  setUpAll(() async {
    final cat = await testCatalog();
    final letters = learningItemsFor(cat, track);
    planner = (p) => SessionPlanner(
      itemsByScript: {track: letters},
      wordsByScript: {track: [for (final w in wordEntriesFor(cat, track, letters)) w.item]},
      states: const {},
      targets: const [track],
      proficiency: {track: p},
      baseline: baseline,
    );
  });

  Run run({required double able, required double grows, required SelfReport says, required Nearness near, required int seed}) {
    final r = math.Random(seed), p = planner(ScriptProficiency.fromReport(track, says));
    var read = 0;
    ScribbleLevel level() => ScribbleLevel(
      p.proficiency[track]!,
      sentences: read >= ScribbleConfig.readBefore,
      words: read,
      near: near,
    );
    final deck = ScribbleDeck(languages: {'es': sentences}, ticked: {}, level: (_) => level(), newSeed: seed);
    final first = <int>[];
    var several = 0, whole = 0;
    for (var n = 1; n <= 300; n++) {
      final s = deck.next(DateTime(2026))!, l = level();
      expect(s.isLetter, isFalse);
      if (first.length < 10) first.add(answerLength(s));
      if (several == 0 && s.task == ScribbleTask.words) several = n;
      if (whole == 0 && s.isWhole) whole = n;
      final b = l.difficultyOf(s), ahead = l.isAhead(s), knows = r.nextDouble() < Elo.sigmoid(able - b);
      final credit = creditFor(Assistance.recall, knows ? HintStep.blank : HintStep.full, known: false);
      // One in twenty is not read, right or not.
      if (r.nextDouble() < 0.05) {
        if (!s.isWhole && !ahead) p.wroteOutside(track, b: b, word: true, legible: false, level: credit.level);
      } else {
        read++;
        if (knows || !ahead) p.wroteOutside(track, b: b, word: true, legible: true, level: credit.level);
      }
      able += grows;
    }
    return (length: first.fold(0, (a, b) => a + b) / first.length, several: several == 0 ? 999 : several, whole: whole == 0 ? 999 : whole);
  }

  int median(Iterable<int> l) => (l.toList()..sort())[l.length ~/ 2];

  test('how soon the answers grow', () {
    final out = <String, Run>{};
    for (final (name, able, grows, says, near) in const [
      ('strong, new to the app', 5.0, 0.0, SelfReport.never, Nearness.none),
      ('strong, knows the letters', 5.0, 0.0, SelfReport.fluent, Nearness(script: 1, language: 0.45, sameScript: true, writes: true)),
      ('average, writes a near language', 1.5, 0.03, SelfReport.fluent, Nearness(script: 1, language: 0.75, sameScript: true, writes: true)),
      ('average', 0.5, 0.03, SelfReport.never, Nearness.none),
      ('new', -2.0, 0.015, SelfReport.never, Nearness.none),
    ]) {
      final all = [for (var seed = 1; seed <= 40; seed++) run(able: able, grows: grows, says: says, near: near, seed: seed)];
      final m = out[name] = (
        length: all.fold(0.0, (a, x) => a + x.length) / all.length,
        several: median(all.map((x) => x.several)),
        whole: median(all.map((x) => x.whole)),
      );
      // ignore: avoid_print
      print('$name: several words from ${m.several}, a sentence from ${m.whole}, of 300 (999: never); the first ten words have ${m.length.toStringAsFixed(1)} letters');
    }
    // Who writes the letters already has longer words, and more of them soon.
    final writer = out['average, writes a near language']!;
    expect(writer.length, greaterThan(out['average']!.length));
    expect(writer.several, lessThanOrEqualTo(12));
    // Short words for who is new; sentences still wait for the estimate.
    expect(out['new']!.length, lessThan(4.5));
    expect(out['strong, new to the app']!.whole, lessThanOrEqualTo(60));
    expect(out['average']!.whole, greaterThan(out['strong, new to the app']!.whole));
  });
}
