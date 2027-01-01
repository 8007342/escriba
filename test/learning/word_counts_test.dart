// How many words a beginner of each language has (only printed), with the words
// of the Scribbles sentences where they are used.
import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/sentence_words.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('words per language', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final lines = ['track     letters  words | with the first 5   10   15   20   30 letters | letters in fewer than 3 words of up to 5 letters'];
    for (final t in cat.tracks) {
      final lang = t.language?.tag, file = File('assets/scribbles/$lang.json');
      final letters = learningItemsFor(cat, t.id);
      final entries = wordEntriesFor(cat, t.id, letters,
          explained: lang == 'ar' || !file.existsSync()
              ? const []
              : wordsOfSentences(parseSentences(file.readAsStringSync()), needsSound: !t.isLatin));
      final words = [for (final w in entries) w.item];
      int having(int n) {
        final known = {for (final l in letters.take(n)) l.stateKey};
        final can = {...known, for (final l in letters) if (l.madeOf.isNotEmpty && l.madeOf.every(known.contains)) l.stateKey};
        return words.where((w) => w.components.every(can.contains)).length;
      }

      final rare = [
        for (final l in letters)
          if (words.where((w) => w.components.length <= 5 && w.components.contains(l.stateKey)).length < 3) cat.item(l.id)!.glyph,
      ];
      lines.add('${t.id.padRight(10)}${'${letters.length}'.padLeft(6)}${'${words.length}'.padLeft(7)} |${' ' * 11}'
          '${[for (final n in [5, 10, 15, 20, 30]) '${having(n)}'.padLeft(5)].join()}         | ${rare.length}: ${rare.join(' ')}');
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  });
}
