// The words of the Scribbles sentences in the regular cards.
import 'dart:io';

import 'package:escriba/scribbles/model.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/services.dart';

import 'app_helpers.dart';

void main() {
  test('they join once, and only where their sound is sure', () async {
    final asked = <String>[];
    final repo = MemoryRepository();
    await repo.open();
    final s = await AppServices.open(catalog: await testCatalog(), repo: repo);
    final before = s.wordsFor('latn-es').length, arabic = s.wordsFor('arab').length;
    expect(await s.loadSentenceWords('latn-es'), isFalse, reason: 'nothing to read from');
    s.sentencesOf = (lang) async {
      asked.add(lang);
      final f = File('assets/scribbles/$lang.json');
      return f.existsSync() ? parseSentences(f.readAsStringSync()) : null;
    };
    expect(await s.loadSentenceWords('latn-es'), isTrue);
    expect(await s.loadSentenceWords('latn-es'), isFalse);
    expect(s.wordsFor('latn-es').length, greaterThan(before + 200));
    expect(s.wordEntry(s.wordsFor('latn-es').last.item.id), isNotNull);
    expect(await s.loadSentenceWords('arab'), isFalse);
    expect(s.wordsFor('arab'), hasLength(arabic));
    expect(await s.loadSentenceWords('cyrl'), isFalse, reason: 'no Scribbles in Russian');
    expect(asked, ['es', 'ru']);
  });

  test('the practice asks for them, and goes on with its card', () async {
    final s = await testServices(profile: calibratedProfile(targets: ['latn-es']));
    final before = s.wordsFor('latn-es').length;
    s.sentencesOf = (lang) async => parseSentences(File('assets/scribbles/$lang.json').readAsStringSync());
    final p = PracticeController(s), card = p.plannerCard;
    await pumpEventQueue();
    expect(s.wordsFor('latn-es').length, greaterThan(before + 200));
    expect(p.plannerCard, same(card));
    p.dispose();
  });
}
