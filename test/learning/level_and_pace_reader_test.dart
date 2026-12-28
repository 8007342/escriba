// The planner with a HandReader, for uneven people (see level_and_pace_sim.dart).
import 'package:flutter_test/flutter_test.dart';

import 'level_and_pace_sim.dart';

void main() {
  setUpAll(loadDecks);

  test('uneven people: asked and fixed rules, then read from the hand', () {
    final lines = <String>[header];
    for (final who in learners) {
      for (final scripts in [single, several]) {
        for (final reads in [false, true]) {
          lines.add(row('${reads ? 'READ ' : 'asked'} ${who.name}/${scripts.length}', runs(scripts, who, reads: reads, real: true, maxCards: 600)));
        }
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
