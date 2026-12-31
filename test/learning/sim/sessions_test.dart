// Whole sessions of a quick, a steady and a struggling learner in Chinese,
// Arabic and Latin, against what the engine before nf-pace-and-hands gave
// them (0a9a26d, the same learners and seeds). The numbers of both are in
// openspec/changes/nf-pace-and-hands/design.md.
import 'package:flutter_test/flutter_test.dart';

import '../level_and_pace_sim.dart';
import 'sessions.dart';

/// Before: different and most frequent item in the first 40 cards; letters
/// met in ten days; % of cards whose item came within the four before; %
/// failed.
const _before = {
  'hans quick': (13.5, 5.7, 63.7, 10.7, 7.9),
  'hans steady': (10.3, 6.8, 46.3, 9.7, 11.7),
  'hans struggling': (9.0, 8.3, 26.2, 15.2, 20.1),
  'arab quick': (13.5, 5.8, 32.0, 3.9, 6.9),
  'arab steady': (10.5, 6.3, 32.0, 5.2, 11.2),
  'arab struggling': (9.2, 8.3, 24.7, 13.0, 20.9),
  'latn-es quick': (12.3, 6.0, 33.0, 3.6, 5.8),
  'latn-es steady': (10.0, 7.0, 33.0, 7.2, 12.4),
  'latn-es struggling': (8.8, 8.3, 25.8, 14.3, 20.8),
};

void main() {
  setUpAll(loadDecks);

  for (final script in simScripts) {
    test('$script: more that is new, less of the same', () {
      for (final who in [quick, steady, struggling]) {
        final name = '$script ${who.name}';
        final l = [for (var seed = 1; seed <= 6; seed++) watch(decks[script]!, who, seed: seed)];
        // ignore: avoid_print
        print('$seenHeader\n${seenRow(name, l)}');
        final (different, most, letters, soon, failed) = _before[name]!;
        expect(meanOf(l, (s) => s.different40), greaterThan(different), reason: name);
        expect(meanOf(l, (s) => s.most40), lessThan(most), reason: name);
        expect(meanOf(l, (s) => s.letters), greaterThanOrEqualTo(letters), reason: name);
        expect(meanOf(l, (s) => 100 * s.soonAgain / s.cards), lessThan(soon), reason: name);
        // Nobody is flooded.
        expect(meanOf(l, (s) => 100 * s.failed / s.cards), lessThanOrEqualTo(failed + 3), reason: name);
        expect(meanOf(l, (s) => s.openAtOnce), lessThanOrEqualTo(15), reason: name);
        if (who == struggling) expect(meanOf(l, (s) => s.newInDay), lessThanOrEqualTo(12), reason: name);
      }
    }, timeout: const Timeout(Duration(minutes: 4)));
  }

  test('the bars of design D3, Chinese, 300 cards', () {
    for (final (name, shape, slip, bar, failed) in [
      ('plain writing', .70, .04, 45, 6.9),
      ('refused 15%', .70, .15, 30, 17.6),
    ]) {
      final who = Learner(name, learnRate: 0.70, speed: 1.0, shape: shape, slip: slip, overnight: 0.95);
      final r = [for (var s = 1; s <= 12; s++) run([decks['hans']!], who, seed: s, reads: true, real: true, maxCards: 300)];
      // ignore: avoid_print
      print('$name: ${mean(r, (x) => x.introducedAt300)} met, ${mean(r, (x) => x.failed) / 3}% failed');
      expect(mean(r, (x) => x.introducedAt300), greaterThanOrEqualTo(bar), reason: name);
      expect(mean(r, (x) => x.failed) / 3, lessThanOrEqualTo(failed + 2), reason: name);
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}
