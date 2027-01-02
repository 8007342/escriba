// The tables of openspec/changes/r4-pace/design.md (see pace_sim.dart); only
// printed.
import 'dart:io';

import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pace_sim.dart';
import 'variety_sim.dart';

const trades = [
  ('two recalls for every word', roundOne),
  ('one for near words only', PacingConfig(sightFrom: 0.6)),
  ('back after 3 and 8 days', PacingConfig(sightDays: 3, sightNearDays: 8)),
  ('back after 5 and 15 days (chosen)', PacingConfig()),
  ('back after 8 and 20 days', PacingConfig(sightDays: 8, sightNearDays: 20, sightMostDays: 30)),
  ('reviews never more than a third', PacingConfig(waitingAtMost: 1000)),
  ('reviews always first', PacingConfig(waitingAtMost: 0)),
];

void main() {
  test('pairs of languages', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final lines = <String>[];
    for (final (name, before, config) in [('BEFORE', true, roundOne), ('WORDS FIRST', false, roundOne), ('AFTER', false, const PacingConfig())]) {
      lines
        ..add(name)
        ..add(paceHeader);
      for (final (known, track) in pacePairs) {
        for (final who in [weak, average, strong]) {
          lines.add(paceRow(known, track, who, [for (var seed = 1; seed <= 8; seed++) learn(cat, known, track, who, seed: seed, before: before, config: config)]));
        }
      }
    }
    // What the speed costs, over twice the time.
    lines.add('\nTRADE: words by 10, 30 and 60; reviews a session 11-30, 31-60; words known after 30 and after 60; due after 60');
    for (final (known, track) in pacePairs.take(2)) {
      for (final who in [weak, average, strong]) {
        for (final (name, config) in trades) {
          final r = [for (var seed = 1; seed <= 4; seed++) learn(cat, known, track, who, seed: seed, sessions: 60, config: config)];
          String n(num Function(Variety v) f) => avg(r.map(f)).round().toString().padLeft(5);
          lines.add('$track ${who.name.padRight(8)} ${name.padRight(34)}${n((v) => v.wordsBy[9])}${n((v) => v.wordsBy[29])}${n((v) => v.wordsBy[59])} |'
              '${n((v) => avg(v.reviews.skip(10).take(20)))}${n((v) => avg(v.reviews.skip(30)))} |${n((v) => v.nowBy[29])}${n((v) => v.nowBy[59])} |${n((v) => v.due.last.$2)}');
        }
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
