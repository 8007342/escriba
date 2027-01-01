// The variety tables (see variety_sim.dart); only printed.
import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/content/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'level_and_pace_sim.dart' show Deck;
import 'variety_sim.dart';

void main() {
  test('variety', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final lines = [varietyHeader];
    for (final s in ['latn-es', 'hebr', 'arab', 'cyrl', 'jpan', 'hans', 'hang', 'deva']) {
      final letters = learningItemsFor(cat, s, understood: const ['en']);
      final deck = Deck(s, letters, [for (final w in wordEntriesFor(cat, s, letters, knownLanguages: const ['en'])) w.item]);
      for (final who in [weak, average, strong]) {
        final f = Forgetter(who.name, learns: who.learns, speed: who.speed, shape: who.shape, slip: who.slip, holds: who.holds, literate: s.startsWith('latn'));
        lines.add(varietyRow(deck, f, [for (var seed = 1; seed <= 8; seed++) practise(deck, f, seed: seed)]));
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
