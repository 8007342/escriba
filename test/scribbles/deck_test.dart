import 'dart:convert';

import 'package:escriba/learning/learning.dart';
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/deck.dart';
import 'package:escriba/scribbles/items.dart';
import 'package:escriba/scribbles/level.dart';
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
    ScriptProficiency? as,
    Object? deck,
    Object? done,
  }) => ScribbleDeck(
    languages: languages ?? {'es': es},
    ticked: ticked,
    picked: picked,
    level: as == null ? null : (_) => ScribbleLevel(as),
    // As storage gives it back.
    deck: jsonDecode(jsonEncode(deck)),
    done: jsonDecode(jsonEncode(done)),
    newSeed: 77,
  );

  test('every sentence once, then all again in another order, never twice running', () {
    final d = deal(languages: {'es': es, 'en': en});
    String text(ScribbleSentence s) => '${s.lang} ${s.full}';
    final n = {...es.map(text), ...en.map(text)}.length;
    final first = [for (var i = 0; i < n; i++) text(d.next(_now)!)];
    expect(first.toSet(), hasLength(n));
    final second = [for (var i = 0; i < n; i++) text(d.next(_now)!)];
    expect(second, isNot(first));
    final l = [...first, ...second];
    for (var i = 1; i < l.length; i++) {
      // Those shown longest ago come back first.
      expect(l.sublist(i - 100 < 0 ? 0 : i - 100, i), isNot(contains(l[i])));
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

  test('those not answered yet come back sooner, and a restart changes nothing', () {
    var d = deal(), e = deal();
    for (var i = 0; i < es.length; i++) {
      final s = d.next(_now)!;
      expect(s.id, e.next(_now)!.id);
      if (i.isEven) {
        d.answered(s);
        e.answered(s);
      }
      if (i % 50 == 7) d = deal(deck: d.deckJson, done: d.doneJson);
      expect(d.current!.id, s.id);
    }
    final done = [
      for (var i = 0; i < es.length; i++)
        d.isDone(d.next(_now)!),
    ];
    // Every other one was answered.
    expect(done.where((x) => x).length / done.length, lessThan(0.45));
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

  test('neighbours differ in topic and kind nearly always', () {
    final d = deal(languages: {'es': es, 'en': en});
    final c = [for (var i = 0; i < 200; i++) d.next(_now)!];
    var topic = 0, kind = 0;
    for (var i = 1; i < c.length; i++) {
      if (c[i].lang == c[i - 1].lang && c[i].topics.first == c[i - 1].topics.first) topic++;
      if (c[i].kind == c[i - 1].kind) kind++;
    }
    expect(topic / c.length, lessThan(0.02));
    expect(kind / c.length, lessThan(0.05));
  });

  group('the learner', () {
    ScriptProficiency able(double theta, [double words = 0]) => ScriptProficiency(script: 'latn-es', theta: theta, wordOffset: words);
    List<ScribbleSentence> first(ScriptProficiency p, [int n = 60]) {
      final d = deal(as: p);
      return [for (var i = 0; i < n; i++) d.next(_now)!];
    }

    test('a beginner mostly gets letters, who writes words gets none', () {
      final beginner = first(able(-2.5)).where((s) => s.isLetter).length / 60;
      expect(beginner, inInclusiveRange(0.6, 0.9));
      expect(first(able(2.1)).where((s) => s.isLetter), isEmpty);
      expect(first(able(-2.5, 5)).where((s) => s.isLetter), isEmpty, reason: 'the words decide');
      // Not even when all words of the round were shown.
      expect(first(able(2.1), 400).where((s) => s.isLetter), isEmpty);
    });

    test('stronger learners get longer words and harder sentences', () {
      double mean(Iterable<num> l) => l.reduce((a, b) => a + b) / l.length;
      final weak = first(able(1.7)), strong = first(able(4));
      expect(mean(strong.map((s) => s.level)), greaterThan(mean(weak.map((s) => s.level)) + 1));
      expect(mean(strong.map(answerLength)), greaterThan(mean([for (final s in weak) if (!s.isLetter) answerLength(s)]) + 0.5));
    });

    test('a change counts from the next one on', () {
      var now = able(-2.5);
      final d = ScribbleDeck(languages: {'es': es}, ticked: all, newSeed: 3, level: (_) => ScribbleLevel(now));
      expect([for (var i = 0; i < 10; i++) d.next(_now)!].any((s) => s.isLetter), isTrue);
      now = able(3);
      expect([for (var i = 0; i < 30; i++) d.next(_now)!].any((s) => s.isLetter), isFalse);
    });
  });

  group('topics', () {
    test('a topic that ran out is filled with its neighbours, then with any, before anything comes twice', () {
      const topics = [['chemistry'], ['chemistry', 'cooking'], ['cooking'], ['cooking', 'food'], ['sea'], ['music']];
      final few = [
        for (final (i, t) in topics.indexed)
          for (var k = 0; k < 10; k++) ScribbleSentence(lang: 'es', number: 10 * i + k, id: 'x$i$k', text: 'Uno $i $k {}.', answer: 'dos', topics: t),
      ];
      var d = deal(languages: {'es': few}, picked: 'chemistry');
      final got = [for (var i = 0; i < 60; i++) d.next(_now)!];
      expect(got.take(20).every((s) => s.topics.contains('chemistry')), isTrue);
      expect(got.skip(20).take(20).every((s) => s.topics.first == 'cooking'), isTrue);
      expect(got.toSet(), hasLength(60));
      // After some weeks the topic's own come back first.
      d = deal(languages: {'es': few}, picked: 'chemistry', deck: d.deckJson);
      expect(d.next(_now.add(const Duration(days: 30)))!.topics, contains('chemistry'));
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

    test('what was shown outlasts other topics, other languages and more sentences', () {
      var d = deal(languages: {'es': es.take(300).toList()}, picked: 'food');
      final before = {for (var i = 0; i < 15; i++) d.next(_now)!.full};
      for (final (languages, picked) in [
        ({'es': es.take(300).toList()}, null),
        ({'es': es, 'en': en}, 'food'),
        ({'es': es}, 'cooking'),
        ({'es': es}, 'food'),
      ]) {
        d = deal(languages: languages, picked: picked, deck: d.deckJson, done: d.doneJson);
        expect(d.current, isNull, reason: 'the next one, not the last again');
        for (var i = 0; i < 12; i++) {
          final s = i == 0 ? d.reopen(_now)! : d.next(_now)!;
          expect(before.add(s.full), isTrue, reason: '${s.id} again');
        }
      }
    });

    test('a deck of 1.3.0 keeps what it had shown', () {
      final shown = SentenceSet();
      for (final s in es.take(200)) {
        shown.add(s.number);
      }
      final d = deal(deck: {
        'seed': 5, 'epoch': 2, 'pos': 200, 'key': '1', 'shownAt': _now.millisecondsSinceEpoch, 'last': es[3].id, //
        'shown': {'es': shown.encode()},
      });
      final texts = {for (final s in es.take(200)) s.full};
      for (var i = 0; i < 100; i++) {
        expect(texts, isNot(contains(d.next(_now)!.full)));
      }
    });

    test('a sentence with another word missing waits for the others, and some days', () {
      ScribbleSentence gap(int i, int k) => ScribbleSentence(
        lang: 'es', number: 2 * i + k, id: 'x$i.$k', answer: k == 0 ? 'uno' : 'dos', text: k == 0 ? '{} dos $i' : 'uno {} $i', topics: const ['food']);
      final few = [for (var i = 0; i < 10; i++) for (var k = 0; k < 2; k++) gap(i, k)];
      var d = deal(languages: {'es': few});
      final first = [for (var i = 0; i < 10; i++) d.next(_now)!];
      expect({for (final s in first) s.full}, hasLength(10));
      d = deal(languages: {'es': few}, deck: d.deckJson);
      final later = [for (var i = 0; i < 10; i++) d.next(_now.add(const Duration(days: 4)))!];
      expect({for (final s in [...first, ...later]) s.id}, hasLength(20), reason: 'the other gap of each');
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
