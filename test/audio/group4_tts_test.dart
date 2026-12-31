import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/audio/audio.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadUiFonts;

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  group('SpeechScheduler & helpers (4.1)', () {
    test('chunkSpeechText splits long utterances cleanly under 180 chars', () {
      final longText = List.generate(12, (i) => 'Sentence number $i is here for testing chunk limits.').join(' ');
      final chunks = chunkSpeechText(longText);
      expect(chunks.length, greaterThan(2));
      for (final c in chunks) {
        expect(c.length, lessThanOrEqualTo(180));
      }
      expect(chunks.join(' '), longText);
    });

    test('adaptedSpeechRate scales by preset and mastery state', () {
      final slowNew = adaptedSpeechRate(preset: SpeechRateOption.slow, state: learning.MasteryState.newItem);
      final normAcq = adaptedSpeechRate(preset: SpeechRateOption.normal, state: learning.MasteryState.acquired);
      final briskFl = adaptedSpeechRate(preset: SpeechRateOption.brisk, state: learning.MasteryState.fluent);
      expect(slowNew, lessThan(normAcq));
      expect(normAcq, lessThan(briskFl));
      expect(slowNew, greaterThanOrEqualTo(0.65));
      expect(briskFl, lessThanOrEqualTo(1.35));
    });

    test('SampleWordRotator cycles varied positions without repeating back-to-back', () async {
      final cat = await testCatalog();
      final beh = cat.item('arab.beh')!;
      final rot = SampleWordRotator();
      final picks = <SampleWordChoice>[];
      for (var i = 0; i < 4; i++) {
        final p = rot.nextFor(beh);
        expect(p, isNotNull);
        picks.add(p!);
      }
      // Never repeats the same word back-to-back.
      for (var i = 1; i < picks.length; i++) {
        expect(picks[i].text, isNot(picks[i - 1].text));
      }
      // Covers multiple distinct words.
      expect(picks.map((p) => p.text).toSet().length, greaterThanOrEqualTo(3));
      expect(picks.first.inlineGloss, contains(picks.first.text));
    });

    test('letterSoundCue uses explicit curated TTS cue for bare consonants & signs', () async {
      final cat = await testCatalog();
      final beh = cat.item('arab.beh')!;
      expect(letterSoundCue(beh), isNot(beh.glyph), reason: 'uses vocalized carrier');
      final softSign = cat.itemsForScript('cyrl').firstWhere((i) => i.glyph == 'ь');
      expect(letterSoundCue(softSign), isNot(softSign.glyph), reason: 'uses Russian name for silent sign');
    });

    test('StubSpeechService upgradeVoice caches Piper medium model from Hugging Face', () async {
      final stub = StubSpeechService();
      expect(stub.voiceStatus('ar-SA').cached, isFalse);
      final ok = await stub.upgradeVoice('ar-SA', tier: VoiceTier.medium);
      expect(ok, isTrue);
      final st = stub.voiceStatus('ar-SA');
      expect(st.cached, isTrue);
      expect(st.tier, VoiceTier.medium);
      expect(st.backend, SpeechBackend.piper);
      expect(st.huggingFaceModel, contains('rhasspy/piper-voices'));
    });
  });

  group('PracticeController TTS wiring & dictation (4.3–4.4)', () {
    testWidgets('single-letter win plays rotating sample words, shows inline gloss, and obeys mute/letter-sound mode', (
      tester,
    ) async {
      final speech = StubSpeechService();
      final s = await testServices(
        grader: FakeGrader(),
        profile: calibratedProfile(targets: ['arab']),
        speech: speech,
      );
      final vms = await pumpReal(tester, const Size(1280, 800), s);
      final pc = vms.practice as PracticeController;
      pc.setAutoAdvance(false);

      // Present Arabic beh three times and verify varied sample words play.
      final played = <String>[];
      for (var i = 0; i < 3; i++) {
        pc.present(const learning.Card(
          itemId: 'arab.beh',
          script: 'arab',
          assistance: learning.Assistance.copy,
          isNew: false,
          isReview: false,
        ));
        await tester.pump();
        final before = speech.spoken.length;
        await writeStroke(tester, strokeIn(tester, const Key('slot-target-rtl')), start: Duration(seconds: i * 5));
        await tester.tap(find.byKey(const Key('practice-check')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(speech.spoken.length, greaterThan(before), reason: 'sample word plays on legible win');
        played.add(speech.spoken.last.text);
        expect(find.byKey(const Key('feedback-spoken-gloss')), findsOneWidget);
      }
      expect(played[0], isNot(played[1]));
      expect(played[1], isNot(played[2]));

      // Switch to letter-sound mode -> speaks carrier cue instead of sample word.
      pc.setLetterAudioMode(LetterAudioMode.sound);
      pc.present(const learning.Card(
        itemId: 'arab.beh',
        script: 'arab',
        assistance: learning.Assistance.copy,
        isNew: false,
        isReview: false,
      ));
      await tester.pump();
      await writeStroke(tester, strokeIn(tester, const Key('slot-target-rtl')), start: const Duration(seconds: 20));
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(speech.spoken.last.text, letterSoundCue(s.catalog.item('arab.beh')!));

      // Mute suppresses automatic playback completely.
      pc.setTtsMuted(true);
      final mutedBefore = speech.spoken.length;
      pc.present(const learning.Card(
        itemId: 'arab.beh',
        script: 'arab',
        assistance: learning.Assistance.copy,
        isNew: false,
        isReview: false,
      ));
      await tester.pump();
      await writeStroke(tester, strokeIn(tester, const Key('slot-target-rtl')), start: const Duration(seconds: 30));
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(speech.spoken.length, mutedBefore);
    });

    testWidgets('pen-down flushes active audio and word completion auto-pronounces vocalized text', (tester) async {
      final speech = StubSpeechService();
      final s = await testServices(
        grader: FakeGrader(),
        profile: calibratedProfile(targets: ['arab']),
        speech: speech,
      );
      final vms = await pumpReal(tester, const Size(1280, 800), s);
      final pc = vms.practice as PracticeController;
      pc.setAutoAdvance(false);

      final arabWords = s.wordsFor('arab');
      final w = arabWords.firstWhere((e) => e.ttsText != null && e.ttsText!.isNotEmpty, orElse: () => arabWords.first);
      pc.present(learning.Card(
        itemId: w.item.id,
        script: 'arab',
        assistance: learning.Assistance.copy,
        isNew: false,
        isReview: false,
        isWord: true,
      ));
      await tester.pump();

      final cancelsBefore = speech.cancelCount;
      await writeStroke(tester, strokeIn(tester, const Key('slot-target-rtl')), start: Duration.zero);
      expect(speech.cancelCount, greaterThan(cancelsBefore), reason: 'pen-down flushes active audio');

      final spokenBefore = speech.spoken.length;
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(speech.spoken.length, greaterThan(spokenBefore));
      expect(speech.spoken.last.text, w.speakText);
      expect(speech.spoken.last.locale, 'ar-SA');
    });

    testWidgets('a word is spoken with its verdict, on a retry too, and to its end over the next card', (tester) async {
      final speech = StubSpeechService(speakDuration: const Duration(milliseconds: 900));
      final grader = FakeGrader(legible: false);
      final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['arab']), speech: speech);
      final vms = await pumpReal(tester, const Size(1280, 800), s);
      final pc = vms.practice as PracticeController;
      pc.setAutoAdvance(false);
      final w = s.wordsFor('arab').first;
      pc.present(learning.Card(
        itemId: w.item.id,
        script: 'arab',
        assistance: learning.Assistance.copy,
        isNew: false,
        isReview: false,
        isWord: true,
      ));
      await tester.pump();
      const slot = Key('slot-target-rtl');
      await writeStroke(tester, strokeIn(tester, slot), start: Duration.zero);
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(speech.spoken, isEmpty, reason: 'not legible yet');

      // The retry is legible: spoken as soon as it is checked.
      grader.legible = true;
      pc.resetInk();
      await tester.pump();
      await writeStroke(tester, strokeIn(tester, slot), start: const Duration(seconds: 3));
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump(const Duration(milliseconds: 20));
      expect(speech.spoken.map((r) => r.text), [w.speakText]);

      // Moving on and writing does not cut the word short.
      final cancels = speech.cancelCount;
      pc.next();
      await tester.pump(const Duration(milliseconds: 50));
      expect(speech.isSpeaking.value, isTrue);
      expect(speech.cancelCount, cancels);
      await tester.pump(const Duration(seconds: 1));
      expect(speech.isSpeaking.value, isFalse);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('audio-only dictation card auto-plays, hides glyph & transliteration, and replays on tap', (
      tester,
    ) async {
      final speech = StubSpeechService();
      final s = await testServices(
        grader: FakeGrader(),
        profile: calibratedProfile(targets: ['arab']),
        speech: speech,
      );
      final vms = await pumpReal(tester, const Size(1280, 800), s);
      final pc = vms.practice as PracticeController;
      pc.setAutoAdvance(false);

      final w = s.wordsFor('arab').first;
      final before = speech.spoken.length;
      pc.present(learning.Card(
        itemId: w.item.id,
        script: 'arab',
        assistance: learning.Assistance.recall,
        isNew: false,
        isReview: true,
        isWord: true,
        facet: learning.CardFacet.dictation,
      ));
      await tester.pump();

      // Auto-played spoken word on card show.
      expect(speech.spoken.length, greaterThan(before));
      expect(speech.spoken.last.text, w.speakText);

      // Hides target glyph & transliteration; shows replay button.
      expect(find.byKey(const Key('dictation-replay')), findsOneWidget);
      expect(find.byKey(const Key('recall-prompt')), findsOneWidget);
      expect(find.byKey(const Key('target-glyph')), findsNothing);
      if (w.translit.isNotEmpty) {
        expect(find.text(w.translit), findsNothing);
        expect(find.text('sounds like “${w.translit}”'), findsNothing);
      }

      // Tap replay button speaks again.
      final beforeReplay = speech.spoken.length;
      await tester.tap(find.byKey(const Key('dictation-replay')));
      await tester.pump();
      expect(speech.spoken.length, greaterThan(beforeReplay));
    });
  });
}
