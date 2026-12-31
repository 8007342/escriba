import 'dart:convert';

import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/deck.dart';
import 'package:escriba/scribbles/items.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scribble_helpers.dart';

final _now = DateTime(2026, 12, 31, 12);

void main() {
  final es = loadShippedSentences('es'), en = loadShippedSentences('en');
  const all = <String>{};

  ScribbleDeck deal({
    Map<String, List<ScribbleSentence>>? languages,
    Set<String> ticked = all,
    String? picked,
    Map<String, int> levels = const {},
    Object? deck,
    Object? done,
  }) => ScribbleDeck(
    languages: languages ?? {'es': es},
    ticked: ticked,
    picked: picked,
    levels: levels,
    // As storage gives it back.
    deck: jsonDecode(jsonEncode(deck)),
    done: jsonDecode(jsonEncode(done)),
    newSeed: 77,
  );

  test('every sentence once, then all again in another order, never twice running', () {
    final d = deal(languages: {'es': es, 'en': en});
    final n = es.length + en.length;
    final first = [for (var i = 0; i < n; i++) d.next(_now)!.id];
    expect(first.toSet(), hasLength(n));
    final second = [for (var i = 0; i < n; i++) d.next(_now)!.id];
    expect(second.toSet(), hasLength(n));
    expect(second, isNot(first));
    expect(second.first, isNot(first.last));
    for (var i = 1; i < 2 * n; i++) {
      final l = [...first, ...second];
      expect(l[i], isNot(l[i - 1]));
    }
  });

  test('a new round never begins with the one just shown, stored or not', () {
    final two = es.take(2).toList();
    var d = deal(languages: {'es': two});
    String? last;
    for (var i = 0; i < 60; i++) {
      final s = d.next(_now)!.id;
      expect(s, isNot(last));
      last = s;
      d = deal(languages: {'es': two}, deck: d.deckJson, done: d.doneJson);
      expect(d.current!.id, s);
    }
  });

  test('those not answered yet come first in a new round; the order holds while answering', () {
    var d = deal();
    final order = [for (final s in d.cards) s.id];
    for (var i = 0; i < es.length; i++) {
      final s = d.next(_now)!;
      expect(s.id, order[i]);
      if (i.isEven) d.answered(s);
      // A restart in the middle changes nothing.
      if (i % 50 == 7) d = deal(deck: d.deckJson, done: d.doneJson, levels: {'es': 4});
    }
    d.next(_now);
    final done = [for (final s in d.cards) d.isDone(s)];
    expect(done.indexOf(true), done.where((x) => !x).length);
  });

  test('the app opened again soon shows the same page, later the next one', () {
    final library = loadShippedLibrary();
    final d = deal();
    d.next(_now);
    final s = d.next(_now)!;
    String page(ScribbleDeck d) => jsonEncode(compose(d.current!, library, testPage('ipad'), d.seed).toJson());
    final again = deal(deck: d.deckJson, done: d.doneJson);
    expect(again.reopen(_now.add(const Duration(minutes: 29)))!.id, s.id);
    expect(page(again), page(d));
    final later = deal(deck: d.deckJson, done: d.doneJson);
    expect(later.reopen(_now.add(const Duration(minutes: 31)))!.id, isNot(s.id));
    expect(later.reopen(_now.add(const Duration(minutes: 31)))!.id, later.current!.id);
    expect(deal().reopen(_now), isNotNull, reason: 'the first time ever');
  });

  test('neighbours differ in topic, kind and blank nearly always', () {
    final c = deal(languages: {'es': es, 'en': en}).cards;
    var topic = 0, kind = 0, blank = 0;
    for (var i = 2; i < c.length; i++) {
      if (c[i].lang == c[i - 1].lang && c[i].topics.first == c[i - 1].topics.first) topic++;
      if (c[i].kind == c[i - 1].kind) kind++;
      if (c[i].isLetter == c[i - 1].isLetter && c[i].isLetter == c[i - 2].isLetter) blank++;
    }
    expect(topic / c.length, lessThan(0.02));
    expect(kind / c.length, lessThan(0.05));
    expect(blank / c.length, lessThan(0.05));
  });

  test('the shuffle leans towards the level', () {
    expect([for (final n in [0, 9, 10, 39, 40, 120, 299, 300]) scribbleLevel(n)], [1, 1, 2, 2, 3, 4, 4, 5]);
    double hard(int level) {
      final c = deal(levels: {'es': level}).cards;
      final third = c.take(c.length ~/ 3).toList();
      return third.where((s) => s.level >= 4).length / third.length;
    }

    expect(hard(1), lessThan(hard(5)));
    expect(hard(1), greaterThan(0), reason: 'harder ones come too');
  });

  group('topics', () {
    test('one small topic is filled with its neighbours', () {
      final small = [...es.where((s) => s.topics.contains('chemistry')).take(12), ...es.where((s) => !s.topics.contains('chemistry'))];
      final got = sentencesFor(small, ticked: {'chemistry'}, level: 2);
      expect(got, hasLength(30));
      expect(got.where((s) => s.topics.contains('chemistry')), hasLength(12));
      final near = {for (final s in got.take(12)) ...s.topics};
      expect(got.skip(12).where((s) => near.contains(s.topics.first)), isNotEmpty);
    });

    test('a topic picked for Scribbles gives only its own', () {
      final d = deal(languages: {'es': es, 'en': en}, ticked: {'music'}, picked: 'business');
      expect(d.cards, isNotEmpty);
      expect(d.cards.every((s) => s.topics.contains('business')), isTrue);
    });

    test('nothing ticked, or nothing there: everything', () {
      expect(sentencesFor(es, ticked: {}), es);
      expect(sentencesFor(es, ticked: {'no_such_topic'}), es);
      expect(deal(picked: 'no_such_topic').cards, hasLength(es.length));
    });

    test('who had ticked every topic before Scribbles gets the new ones', () {
      expect(sentencesFor(es, ticked: topicsBeforeScribbles), es);
      expect(sentencesFor(es, ticked: {...topicsBeforeScribbles}..remove('food')).length, lessThan(es.length));
    });

    test('other topics start a new shuffle and keep what was answered', () {
      final d = deal();
      final s = d.next(_now)!;
      d.answered(s);
      final other = deal(ticked: {'music'}, deck: d.deckJson, done: d.doneJson);
      expect(other.epoch, 1);
      expect(other.current, isNull);
      expect(other.isDone(s), isTrue);
      expect(other.next(_now)!.id, isNot(s.id));
    });

    test('no language, no deck; damaged storage, a new one', () {
      final d = deal(languages: {});
      expect(d.isEmpty, isTrue);
      expect(d.next(_now), isNull);
      expect(deal(deck: {'seed': 'x', 'pos': 4, 'from': 3, 'key': 1}, done: {'es': '%%'}).next(_now), isNotNull);
    });
  });

  test('the last five templates are remembered', () {
    final d = deal();
    for (final t in ['a', 'b', 'c', 'd', 'e', 'f', 'e']) {
      d.showed(t);
    }
    expect(d.recentTemplates, ['e', 'f', 'd', 'c', 'b']);
  });

  test('what an answer counts for', () {
    ScribbleSentence s(String answer, String? item, {bool letter = false}) =>
        ScribbleSentence(lang: 'es', number: 0, id: 'x', text: '{}', answer: answer, item: item, isLetter: letter);
    bool taught(String k) => const {'latin.a', 'word.latn-es.agua'}.contains(k);
    expect(scribbleItemKey(s('a', 'latin.a', letter: true), 'latn-es', taught), 'latin.a');
    expect(scribbleItemKey(s('Agua', 'food.water'), 'latn-es', taught), 'word.latn-es.agua');
    expect(scribbleItemKey(s('tío', null), 'latn-es', taught), isNull);
    expect(scribbleItemKey(s('zapato', 'clothing.shoe'), 'latn-es', taught), isNull);
  });
}
