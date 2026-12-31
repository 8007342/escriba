import 'package:escriba/learning/reward_backoff.dart';
import 'package:flutter_test/flutter_test.dart';

/// The cards of a day with an effect, for a learner who earns one on all.
List<int> effectsIn(RewardBackoff b, int cards, DateTime day) {
  final out = <int>[];
  for (var i = 1; i <= cards; i++) {
    final plays = b.allowsNext(day);
    b.card(day);
    if (plays) {
      b.effect('glint');
      out.add(i);
    }
  }
  return out;
}

void main() {
  final day = DateTime(2026, 12, 31, 9);

  test('every card beautiful: 3 effects in 30 cards, 5 in 120', () {
    expect(effectsIn(RewardBackoff(), 30, day), [3, 9, 21]);
    expect(effectsIn(RewardBackoff(), 120, day), [3, 9, 21, 45, 93]);
  });

  test('a new local date starts over, whatever was left of the gap', () {
    final b = RewardBackoff();
    effectsIn(b, 50, day);
    expect(b.gap, greaterThan(3));
    expect(effectsIn(b, 30, day.add(const Duration(days: 1))), [3, 9, 21]);
  });

  test('stored between any two cards, the app restarted changes nothing', () {
    var b = RewardBackoff();
    final out = <int>[];
    for (var i = 1; i <= 120; i++) {
      out.addAll([for (final _ in effectsIn(b, 1, day)) i]);
      b = RewardBackoff.fromJson(b.toJson());
    }
    expect(out, [3, 9, 21, 45, 93]);
  });

  test('cards that earn nothing count, and an effect waits for one that does', () {
    final b = RewardBackoff();
    for (var i = 0; i < 40; i++) {
      b.card(day);
    }
    expect(b.gap, 3, reason: 'only an effect changes the gap');
    expect(b.allowsNext(day), isTrue);
    b
      ..card(day)
      ..effect('seal');
    expect((b.gap, b.since), (6, 0));
  });

  test('the fire takes its turn in the same gap', () {
    final b = RewardBackoff()..card(day)..card(day);
    expect(b.allowsNow, isFalse);
    b.card(day);
    expect(b.allowsNow, isTrue);
    b.effect();
    expect(b.shown, isEmpty);
    expect(effectsIn(b, 6, day), [6]);
  });

  test('the effect shown longest ago is next, and one never seen before all', () {
    final b = RewardBackoff()..effect('a')..effect('b')..effect('a');
    expect(b.longestAgo(['a', 'b']), 'b');
    expect(b.longestAgo(['a', 'b', 'c']), 'c');
    expect(b.longestAgo([]), isNull);
  });

  test('damaged settings are a fresh start', () {
    expect(RewardBackoff.fromJson('nonsense').gap, 3);
    expect(RewardBackoff.fromJson(null).toJson(), RewardBackoff().toJson());
  });
}
