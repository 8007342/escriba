// The variety tables (see variety_sim.dart); only printed.
import 'dart:io';

import 'package:escriba/content/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'variety_sim.dart';

void main() {
  for (final explained in [false, true]) {
    test(explained ? 'with the words of the Scribbles' : 'with the words of the packs', () async {
      final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
      final lines = [varietyHeader];
      for (final MapEntry(key: s, value: lang) in varietyScripts.entries) {
        if (explained && lang == null) continue;
        final deck = varietyDeck(cat, s, explained: explained);
        for (final who in [weak, average, strong]) {
          final f = s.startsWith('latn') ? who.writing() : who;
          lines.add(varietyRow(deck, f, [for (var seed = 1; seed <= 8; seed++) practise(deck, f, seed: seed)]));
        }
      }
      // ignore: avoid_print
      print(lines.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 10)));
  }

  // The words of the packs, so that the planner before r3-variety can be
  // measured with the same file.
  test('two languages', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final lines = [pairHeader];
    for (final (one, two, reads) in varietyPairs) {
      final a = varietyDeck(cat, one, explained: false, understood: [reads]), b = varietyDeck(cat, two, explained: false, understood: [reads]);
      for (final who in [weak, average, strong]) {
        final f = one.startsWith('latn') ? who.writing() : who;
        lines.add(pairRow(a, b, f, [for (var seed = 1; seed <= 8; seed++) practise(a, f, also: b, seed: seed)]));
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 10)));
}
