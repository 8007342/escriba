import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

/// Two languages that share letters but teach them in different groups: the
/// planner once looked up a letter's group of one language in the other, and
/// stopped with a RangeError in the middle of a round.
void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  for (final pair in const [
    ['latn-fr', 'latn-it'],
    ['latn-en', 'latn-hr'],
    ['latn-es', 'latn-pt'],
    ['latn-fr', 'latn-ro'],
    ['cyrl', 'cyrl-mk'],
  ]) {
    test('${pair.join(' and ')} together', () async {
      final tracks = [for (final t in (await testCatalog()).tracks) t.id];
      expect(tracks, containsAll(pair));
      final s = await testServices(profile: calibratedProfile(targets: pair));
      addTearDown(s.dispose);
      for (final right in const [1.0, 0.9]) {
        final dice = math.Random(1);
        var now = DateTime.utc(2027, 1, 1, 9);
        var states = <String, ItemState>{};
        var prof = {for (final t in pair) t: ScriptProficiency.fromReport(t, SelfReport.never)};
        var cards = 0;
        for (var round = 0; round < 10; round++) {
          final p = SessionPlanner(
            itemsByScript: {for (final t in pair) t: s.itemsFor(t)},
            wordsByScript: {for (final t in pair) t: [for (final w in s.wordsFor(t)) w.item]},
            proficiency: prof,
            states: states,
            targets: pair,
            baseline: s.plainBaseline,
            reader: s.handReader,
            director: Director(),
            now: () => now,
            hands: {for (final t in pair) t: ?s.handSpec(t)},
            squareScripts: {for (final t in pair) if (ScriptInfo.of(t).cjk) t},
          )..startRound(30);
          for (var k = 0; k < 30; k++) {
            final c = p.next();
            if (c == null) break;
            cards++;
            now = now.add(const Duration(seconds: 8));
            final ok = dice.nextDouble() < right;
            p.recordOutcome(AttemptOutcome(
              itemId: c.itemId,
              script: c.script,
              level: c.assistance,
              legible: ok,
              shapeScore: ok ? 0.9 : 0.4,
              duration: const Duration(milliseconds: 1500),
              at: now,
              initiationLatencyMs: 700,
            ));
          }
          states = Map.of(p.states);
          prof = Map.of(p.proficiency);
          now = now.add(const Duration(hours: 8));
        }
        expect(cards, greaterThan(100));
      }
    });
  }
}
