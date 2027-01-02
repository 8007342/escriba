// Pace by distance (openspec/changes/r4-pace): the SIMULATED learners of
// variety_sim.dart on pairs of languages. They write the letters of the own
// alphabet, need to see a letter shared with another script once, and learn
// its false friends half as fast. Nobody here is a real person.
//
// Printed by pace_tables_test.dart; held by pace_test.dart.
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/nearness.dart';
import 'package:escriba/app/sentence_words.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:escriba/scribbles/model.dart' show parseSentences;

import 'level_and_pace_sim.dart' show Deck;
import 'variety_sim.dart';

/// Languages understood, and the track learned.
const pacePairs = [
  (['en'], 'latn-es'),
  (['es'], 'latn-fr'),
  (['fr'], 'latn-it'),
  (['es'], 'cyrl'),
  (['en'], 'grek'),
  (['en'], 'arab'),
  (['es'], 'hang'),
  (['en'], 'hebr'),
  (['en'], 'deva'),
  (['en'], 'telu'),
  (['en'], 'jpan'),
  (['en'], 'hans'),
  (['ru'], 'cyrl-mk'),
  (['en', 'ru'], 'grek'),
  (['zh-Hans'], 'hant'),
  (['en', 'es', 'fr'], 'hang'),
];

/// As in the app: the words of the course, and those the Scribbles explain.
Deck paceDeck(Catalog cat, List<String> understood, String track) {
  final letters = learningItemsFor(cat, track, understood: understood);
  final t = cat.track(track)!;
  final sentences = File('assets/scribbles/${t.language?.tag}.json');
  final explained = t.language?.tag != 'ar' && sentences.existsSync() ? wordsOfSentences(parseSentences(sentences.readAsStringSync()), needsSound: !t.isLatin) : const <SentenceWord>[];
  return Deck(track, letters, [for (final w in wordEntriesFor(cat, track, letters, knownLanguages: understood, explained: explained)) w.item]);
}

/// Whether the learner of [track] writes its alphabet already.
bool writesIt(Catalog cat, List<String> understood, String track) =>
    understood.any((l) => cat.language(l)?.writingSystem == cat.track(track)!.writingSystem);

/// Words need the repetitions of 1.3.0.
const roundOne = PacingConfig(atSight: false);

/// [before]: as 1.3.0 did it, for the same people: no nearness, and only Latin
/// letters are taken for written already.
Variety learn(Catalog cat, List<String> understood, String track, Forgetter who, {required int seed, int sessions = 30, bool before = false, PacingConfig config = const PacingConfig(), bool meanings = true, void Function(int session, Card card, LearningItem item)? onCard}) =>
    practise(paceDeck(cat, understood, track), writesIt(cat, understood, track) ? who.writing() : who,
        seed: seed, sessions: sessions, shapes: true, onCard: onCard, meanings: meanings, config: before ? roundOne : config,
        report: before && !cat.track(track)!.isLatin ? SelfReport.never : null,
        nearness: before ? const {} : {track: nearnessIn(cat, track, understood)});

/// card: the first word is this card of the first session (or later: 31 is the
/// first of the second). alone: letters asked alone in session 1, and in 2 to
/// 5 on average. words: different ones met by sessions 1, 5, 10 and 30. wacq:
/// words learned after 30. rev: cards on what was due per session, 2 to 10 and
/// 11 to 30 (most in one). kept: letters and words still written a week later.
const paceHeader = 'understands  learns   learner  | card | alone1  2-5 | words1    5   10   30  wacq | rev2-10  11-30 (most) | words now  a week later';

String paceRow(List<String> understood, String track, Forgetter who, List<Variety> r) {
  String n(num v, int w) => v.round().toString().padLeft(w);
  double at(List<int> Function(Variety) f, int s) => avg(r.map((v) => f(v)[s - 1]));
  double over(List<int> Function(Variety) f, int a, int b) => avg(r.map((v) => avg(f(v).sublist(a - 1, b))));
  return '${understood.join('+').padRight(12)} ${track.padRight(8)} ${who.name.padRight(8)} |${n(avg(r.map((v) => v.firstWord)), 5)} |'
      '${n(at((v) => v.alone, 1), 7)}${n(over((v) => v.alone, 2, 5), 5)} |'
      '${n(at((v) => v.wordsBy, 1), 7)}${n(at((v) => v.wordsBy, 5), 5)}${n(at((v) => v.wordsBy, 10), 5)}${n(at((v) => v.wordsBy, 30), 5)}${n(avg(r.map((v) => v.wordsAcquired)), 6)} |'
      '${over((v) => v.reviews, 2, 10).toStringAsFixed(1).padLeft(8)}${over((v) => v.reviews, 11, 30).toStringAsFixed(1).padLeft(7)}${n(r.map((v) => v.reviews.reduce(math.max)).reduce(math.max), 7)} |'
      '${n(avg(r.map((v) => v.wordsNow)), 10)}${n(avg(r.map((v) => v.wordsKept)), 14)}';
}
