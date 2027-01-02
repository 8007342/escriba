// The tables of openspec/changes/r4-pace/design.md (see pace_sim.dart); only
// printed.
import 'dart:io';

import 'package:escriba/content/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pace_sim.dart';
import 'variety_sim.dart';

void main() {
  test('pairs of languages', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final lines = <String>[];
    for (final before in [true, false]) {
      lines
        ..add(before ? 'BEFORE' : 'AFTER')
        ..add(paceHeader);
      for (final (known, track) in pacePairs) {
        for (final who in [weak, average, strong]) {
          lines.add(paceRow(known, track, who, [for (var seed = 1; seed <= 8; seed++) learn(cat, known, track, who, seed: seed, before: before)]));
        }
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
