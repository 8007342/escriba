// Languages that come in a file of their own (docs/research/languages).
import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/content/content.dart';
import 'package:escriba/storage/records.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Catalog cat;
  late List<Language> betas;
  setUpAll(() async {
    cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    betas = [for (final l in cat.languages) if (l.beta) l];
  });

  test('every file is listed, and none is on for a new learner', () {
    final files = {
      for (final f in Directory('assets/content/lang').listSync()) f.uri.pathSegments.last.replaceAll('.json', ''),
    };
    expect(betas.map((l) => l.tag).toSet(), files);
    expect(files, containsAll(['pt', 'it', 'ro', 'hr', 'nah', 'el', 'mk', 'te']));
    for (final l in betas) {
      expect(Profile.defaults().targetScripts, isNot(contains(l.trackId)));
      expect(l.explains, isFalse);
    }
  });

  test('each has letters in teaching order and words to write', () {
    for (final l in betas) {
      final letters = learningItemsFor(cat, l.trackId);
      final words = wordEntriesFor(cat, l.trackId, letters);
      expect(letters.length, greaterThan(15), reason: l.tag);
      expect(letters.every((i) => i.teachingGroup != null), isTrue, reason: l.tag);
      expect(words.length, greaterThan(50), reason: l.tag);
      final info = ScriptInfo.of(l.trackId);
      expect(info.iso, isNot('Zyyy'), reason: l.tag);
      if (info.id == 'cyrl') expect(info.secondHand, isNull, reason: '${l.tag}: the Russian cursive is Russian');
      for (final w in words) {
        expect(w.meanings['en'], isNotEmpty, reason: '${l.tag} ${w.text}');
        expect(w.item.components.length, inInclusiveRange(2, 7), reason: '${l.tag} ${w.text}');
      }
    }
  });

  test('a letter learned in one language is known in the next', () {
    Map<String, String> keys(String track) => {
      for (final i in learningItemsFor(cat, track)) cat.item(i.id)!.glyph: i.stateKey,
    };
    expect(keys('latn-pt')['a'], keys('latn-fr')['a']);
    expect(keys('latn-pt')['é'], keys('latn-es')['é']);
    expect(keys('cyrl-mk')['ж'], keys('cyrl')['ж']);
    expect(keys('cyrl-mk')['ќ'], startsWith('mk.'));
    expect(keys('latn-ro')['ș'], startsWith('ro.'));
  });

  test('letters the learner already writes come first, new ones are marked', () {
    final pt = learningItemsFor(cat, 'latn-pt', understood: const ['en']);
    final firstNew = pt.indexWhere((i) => i.unfamiliar);
    expect(firstNew, greaterThan(20));
    expect(pt.skip(firstNew).every((i) => i.unfamiliar), isTrue);
    expect(pt.where((i) => i.unfamiliar).map((i) => cat.item(i.id)!.glyph), contains('ã'));
    for (final (track, own) in [('latn-ro', 'ș'), ('latn-hr', 'š'), ('latn-nah', 'ā')]) {
      final items = learningItemsFor(cat, track, understood: const ['en', 'es', 'fr']);
      expect(items.where((i) => i.unfamiliar).map((i) => cat.item(i.id)!.glyph), contains(own), reason: track);
    }
  });

  test('words borrow their meanings from the topics', () {
    final el = wordEntriesFor(cat, 'grek', learningItemsFor(cat, 'grek'));
    final water = el.firstWhere((w) => w.domainId == 'food' && w.meanings['en'] == 'water');
    expect(water.text, 'νερό');
    expect(water.meanings['es'], 'agua');
    expect(water.translit, isNotEmpty);
  });

  test('no voice of another language reads Nahuatl', () {
    expect(cat.trackOf('nah')!.hasVoice, isFalse);
    expect(cat.trackOf('pt')!.hasVoice, isTrue);
  });
}
