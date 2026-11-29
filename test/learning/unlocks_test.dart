import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final t0 = DateTime.utc(2026, 5, 1, 9);
  const evaluator = UnlockEvaluator();

  // Arabic: first family ا ب ت ث ن ي (6 glyphs), then a second family.
  final arabic = [
    for (final (i, g) in ['alef', 'beh', 'teh', 'theh', 'noon', 'yeh'].indexed)
      item('arab-$g', 'arab', order: i, group: 'family-1'),
    for (final (i, g) in ['jeem', 'hah', 'khah'].indexed)
      item('arab-$g', 'arab', order: 10 + i, group: 'family-2'),
  ];

  Map<String, ItemState> acquire(Iterable<LearningItem> items) => {
        for (final i in items) i.stateKey: acquiredState(i.stateKey, t0),
      };

  group('words', () {
    test('Scenario: words unlock at 5 of 6 glyphs of the first family', () {
      final states = acquire(arabic.take(5));
      expect(evaluator.firstGroupAcquiredShare(arabic, states),
          closeTo(5 / 6, 1e-9));
      final tiers = evaluator.unlockedTiers(
          scriptItems: arabic, states: states, baseline: baseline);
      expect(tiers, containsAll([ContentTier.shortWords, ContentTier.words]));
    });

    test('4 of 6 (67%): short words from the known letters, longer words locked', () {
      final tiers = evaluator.unlockedTiers(
          scriptItems: arabic,
          states: acquire(arabic.take(4)),
          baseline: baseline);
      expect(tiers, {ContentTier.strokes, ContentTier.glyphs, ContentTier.shortWords});
    });

    test('2 letters: no words yet', () {
      final tiers = evaluator.unlockedTiers(
          scriptItems: arabic,
          states: acquire(arabic.take(2)),
          baseline: baseline);
      expect(tiers, {ContentTier.strokes, ContentTier.glyphs});
    });

    test('second-family glyphs do not count toward the first group', () {
      final states = acquire([...arabic.take(4), ...arabic.skip(6)]);
      expect(evaluator.firstGroupAcquiredShare(arabic, states),
          closeTo(4 / 6, 1e-9));
    });

    test('learning (seen) glyphs do not count', () {
      final states = acquire(arabic.take(4));
      states['arab-noon'] = applyAll(
          const ItemState(key: 'arab-noon'), ladder(t0).take(5));
      expect(evaluator.firstGroupAcquiredShare(arabic, states),
          closeTo(4 / 6, 1e-9));
    });

    test('without teaching groups the first 6 items in order are used', () {
      final plain = [for (var i = 0; i < 10; i++) item('x$i', 'cyrl', order: i)];
      expect(evaluator.firstTeachingGroup(plain).map((i) => i.id),
          ['x0', 'x1', 'x2', 'x3', 'x4', 'x5']);
    });
  });

  group('speed tiers', () {
    final states = acquire(arabic.take(6));
    Set<ContentTier> at(double lpm) => evaluator.unlockedTiers(
        scriptItems: arabic,
        states: states,
        baseline: baseline, // 60 letters per minute
        recentLettersPerMinute: lpm);

    test('sentence tiers need ≥ 50% of baseline letters per minute', () {
      expect(at(29), isNot(contains(ContentTier.sentences)));
      expect(at(29), contains(ContentTier.phrases));
      expect(at(30),
          containsAll([ContentTier.sentences, ContentTier.quotes, ContentTier.verses]));
      expect(at(30), isNot(contains(ContentTier.shortParagraphs)));
    });

    test('paragraph tiers need ≥ 70%', () {
      expect(at(41.9), isNot(contains(ContentTier.shortParagraphs)));
      expect(at(42), containsAll([
        ContentTier.shortParagraphs,
        ContentTier.domainParagraphs,
        ContentTier.freeWriting
      ]));
    });

    test('speed alone does not skip the words gate', () {
      final tiers = evaluator.unlockedTiers(
          scriptItems: arabic,
          states: const {},
          baseline: baseline,
          recentLettersPerMinute: 100);
      expect(tiers, {ContentTier.strokes, ContentTier.glyphs});
    });

    test('recent speed is measured from legible recalls by default', () {
      // ladder() recalls take 2 s each → 30 letters per minute = 50%.
      expect(recentLettersPerMinute(arabic, states), closeTo(30, 1e-9));
      final tiers = evaluator.unlockedTiers(
          scriptItems: arabic, states: states, baseline: baseline);
      expect(tiers, contains(ContentTier.sentences));
      expect(tiers, isNot(contains(ContentTier.shortParagraphs)));
    });
  });

  test('Scenario: tier listing shows locked, available or in progress', () {
    final statuses = evaluator.tierStatuses(
        scriptItems: arabic,
        states: acquire(arabic.take(6)),
        baseline: baseline,
        recentLettersPerMinute: 10,
        inProgress: {ContentTier.glyphs});
    expect(statuses.keys, ContentTier.values);
    expect(statuses[ContentTier.strokes], TierStatus.available);
    expect(statuses[ContentTier.glyphs], TierStatus.inProgress);
    expect(statuses[ContentTier.words], TierStatus.available);
    expect(statuses[ContentTier.sentences], TierStatus.locked);
    expect(ContentTier.values, hasLength(12));
  });
}
