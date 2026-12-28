// The small personal model (openspec change reads-your-hand).
import 'dart:convert';

import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart' show Clock, baseline, testScheduler;

LetterEvidence ev({double ease = 0, double shown = 1, double prompt = 0, double recalled = 0, double missed = 0, double script = 0}) =>
    LetterEvidence(shown: shown, ease: ease, promptness: prompt, family: 0, lookalike: 0, strokes: 0, recalled: recalled, missed: missed, script: script);

void main() {
  group('HandReader', () {
    test('ease, promptness and success raise the chance; misses lower it', () {
      final h = HandReader();
      final c = h.chance(ev());
      expect(h.chance(ev(ease: 1)), greaterThan(c));
      expect(h.chance(ev(prompt: 1)), greaterThan(c));
      expect(h.chance(ev(recalled: 1)), greaterThan(c));
      expect(h.chance(ev(missed: 2)), lessThan(c));
    });

    test('it learns what tells for this learner', () {
      // For this learner quick writing says nothing: they copy at speed.
      final h = HandReader();
      final before = h.chance(ev(ease: 1.5));
      for (var i = 0; i < 80; i++) {
        h.learnRecall('cyrl', ev(ease: 1.5), came: false);
      }
      expect(h.chance(ev(ease: 1.5)), lessThan(before - 0.3));
      expect(h.skillIn('cyrl'), lessThan(-0.5));
      expect(h.skillIn('arab'), 0, reason: 'nothing known about another script');
    });

    test('ease is measured against the learner, not against others', () {
      final slow = HandReader(), quick = HandReader();
      for (var i = 0; i < 60; i++) {
        slow.learnTempo(2, 2500);
        quick.learnTempo(0.6, 500);
      }
      expect(slow.easeOf(1.2), greaterThan(0.5));
      expect(quick.easeOf(1.2), lessThan(-0.5));
      expect(slow.patience, greaterThan(quick.patience));
      expect(slow.patience, lessThanOrEqualTo(const Duration(seconds: 7)));
      expect(quick.patience, greaterThanOrEqualTo(const Duration(milliseconds: 2200)));
    });

    test('the pace follows the writing, and one odd letter hardly moves it', () {
      final h = HandReader();
      expect(h.paced(baseline).secondsPerStroke, baseline.secondsPerStroke);
      h.learnPace(100);
      expect(h.paced(baseline).secondsPerStroke / baseline.secondsPerStroke, lessThan(1.35));
      final g = HandReader();
      for (var i = 0; i < 80; i++) {
        g.learnPace(2);
      }
      expect(g.paced(baseline).secondsPerStroke / baseline.secondsPerStroke, closeTo(2, 0.15));
      expect(g.paced(baseline).lettersPerMinute / baseline.lettersPerMinute, closeTo(0.5, 0.05));
    });

    test('kept as JSON; anything unreadable starts afresh', () {
      final h = HandReader()
        ..learnTempo(0.7, 800)
        ..learnRecall('cyrl', ev(ease: 1), came: true)
        ..learnPace(1.4);
      final back = HandReader.fromJson(jsonDecode(jsonEncode(h.toJson())));
      expect(back.toJson(), h.toJson());
      expect(back.chance(ev(ease: 1)), h.chance(ev(ease: 1)));
      for (final bad in [null, 3, 'x', {}, {'v': 1, 'w': [1, 2]}, {...h.toJson(), 'v': 9}, {...h.toJson(), 'pace': 'x'}]) {
        expect(HandReader.fromJson(bad).toJson(), HandReader().toJson(), reason: '$bad');
      }
    });
  });

  group('planner with a reader', () {
    late Clock clock;
    setUp(() => clock = Clock(DateTime(2026, 12, 1, 9)));

    List<LearningItem> letters(int n) => [
          for (var i = 0; i < n; i++)
            LearningItem(id: 'l$i', script: 'cyrl', strokeCount: 2, teachingGroup: 'g${i ~/ 5}', order: i),
        ];

    SessionPlanner planner({HandReader? reader, int n = 25, List<LearningItem> words = const []}) => SessionPlanner(
          itemsByScript: {'cyrl': letters(n)},
          wordsByScript: {'cyrl': words},
          states: const {},
          proficiency: {'cyrl': ScriptProficiency.fromReport('cyrl', SelfReport.never)},
          targets: const ['cyrl'],
          baseline: baseline,
          now: clock.now,
          scheduler: testScheduler(),
          reader: reader,
        )..startRound(60);

    void answer(SessionPlanner p, Card c, {bool legible = true, bool waited = false, double pace = 1, int latency = 800}) {
      clock.advance(const Duration(seconds: 15));
      p.recordOutcome(AttemptOutcome(
        itemId: c.itemId,
        script: c.script,
        level: waited ? Assistance.trace : c.assistance,
        legible: legible,
        shapeScore: 0.9,
        duration: Duration(milliseconds: (pace * 2 * baseline.secondsPerStroke * 1000).round()),
        at: clock.t,
        initiationLatencyMs: waited ? 3500 : latency,
      ));
    }

    test('a new script opens with a letter shown, not with a question', () {
      final c = planner(reader: HandReader()).next()!;
      expect((c.isProbe, c.assistance), (false, Assistance.trace));
    });

    test('ease opens the letters further on; effort does not', () {
      int? probeAfter(double pace, int latency) {
        final p = planner(reader: HandReader());
        for (var n = 0; n < 12; n++) {
          final c = p.next()!;
          if (c.isProbe) return n;
          answer(p, c, pace: pace, latency: latency, waited: pace > 1 && c.assistance == Assistance.recall);
        }
        return null;
      }

      expect(probeAfter(0.6, 400), isNotNull);
      expect(probeAfter(0.6, 400), lessThanOrEqualTo(5));
      expect(probeAfter(2.2, 2200), isNull);
    });

    test('a stubborn letter comes back now and then and holds up no other', () {
      final p = planner(reader: HandReader());
      const hard = 'l0';
      var met = <String>{}, lastSeen = -100, sinceStubborn = <int>[];
      for (var n = 0; n < 60; n++) {
        final c = p.next();
        if (c == null) break;
        met.add(c.itemId);
        if (c.itemId == hard) {
          if (p.isStubborn(hard)) sinceStubborn.add(n - lastSeen);
          lastSeen = n;
          answer(p, c, waited: c.assistance == Assistance.recall, pace: 1.8, latency: 1800);
        } else {
          answer(p, c);
        }
      }
      expect(p.isStubborn(hard), isTrue);
      expect(met.length, greaterThanOrEqualTo(12), reason: 'the others go on');
      expect(sinceStubborn, isNotEmpty, reason: 'it is not forgotten');
      expect(sinceStubborn.every((g) => g >= 4), isTrue, reason: '$sinceStubborn');
    });

    test('letters that open a word the learner understands come first', () {
      final word = LearningItem(id: 'w', script: 'cyrl', strokeCount: 6, order: 300000,
          components: const ['l3', 'l4'], familiarity: 1);
      List<String> firsts(List<LearningItem> words) {
        final p = planner(reader: HandReader(), words: words);
        final out = <String>[];
        while (out.length < 4) {
          final c = p.next()!;
          if (!out.contains(c.itemId)) out.add(c.itemId);
          answer(p, c, pace: 1.3, latency: 1300, waited: c.assistance == Assistance.recall);
        }
        return out;
      }

      expect(firsts([word]), containsAll(['l3', 'l4']));
      expect(firsts(const []), isNot(containsAll(['l3', 'l4'])));
    });
  });
}
