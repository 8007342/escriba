import 'package:escriba/app/adapters.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_helpers.dart';

/// Nahuatl has no voice: a word never seen cannot be dictated, so it is given
/// to copy, and copying it shows which letters the hand knows.
void main() {
  test('the first Nahuatl words are shown, and lead on to the rest', () async {
    final cat = await testCatalog();
    var now = DateTime.utc(2026, 12, 29, 9);
    final letters = learningItemsFor(cat, 'latn-nah', understood: const ['en']);
    final words = [for (final w in wordEntriesFor(cat, 'latn-nah', letters)) w.item];
    final p = SessionPlanner(
      itemsByScript: {'latn-nah': letters},
      wordsByScript: {'latn-nah': words},
      targets: const ['latn-nah'],
      baseline: Baseline(lettersPerMinute: 60, secondsPerStroke: 0.5),
      states: const {},
      profile: LearnerProfile.adult,
      now: () => now,
      silentScripts: const {'latn-nah'},
    )..startRound(40);
    final seen = <String>{};
    var shown = 0;
    final log = <String>[];
    for (var i = 0; i < 40; i++) {
      final c = p.next();
      if (c == null) break;
      now = now.add(const Duration(seconds: 20));
      log.add('${c.itemId}/${c.assistance.name}/${c.purpose.name}');
      if (c.isWord) {
        if (seen.add(c.itemId)) {
          shown++;
          expect(c.assistance, isNot(Assistance.recall), reason: log.last);
        }
      }
      p.recordOutcome(AttemptOutcome(
        itemId: c.itemId,
        script: c.script,
        level: c.assistance,
        legible: true,
        shapeScore: 0.9,
        duration: const Duration(milliseconds: 1500),
        at: now,
      ));
    }
    printOnFailure(log.join('\n'));
    expect(shown, greaterThan(5), reason: log.join('\n'));
    final known = letters.where((l) => p.states[l.stateKey]?.state.isAcquiredOrBetter ?? false).length;
    expect(known, greaterThan(10));
  });
}
