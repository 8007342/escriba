// How soon Scribbles moves on for SIMULATED learners. Nobody here is a real
// person: each has a true ability on the planner's scale that grows with every
// scribble, and writes the answer unaided with the chance it gives. Who cannot
// waits for the model and copies it. The numbers are printed.
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/help_credit.dart';
import 'package:escriba/learning/learning.dart';
import 'package:escriba/scribbles/deck.dart';
import 'package:escriba/scribbles/items.dart';
import 'package:escriba/scribbles/level.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/scribble_config.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../learning/helpers.dart' show baseline;
import 'scribble_helpers.dart';

typedef Run = ({int lastLetter, int firstWord, int several, int whole, int letters});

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

  Run run({required double able, required double grows, required SelfReport says, required int seed}) {
    final r = math.Random(seed), p = planner(ScriptProficiency.fromReport(track, says));
    final byKey = {for (final i in p.groupsOf(track).expand((g) => g)) i.stateKey: i};
    var read = 0;
    ScribbleLevel level() => ScribbleLevel(
      p.proficiency[track]!,
      sentences: read >= ScribbleConfig.readBefore,
      letterDifficulty: (s) => switch (byKey[scribbleItemKey(s, track, byKey.containsKey)]) {
        final i? => p.difficultyOf(i),
        _ => 0,
      },
    );
    final deck = ScribbleDeck(languages: {'es': sentences}, ticked: {}, level: (_) => level(), newSeed: seed);
    var lastLetter = 0, firstWord = 0, several = 0, whole = 0, letters = 0;
    for (var n = 1; n <= 300; n++) {
      final s = deck.next(DateTime(2026))!, l = level();
      if (s.isLetter) {
        letters++;
        lastLetter = n;
      } else if (firstWord == 0) {
        firstWord = n;
      }
      if (several == 0 && s.task == ScribbleTask.words) several = n;
      if (whole == 0 && s.isWhole) whole = n;
      final b = l.difficultyOf(s), knows = r.nextDouble() < Elo.sigmoid(able - b);
      final credit = creditFor(Assistance.recall, knows ? HintStep.blank : HintStep.full, known: false);
      // One in twenty is not read, right or not.
      if (r.nextDouble() < 0.05) {
        if (!s.isWhole) p.wroteOutside(track, b: b, word: !s.isLetter, legible: false, level: credit.level);
      } else {
        if (!s.isLetter) read++;
        p.wroteOutside(track, b: b, word: !s.isLetter, legible: true, level: credit.level);
      }
      able += grows;
    }
    return (lastLetter: lastLetter, firstWord: firstWord, several: several == 0 ? 999 : several, whole: whole == 0 ? 999 : whole, letters: letters);
  }

  int median(Iterable<int> l) => (l.toList()..sort())[l.length ~/ 2];

  test('a quick learner soon leaves single letters behind', () {
    final out = <String, Run>{};
    for (final (name, able, grows, says) in const [
      ('strong, new to the app', 5.0, 0.0, SelfReport.never),
      ('strong, knows the letters', 5.0, 0.0, SelfReport.fluent),
      ('average', 0.5, 0.03, SelfReport.never),
      ('new', -2.0, 0.015, SelfReport.never),
    ]) {
      final all = [for (var seed = 1; seed <= 40; seed++) run(able: able, grows: grows, says: says, seed: seed)];
      final m = out[name] = (
        lastLetter: median(all.map((x) => x.lastLetter)),
        firstWord: median(all.map((x) => x.firstWord)),
        several: median(all.map((x) => x.several)),
        whole: median(all.map((x) => x.whole)),
        letters: median(all.map((x) => x.letters)),
      );
      // ignore: avoid_print
      print('$name: first word at ${m.firstWord}, last single letter at ${m.lastLetter} (${m.letters} in all), several words from ${m.several}, a sentence from ${m.whole}, of 300 (999: never)');
    }
    expect(out['strong, new to the app']!.lastLetter, lessThanOrEqualTo(20));
    expect(out['strong, knows the letters']!.lastLetter, lessThanOrEqualTo(6));
    expect(out['average']!.lastLetter, greaterThan(out['strong, new to the app']!.lastLetter));
    expect(out['new']!.letters, greaterThan(100));
    expect(out['strong, new to the app']!.whole, lessThanOrEqualTo(60));
    expect(out['average']!.whole, greaterThan(out['strong, new to the app']!.whole));
    expect(out.values.map((m) => m.firstWord), everyElement(lessThanOrEqualTo(8)));
  });
}
