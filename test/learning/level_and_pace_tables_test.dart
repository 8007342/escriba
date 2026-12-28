// Tables of simulated learners (see level_and_pace_sim.dart); only printed.
import 'package:flutter_test/flutter_test.dart';

import 'level_and_pace_sim.dart';

void main() {
  setUpAll(loadDecks);

  test('decks', () {
    for (final d in decks.values) {
      final groups = <String?>{for (final i in d.letters) i.teachingGroup};
      // ignore: avoid_print
      print('${d.script}: ${d.letters.length} letters in ${groups.length} groups, ${d.words.length} words');
    }
  });

  test('simulated learners, one script and three', () {
    final lines = <String>[header];
    for (final who in learners) {
      lines.add(row('${who.name}, no director / cyrl', runs(single, who, directed: false)));
    }
    for (final who in learners) {
      lines.add(row('${who.name} / cyrl', runs(single, who)));
      lines.add(row('${who.name} / cyrl+arab+hebr', runs(several, who)));
    }
    lines.add(row('returning expert, asked / cyrl', runs(single, learners.last, asked: true)));
    lines.add(row('half-knower, asked / cyrl', runs(single, learners[3], asked: true)));
    lines.add(row('patchy knower, asked / cyrl', runs(single, learners[4], asked: true)));
    lines.add(row('quick beginner, 4 rounds/day / cyrl', runs(single, learners[1], roundsPerDay: 4)));
    lines.add(row('quick beginner, two hands / cyrl', runs(single, learners[1], hands: true)));
    lines.add(row('expert, asked, two hands / cyrl', runs(single, learners.last, asked: true, hands: true)));
    lines.add(row('complete beginner / arab', runs(['arab'], learners[0])));
    lines.add(row('complete beginner / hang', runs(['hang'], learners[0])));
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
