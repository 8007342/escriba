import 'dart:convert';

import 'package:escriba/learning/learning.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final t0 = DateTime.utc(2026, 3, 1, 9);

  group('grade mapping', () {
    test('Again = illegible', () {
      expect(gradeFor(rec(Assistance.recall, t0, legible: false)),
          fsrs.Rating.again);
    });
    test('Hard = legible but slower than 1.5×', () {
      expect(gradeFor(rec(Assistance.recall, t0, ratio: 1.6)), fsrs.Rating.hard);
      expect(gradeFor(rec(Assistance.recall, t0, ratio: 3.0)), fsrs.Rating.hard);
    });
    test('Good = legible within 1.5×', () {
      expect(gradeFor(rec(Assistance.recall, t0, ratio: 1.5)), fsrs.Rating.good);
      expect(gradeFor(rec(Assistance.recall, t0, ratio: 1.2)), fsrs.Rating.good);
      expect(gradeFor(rec(Assistance.recall, t0, ratio: 0.9, shape: 0.85)),
          fsrs.Rating.good, reason: 'fast but shape < 0.9');
    });
    test('Easy = within 1.0× and shape ≥ 0.9', () {
      expect(gradeFor(rec(Assistance.recall, t0, ratio: 1.0, shape: 0.9)),
          fsrs.Rating.easy);
    });
  });

  group('FSRS integration', () {
    ItemState mastered() => applyAll(const ItemState(key: 'k'), [
          ...ladder(t0),
          rec(Assistance.recall, t0.add(const Duration(days: 3)), session: 'b'),
          rec(Assistance.recall, t0.add(const Duration(days: 6)), session: 'c'),
        ]);

    test('Scenario: failed review is scheduled sooner than a passed one', () {
      final m = mastered();
      expect(m.state.index, greaterThanOrEqualTo(MasteryState.mastered.index));
      final at = m.due!.add(const Duration(hours: 1));
      final failed = m.record(rec(Assistance.recall, at, legible: false),
          scheduler: testScheduler());
      final passed =
          m.record(rec(Assistance.recall, at), scheduler: testScheduler());
      expect(failed.due!.isBefore(passed.due!), isTrue);
      expect(failed.due!.difference(at.toUtc()),
          lessThan(const Duration(days: 1)));
      expect(passed.due!.difference(at.toUtc()),
          greaterThan(const Duration(days: 1)));
    });

    test('only recall-level attempts update the card', () {
      final m = mastered();
      final at = m.due!;
      for (final level in [
        Assistance.demo,
        Assistance.trace,
        Assistance.copy,
        Assistance.coverWriteCompare,
        Assistance.free
      ]) {
        final after = m.record(rec(level, at), scheduler: testScheduler());
        expect(after.card!.toMap(), m.card!.toMap(), reason: level.name);
      }
      final recalled =
          m.record(rec(Assistance.recall, at), scheduler: testScheduler());
      expect(recalled.card!.lastReview, at.toUtc());
    });

    test('learning-stage recalls do not create a card', () {
      final s = applyAll(const ItemState(key: 'k'), ladder(t0).take(9));
      expect(s.state, MasteryState.learning);
      expect(s.card, isNull);
    });

    test('Easy schedules further out than Hard', () {
      final m = mastered();
      final at = m.due!.add(const Duration(hours: 1));
      final easy = m.record(rec(Assistance.recall, at, ratio: 0.8),
          scheduler: testScheduler());
      final hard = m.record(rec(Assistance.recall, at, ratio: 2.5),
          scheduler: testScheduler());
      expect(easy.due!.isAfter(hard.due!), isTrue);
    });

    test('records the interval after a review', () {
      final m = mastered();
      expect(m.recent.last.intervalDays, isNotNull);
      expect(m.recent.last.intervalDays, greaterThan(0));
    });

    test('card JSON survives jsonEncode/jsonDecode', () {
      final m = mastered();
      final back = ItemState.fromJson(
          jsonDecode(jsonEncode(m.toJson())) as Map<String, dynamic>);
      expect(back.card!.toMap(), m.card!.toMap());
      expect(stableCardId('arab:beh'), stableCardId('arab:beh'));
      expect(stableCardId('arab:beh'), isNot(stableCardId('arab:teh')));
    });
  });
}
