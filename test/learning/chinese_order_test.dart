// The first 40 Chinese characters (nf-pace-and-hands D2).
import 'package:escriba/app/adapters.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart' show Clock, baseline, testScheduler;
import 'level_and_pace_sim.dart' show cat, loadDecks;

const _first = {
  'hans': '人大天口日月明我女好你中国一本木林山水火小心手目看见不有上下门车生学十来电字家三',
  'hant': '人大天口日月明我女好你中國一本木林山水火小心手目看見不有上下門車生學十來電字家三',
};

void main() {
  setUpAll(loadDecks);

  for (final script in _first.keys) {
    final order = _first[script]!.split('');

    List<LearningItem> characters() =>
        learningItemsFor(cat, script).where((i) => cat.item(i.id)!.glyph.runes.length == 1 && i.teachingGroup != '$script.strokes').toList();

    test('$script: the first forty, in eight groups of five', () {
      final taught = [for (final i in characters()) if (order.contains(cat.item(i.id)!.glyph)) i]
        ..sort((a, b) => a.order.compareTo(b.order));
      expect([for (final i in taught) cat.item(i.id)!.glyph], order);
      for (final (n, i) in taught.indexed) {
        expect(i.teachingGroup, '$script.g${n ~/ 5 + 1}');
      }
    });

    test('$script: a beginner meets them in that order, and 你好 as soon as both are met', () {
      final letters = learningItemsFor(cat, script);
      final words = wordEntriesFor(cat, script, letters);
      final hello = words.firstWhere((w) => w.item.text == '你好').item.id;
      final clock = Clock(DateTime.utc(2026, 5, 4, 9));
      final p = SessionPlanner(
        config: const PacingConfig(asksNewScripts: false),
        itemsByScript: {script: letters},
        wordsByScript: {script: [for (final w in words) w.item]},
        states: const {},
        targets: [script],
        baseline: baseline,
        now: clock.now,
        sessionId: 's',
        scheduler: testScheduler(),
        squareScripts: {script},
      );
      final met = <String>[];
      int? bothMet, helloAt;
      for (var i = 0; i < 160 && helloAt == null; i++) {
        final c = p.next();
        if (c == null) break;
        if (c.itemId == hello) helloAt = i;
        if (!c.isWord) {
          final g = cat.item(c.itemId)!.glyph;
          // Asked before it was taught: a later group tried out, for someone
          // who gets everything right.
          if (!met.contains(g) && c.assistance != Assistance.recall) met.add(g);
          if (bothMet == null && met.contains('你') && met.contains('好')) bothMet = i;
        }
        clock.advance(const Duration(seconds: 15));
        p.recordOutcome(AttemptOutcome(
          itemId: c.itemId,
          script: script,
          level: c.assistance,
          legible: true,
          shapeScore: 0.8,
          duration: const Duration(seconds: 3),
          at: clock.t,
        ));
      }
      // One place either way, for a word already understood.
      for (final (n, g) in met.take(13).indexed) {
        expect((order.indexOf(g) - n).abs(), lessThanOrEqualTo(1), reason: '$g is number ${n + 1} of $met');
      }
      expect(helloAt, isNotNull, reason: '你好 never came');
      expect(helloAt! - bothMet!, inInclusiveRange(1, 40));
    });
  }
}
