// Progress written by the engine before nf-pace-and-hands (five days of 45
// cards, Chinese and Russian with some cursive, saved by commit 0a9a26d) keeps
// loading, and no letter or word is worse off for the update.
import 'dart:convert';
import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart' show Clock, baseline, testScheduler;
import 'level_and_pace_sim.dart' show cat, loadDecks;

void main() {
  setUpAll(loadDecks);
  final stored = jsonDecode(File('test/learning/fixtures/progress_before_pace.json').readAsStringSync()) as Map<String, dynamic>;

  for (final script in ['hans', 'cyrl']) {
    Map<String, ItemState> load() => {
      for (final e in (stored[script] as Map<String, dynamic>).entries)
        e.key: ItemState.fromJson(Map<String, dynamic>.from(e.value as Map)),
    };

    SessionPlanner planner(Clock clock, Map<String, ItemState> states, String id) {
      final letters = learningItemsFor(cat, script);
      final hand = ScriptInfo.of(script).secondHand;
      return SessionPlanner(
        itemsByScript: {script: letters},
        wordsByScript: {script: [for (final w in wordEntriesFor(cat, script, letters)) w.item]},
        states: states,
        targets: [script],
        baseline: baseline,
        now: clock.now,
        sessionId: id,
        scheduler: testScheduler(),
        squareScripts: {if (ScriptInfo.of(script).cjk) script},
        hands: {
          if (hand != null)
            script: HandSpec(id: hand.id, shapes: {
              for (final l in letters)
                if (cat.item(l.id)!.glyph case final g when g.runes.length == 1) l.id: ?hand.shapeOf(g),
            }),
        },
      );
    }

    test('$script: every record loads as it was written', () {
      final states = load();
      expect(states.length, greaterThan(20));
      for (final e in (stored[script] as Map<String, dynamic>).entries) {
        final was = Map<String, dynamic>.from(e.value as Map), now = states[e.key]!.toJson();
        for (final k in was.keys) {
          expect(jsonEncode(now[k]), jsonEncode(was[k]), reason: '${e.key} $k');
        }
      }
    });

    test('$script: opening a session changes nothing', () {
      final p = planner(Clock(DateTime.utc(2026, 6, 7, 9)), load(), 'new')..startRound(30);
      p.next();
      expect(p.takeChanged(), isEmpty);
    });

    test('$script: three days of right answers take nothing away', () {
      final before = load();
      var states = load();
      for (var day = 0; day < 3; day++) {
        final clock = Clock(DateTime.utc(2026, 6, 7 + day, 9));
        final p = planner(clock, states, 'n$day');
        for (var i = 0; i < 60; i++) {
          final c = p.next();
          if (c == null) break;
          clock.advance(const Duration(seconds: 15));
          p.recordOutcome(AttemptOutcome(
            itemId: c.itemId,
            script: script,
            level: c.assistance,
            legible: true,
            shapeScore: 0.75,
            duration: const Duration(seconds: 3),
            at: clock.t,
          ));
        }
        states = Map.of(p.states);
      }
      for (final e in before.entries) {
        final now = states[e.key];
        expect(now, isNotNull, reason: e.key);
        expect(now!.state.index, greaterThanOrEqualTo(e.value.state.index), reason: e.key);
      }
      expect(states.values.where((s) => s.state.isAcquiredOrBetter).length,
          greaterThan(before.values.where((s) => s.state.isAcquiredOrBetter).length));
    });
  }
}
