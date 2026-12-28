import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/content/content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a sign that cannot stand alone is written on a letter', () async {
    final catalog = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final alone = RegExp(r'^\p{M}+$', unicode: true);
    for (final s in catalog.targetScripts) {
      expect([for (final i in catalog.itemsForScript(s.id)) if (alone.hasMatch(i.glyph)) i.id], isEmpty);
    }
    expect(catalog.item('hebr.niqqud_1')!.glyph, 'אַ');
  });

  late Catalog catalog;

  setUpAll(() async {
    catalog = await Catalog.load((f) => File('assets/content/$f').readAsString());
  });

  test('3.1 algorithmic Hangul jamo decomposition unlocks >180 Korean domain words', () {
    expect(decomposeHangulSyllable('한'.runes.first), ['ㅎ', 'ㅏ', 'ㄴ']);
    expect(decomposeHangulSyllable('값'.runes.first), ['ㄱ', 'ㅏ', 'ㅂ', 'ㅅ']);
    expect(decomposeHangulSyllable('A'.runes.first), isNull);

    final letters = learningItemsFor(catalog, 'hang');
    final words = wordEntriesFor(catalog, 'hang', letters);
    expect(words.length, greaterThan(180), reason: 'decomposed Hangul unlocks almost all domain words');
    expect(words.any((w) => w.text == '도서관' || w.text == '커피'), isTrue);
  });

  test('3.2 Devanagari and Chinese early-word dead zones are eliminated', () {
    final devaLetters = learningItemsFor(catalog, 'deva');
    final devaWords = wordEntriesFor(catalog, 'deva', devaLetters);
    final first5Keys = devaLetters.take(5).map((l) => l.stateKey).toSet();
    final earlyDeva = devaWords.where((w) => w.item.components.every(first5Keys.contains)).toList();
    expect(earlyDeva.length, greaterThanOrEqualTo(3), reason: 'first 5 Devanagari items unlock >=3 words');
    expect(catalog.itemsForScript('deva').any((i) => i.glyph == 'कॉ'), isTrue);

    final hansLetters = learningItemsFor(catalog, 'hans');
    final hansWords = wordEntriesFor(catalog, 'hans', hansLetters);
    final first16Keys = hansLetters.take(16).map((l) => l.stateKey).toSet();
    final earlyHans = hansWords.where((w) => w.item.components.every(first16Keys.contains)).toList();
    expect(earlyHans, isNotEmpty, reason: 'interleaved Han strokes+chars unlock early words');
  });

  test('3.3 schema v2 packs have ttsLocale, TTS cues, rotating examples, niqqud, and preserved vocalized/pointed TTS', () {
    for (final p in catalog.packs) {
      // Nahuatl has no voice, and none may stand in for it.
      expect(p.ttsLocale, p.id == 'nah' ? isNull : isNotNull, reason: p.id);
      expect(p.effectiveTtsLocale, contains('-'), reason: p.id);
    }
    // Hebrew niqqud emitted from seed.
    final hebrNiqqud = catalog.itemsForScript('hebr').where((i) => i.kind == 'niqqud').toList();
    expect(hebrNiqqud.length, greaterThanOrEqualTo(10));

    // Arabic & Cyrillic letters have multiple rotating examples with positions.
    final ba = catalog.itemsForScript('arab').firstWhere((i) => i.glyph == 'ب');
    expect(ba.examples.length, greaterThanOrEqualTo(3));
    expect(ba.tts.carrier, isNotNull);

    // WordEntry preserves Arabic vocalized harakat and Russian stressed TTS text.
    final arabWords = wordEntriesFor(catalog, 'arab', learningItemsFor(catalog, 'arab'));
    final bayt = arabWords.firstWhere((w) => w.text == 'بيت');
    expect(bayt.speakText, isNot(equals('بيت')), reason: 'carries harakat for TTS');
    expect(bayt.ipa, '/bajt/');

    final cyrlWords = wordEntriesFor(catalog, 'cyrl', learningItemsFor(catalog, 'cyrl'));
    final mama = cyrlWords.firstWhere((w) => w.text == 'мама');
    expect(mama.speakText, contains('\u0301'), reason: 'carries Russian stress mark for TTS');
  });

  test('3.4 enrichment pack provides polyglot cognate webs, morphLines, phrases, and Tlatoani & Macron cloze scenes', () {
    final e = catalog.enrichment;
    expect(e.cognateGroups.length, greaterThanOrEqualTo(15));

    // Polyglot echoes filter strictly to learner's active scripts.
    final house = e.cognateGroupFor('arab', 'بيت')!;
    final arabHebrEchoes = house.echoesFor(currentScriptId: 'arab', activeScripts: {'arab', 'hebr', 'latn'});
    expect(arabHebrEchoes.map((x) => x.scriptId), contains('hebr'));
    final arabOnlyEchoes = house.echoesFor(currentScriptId: 'arab', activeScripts: {'arab', 'cyrl'});
    expect(arabOnlyEchoes, isEmpty);

    // Every default target script has morphLines, phrases, and clozeScenes.
    for (final s in DefaultSelection.targetScripts) {
      expect(e.morphLinesFor(s), isNotEmpty, reason: 'morphLines for $s');
      expect(e.phrasesFor(s), isNotEmpty, reason: 'phrases for $s');
      expect(e.clozeFor(s), isNotEmpty, reason: 'clozeScenes for $s');
    }
  });
}
