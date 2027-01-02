// Progress written by 1.2.1 (commit 4005056, twelve days of a simulated
// average learner of Russian and a strong one of Spanish). There a word was
// hardly ever learned; now most of these are one recall away from it. They must
// not all come for review at once.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/nearness.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/learning/learning.dart';
import 'package:escriba/storage/storage.dart' show MemoryRepository;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import '../learning/variety_sim.dart';
import 'app_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });
  final all = jsonDecode(utf8.decode(gzip.decode(File('test/learning/fixtures/progress_1_2_1.json.gz').readAsBytesSync()))) as Map<String, dynamic>;
  final nextDay = DateTime(2026, 12, 13, 9);

  for (final (script, who) in [('cyrl', average), ('latn-es', strong.writing())]) {
    final json = (all[script] as Map<String, dynamic>).cast<String, Map<String, dynamic>>();
    Map<String, ItemState> load() => {for (final e in json.entries) e.key: ItemState.fromJson(e.value)};
    bool halfLearned(ItemState s) => s.key.startsWith('word.') && s.state == MasteryState.learning && s.progress.recalls > 0;

    test('$script: the app opens the store as it was written', () async {
      expect(load().values.where(halfLearned).length, greaterThan(100), reason: 'the store this is about');
      final repo = MemoryRepository();
      await repo.open();
      await repo.saveProfile(calibratedProfile(targets: [script]));
      for (final e in json.entries) {
        await repo.putItemState(e.key, e.value.cast());
      }
      final s = await testServices(repo: repo);
      final p = PracticeController(s);
      expect(p.plannerCard, isNotNull);
      await pumpEventQueue();
      for (final e in json.entries) {
        final now = jsonDecode(jsonEncode(s.states[e.key]!.toJson())) as Map;
        for (final k in e.value.keys) {
          expect(now[k], e.value[k], reason: '${e.key} $k');
        }
      }
      p.dispose();
    });

    for (final away in [0, 60]) {
      test('$script: no flood of reviews, $away days later', () async {
        final deck = varietyDeck(await testCatalog(), script);
        final start = nextDay.add(Duration(days: away)), stored = load();
        final mine = {for (final i in [...deck.letters, ...deck.words]) i.stateKey};
        // What 1.2.1 itself would have asked that day.
        final owed = stored.values.where((s) => mine.contains(s.key) && s.isDue(start)).length;
        for (var seed = 1; seed <= 3; seed++) {
          final r = practise(deck, who, seed: seed, sessions: 28, stored: stored, start: start, nearness: {script: nearnessIn(await testCatalog(), script, const ['en'])});
          final due = [for (final (l, w) in r.due) l + w];
          expect(due.first, owed);
          // The second round of the first day.
          expect(due[1], lessThanOrEqualTo(owed + 2));
          if (away == 0) expect(due.take(4).reduce(math.max), lessThanOrEqualTo(math.max(owed, 5)), reason: '$due');
          // For ten sessions never more than a round holds. After that the new
          // words come back, of which there are far more now (r4-pace D15):
          // some wait, but never two rounds of them.
          expect(due.take(10).skip(4).reduce(math.max), lessThanOrEqualTo(cardsPerSession), reason: '$due');
          expect(due.skip(10).reduce(math.max), lessThan(2 * cardsPerSession), reason: '$due');
          // The words half learned go on from there and are learned, before the
          // many new ones: hardly any is left behind.
          final half = stored.values.where(halfLearned).map((s) => s.key);
          expect(half.where((k) => r.states[k]!.state.isAcquiredOrBetter).length, greaterThan(half.length * 0.85));
        }
      });
    }
  }
}
