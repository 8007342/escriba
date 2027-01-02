// What the pace by distance must hold (openspec/changes/r4-pace), on the
// SIMULATED learners of pace_sim.dart.
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/nearness.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pace_sim.dart';
import 'variety_sim.dart';

void main() {
  late Catalog cat;
  setUpAll(() async => cat = await Catalog.load((f) => File('assets/content/$f').readAsString()));

  run(List<String> known, String track, Forgetter who, {bool before = false, int sessions = 10}) =>
      [for (var seed = 1; seed <= 3; seed++) learn(cat, known, track, who, seed: seed, sessions: sessions, before: before)];
  double words(List<Variety> r, int session) => avg(r.map((v) => v.wordsBy[session - 1]));

  group('nearness', () {
    test('relatives are nearest, and every track has one', () {
      double lang(String of, String track) => nearnessIn(cat, track, [of]).language;
      double script(String of, String track) => nearnessIn(cat, track, [of]).script;
      expect(lang('es', 'latn-fr'), greaterThan(lang('en', 'latn-fr')));
      expect(lang('fr', 'latn-it'), greaterThan(lang('en', 'latn-it')));
      for (final far in ['arab', 'hebr', 'hang', 'deva', 'jpan', 'hans']) {
        expect(script('en', far), lessThan(math.min(script('en', 'cyrl'), script('en', 'grek'))), reason: far);
      }
      expect(nearnessIn(cat, 'latn-es', ['en']).writes, isTrue);
      expect(nearnessIn(cat, 'cyrl-mk', ['ru']), isA<Nearness>().having((n) => (n.sameScript, n.writes), 'same, but not surely written', (true, false)));
      // The nearest of several languages counts.
      expect(lang('es', 'latn-fr'), nearnessIn(cat, 'latn-fr', ['en', 'es', 'ar']).language);
    });
  });

  test('the same alphabet: a word first, letters of the own alphabet only when missed', () {
    for (final (known, track) in [(['en'], 'latn-es'), (['es'], 'latn-fr'), (['fr'], 'latn-it')]) {
      LearningItem? first;
      learn(cat, known, track, strong, seed: 1, sessions: 1, onCard: (_, _, i) => first ??= i);
      expect(first!.isWord, isTrue, reason: track);
      final before = run(known, track, average, before: true), after = run(known, track, average);
      expect(words(after, 5), greaterThan(words(before, 5) * 1.05), reason: track);
      expect(avg(after.map((v) => v.alone.first)), lessThan(avg(before.map((v) => v.alone.first))), reason: track);
    }
  });

  test('a letter the own alphabet lacks is shown in passing, then stands in words', () {
    var last = -99, n = 0;
    final shown = <String, int>{}, inWord = <String>{};
    learn(cat, ['es'], 'latn-fr', strong, seed: 2, sessions: 5, onCard: (_, c, i) {
      n++;
      if (i.isWord) {
        inWord.addAll(i.components.where(shown.containsKey));
      } else if (i.unfamiliar && c.isNew) {
        expect(n - last, greaterThanOrEqualTo(5));
        last = shown[i.stateKey] = n;
      }
    });
    expect(shown, isNotEmpty);
    expect(inWord, isNotEmpty);
  });

  test('a new alphabet: the first word within the first session, and Korean before all', () {
    for (final (known, track) in [(['es'], 'hang'), (['es'], 'cyrl'), (['en'], 'grek'), (['en'], 'arab')]) {
      for (final who in [weak, average, strong]) {
        final r = run(known, track, who, sessions: 5);
        expect(avg(r.map((v) => v.firstWord)), lessThanOrEqualTo(14), reason: '$track ${who.name}');
        // Letters still come first, and most.
        expect(r.every((v) => v.alone.first >= 18), isTrue, reason: '$track ${who.name}');
      }
    }
  });

  test('two letters that only look like a known one are enough at a time', () {
    final begun = <String>{};
    final states = <String, int>{};
    learn(cat, ['en'], 'cyrl', average, seed: 3, sessions: 1, onCard: (_, c, i) {
      if (i.lookalike != Lookalike.falseFriend || i.isWord) return;
      begun.add(i.stateKey);
      if (c.assistance == Assistance.recall) states.update(i.stateKey, (n) => n + 1, ifAbsent: () => 1);
      expect(begun.where((k) => !states.containsKey(k)).length, lessThanOrEqualTo(2));
    });
  });

  test('no flood of reviews, and nothing is forgotten for the speed', () {
    for (final (known, track) in [(['es'], 'latn-fr'), (['es'], 'cyrl'), (['es'], 'hang')]) {
      final before = run(known, track, average, before: true, sessions: 30), after = run(known, track, average, sessions: 30);
      expect(after.map((v) => v.reviews.reduce(math.max)).reduce(math.max), lessThan(cardsPerSession), reason: track);
      expect(avg(after.map((v) => v.wordsKept)), greaterThan(avg(before.map((v) => v.wordsKept)) * 0.95), reason: track);
      expect(avg(after.map((v) => v.lettersKept)), greaterThan(avg(before.map((v) => v.lettersKept)) * 0.93), reason: track);
    }
  });

  test('who cannot write the letters after all is taught them', () {
    // Said to write Latin, but every letter is new to the hand.
    final alone = <String>{};
    final r = practise(paceDeck(cat, ['en'], 'latn-es'), weak,
        seed: 1, sessions: 6, nearness: {'latn-es': nearnessIn(cat, 'latn-es', ['en'])}, onCard: (_, _, i) {
      if (!i.isWord) alone.add(i.stateKey);
    });
    expect(alone.length, greaterThan(10));
    expect(avg(r.alone.skip(1)), greaterThan(8));
  });
}
