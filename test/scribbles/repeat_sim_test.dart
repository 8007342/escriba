// How often a SIMULATED learner meets a sentence again: half an hour with one
// topic, half an hour of changing topics, a week of both, with the app opened
// again in between. The numbers are printed. A sentence with another of its
// words missing is the same sentence here.
import 'dart:convert';

import 'package:escriba/learning/learning.dart';
import 'package:escriba/scribbles/deck.dart';
import 'package:escriba/scribbles/level.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scribble_helpers.dart';

/// A scribble every 25 s.
const _pace = Duration(seconds: 25), _half = 72;

class _Learner {
  _Learner(this.languages, this.from);

  final Map<String, List<ScribbleSentence>> languages;
  final ScribbleTask from;
  final shown = <(DateTime, ScribbleSentence)>[];
  Object? deck, done;
  DateTime now = DateTime(2027, 1, 4, 18);

  /// Opens the app, or comes back to it with other topics, and writes [n].
  void write(int n, {String? picked, Set<String> ticked = const {}}) {
    final d = ScribbleDeck(
      languages: languages,
      ticked: ticked,
      picked: picked,
      level: (l) => ScribbleLevel(ScriptProficiency(script: l, theta: -2.5), from: from),
      deck: jsonDecode(jsonEncode(deck)),
      done: jsonDecode(jsonEncode(done)),
      newSeed: 11,
    );
    for (var i = 0; i < n; i++) {
      final s = d.next(now)!;
      shown.add((now, s));
      if (i % 4 != 3) d.answered(s);
      now = now.add(_pace);
    }
    deck = d.deckJson;
    done = d.doneJson;
  }

  /// The showings whose sentence had been there less than [within] before.
  int again(Duration within) {
    final last = <String, DateTime>{};
    var n = 0;
    for (final (at, s) in shown) {
      final was = last['${s.lang} ${s.full}'];
      if (was != null && at.difference(was) < within) n++;
      last['${s.lang} ${s.full}'] = at;
    }
    return n;
  }
}

/// Small topics, met together or not.
const _topics = ['food', 'chemistry', 'animals', 'crochet_knitting', 'feelings', 'business'];

void main() {
  final all = {for (final l in const ['en', 'es', 'fr', 'ar', 'ja', 'he', 'ko']) l: withSteps(loadShippedSentences(l), const ['en', 'es'])};

  test('a sentence seldom comes back within a session', () {
    // ignore: avoid_print
    void say(String s) => print(s);
    say('sentences met again: one topic for 30 min | topics changed every 5 min | of a week with both (6 × 30 min), within 2 h and within 3 days');
    for (final MapEntry(key: lang, value: l) in all.entries) {
      for (final from in [ScribbleTask.word, ScribbleTask.words, ScribbleTask.sentence]) {
        if (!l.any((s) => s.task == from)) continue;
        // What there is of it: nobody can show more.
        final there = {for (final s in l) if (s.task == from) s.full}.length;
        _Learner learner() => _Learner({lang: l}, from);
        var one = 0, changing = 0;
        for (final t in _topics) {
          final a = learner()
            ..write(_half ~/ 2, picked: t)
            ..write(_half ~/ 2, picked: t);
          one += a.again(const Duration(hours: 2));
        }
        for (var k = 0; k < _topics.length; k++) {
          final b = learner();
          for (var i = 0; i < 6; i++) {
            b.write(_half ~/ 6, picked: i.isEven ? _topics[k] : (i == 3 ? null : _topics[(k + i) % _topics.length]));
          }
          changing += b.again(const Duration(hours: 2));
        }
        final w = learner();
        for (var day = 0; day < 6; day++) {
          final start = w.now;
          for (var i = 0; i < 6; i++) {
            w.write(_half ~/ 6, picked: const ['food', null, 'food', 'animals', 'food', null][i]);
          }
          w.now = start.add(const Duration(days: 1));
        }
        String pct(int n, int of) => '${(100 * n / of).toStringAsFixed(1)} %';
        say('$lang ${from.name.padRight(8)} (${'$there'.padLeft(3)}): ${pct(one, _topics.length * _half)} | ${pct(changing, _topics.length * _half)} | '
            '${pct(w.again(const Duration(hours: 2)), 6 * _half)}, ${pct(w.again(const Duration(days: 3)), 6 * _half)}');
        if (there >= _half) {
          expect(one, 0, reason: '$lang ${from.name}, one topic');
          expect(changing, 0, reason: '$lang ${from.name}, changing topics');
          expect(w.again(const Duration(hours: 2)), 0, reason: '$lang ${from.name}, a week');
        }
      }
    }
  });
}
