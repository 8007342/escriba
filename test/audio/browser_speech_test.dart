import 'dart:async';

import 'package:escriba/audio/browser_speech.dart';
import 'package:escriba/audio/speech_service.dart';
import 'package:escriba/audio/spoken.dart';
import 'package:escriba/audio/spoken_tracker.dart';
import 'package:escriba/audio/voice_choice.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_synth.dart';

const _es = BrowserVoice(name: 'Mónica', lang: 'es-ES');
const _es2 = BrowserVoice(name: 'Paulina', lang: 'es-MX');
const _en = BrowserVoice(name: 'Samantha', lang: 'en-US', isDefault: true);
const _gato = SpeechRequest(text: 'El gato blanco duerme.', locale: 'es-ES', fallbackLocales: ['es-MX', 'es']);

void main() {
  late FakeSynth synth;
  late BrowserSpeech speech;
  late ValueNotifier<SpokenRange?> range;
  late List<String> words;

  void use(FakeSynth s, {bool Function()? online}) {
    synth = s;
    range = ValueNotifier(null);
    words = [];
    range.addListener(() {
      final r = range.value;
      final w = r == null ? '-' : r.text.substring(r.start, r.end);
      if (words.isEmpty || words.last != w) words.add(w);
    });
    speech = BrowserSpeech(synth, SpokenTracker(range), online: online);
  }

  /// Speaks and lets [wait] pass; null while it has not ended.
  Future<bool?> say(WidgetTester t, SpeechRequest r, {Duration wait = const Duration(seconds: 30)}) async {
    bool? ok;
    unawaited(speech.speak(r).then((v) => ok = v));
    await t.pump();
    for (var i = 0; i < wait.inMilliseconds ~/ 50 && ok == null; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
    return ok;
  }

  testWidgets('a word is spoken at once, inside the tap, and follows to its end', (t) async {
    use(FakeSynth([_en, _es], wantsGesture: true)..inGesture = true);
    speech.unlock();
    unawaited(speech.speak(_gato));
    synth.inGesture = false;
    expect(synth.asked.single.voice, _es, reason: 'nothing is awaited first');
    await t.pump(const Duration(seconds: 5));
    expect(synth.asked, hasLength(1), reason: 'no silent word is needed');
    expect(words, ['El', 'gato', 'blanco', 'duerme', '-']);
    expect(synth.cancels, 0);
  });

  testWidgets('voices that load late: the silent word unlocks, the word follows', (t) async {
    use(FakeSynth([_es], wantsGesture: true)
      ..inGesture = true
      ..loadVoicesAfter(const Duration(milliseconds: 700)));
    speech.unlock();
    scheduleMicrotask(() => synth.inGesture = false);
    expect(await say(t, _gato), isTrue);
    expect(synth.heard.single.text, _gato.text);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('voices in two batches: waits for the language', (t) async {
    use(FakeSynth([_en]));
    Timer(const Duration(milliseconds: 500), () => synth.list = [_en, _es]);
    expect(await say(t, _gato), isTrue);
    expect(synth.heard.single.voice, _es);
  });

  testWidgets('a word right after a cancel is heard', (t) async {
    use(FakeSynth([_es])..dropAfterCancel = const Duration(milliseconds: 100));
    unawaited(speech.speak(_gato));
    await t.pump(const Duration(milliseconds: 300));
    expect(await say(t, const SpeechRequest(text: 'perro', locale: 'es-ES')), isTrue);
    expect([for (final u in synth.heard) u.text], [_gato.text, 'perro']);
    expect(synth.asked, hasLength(2), reason: 'no second try was needed');
  });

  testWidgets('of many words at once only the last is spoken', (t) async {
    use(FakeSynth([_es])..dropAfterCancel = const Duration(milliseconds: 100));
    final ends = <bool>[];
    for (final w in ['uno', 'dos', 'tres']) {
      unawaited(speech.speak(SpeechRequest(text: w, locale: 'es-ES')).then(ends.add));
    }
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 3));
    expect([for (final u in synth.heard) u.text], ['tres']);
    expect(ends.where((e) => e), hasLength(1));
  });

  testWidgets('a swallowed word is said again', (t) async {
    use(FakeSynth([_es])..swallow = 1);
    expect(await say(t, _gato), isTrue);
    expect(synth.heard, hasLength(1));
  });

  testWidgets('an end that is never told', (t) async {
    use(FakeSynth([_es])..endIsTold = false);
    expect(await say(t, _gato, wait: const Duration(seconds: 4)), isTrue);
    expect(range.value, isNull);
  });

  testWidgets('a voice that claims to speak: another takes over, and it is not asked again', (t) async {
    use(FakeSynth([_es, _es2])..mute = {'Mónica'});
    expect(await say(t, _gato), isTrue);
    expect(synth.heard.single.voice, _es2);
    final asked = synth.asked.length;
    expect(await say(t, _gato), isTrue);
    expect(synth.asked.length, asked + 1);
  });

  testWidgets('a voice that fails costs its place, being interrupted does not', (t) async {
    use(FakeSynth([_es, _es2])..errors = {'Mónica': 'synthesis-failed'});
    expect(await say(t, _gato), isTrue);
    expect(synth.heard.single.voice, _es2);

    use(FakeSynth([_es, _es2])..errors = {'Mónica': 'interrupted'});
    Timer(const Duration(milliseconds: 10), () => synth.errors = {});
    unawaited(speech.speak(_gato));
    await t.pump(const Duration(milliseconds: 60));
    await t.pump(const Duration(seconds: 4));
    expect(synth.heard.single.voice, _es);
  });

  testWidgets('without a gesture nothing is tried again, and the next tap speaks', (t) async {
    use(FakeSynth([_es, _es2])..errors = {'Mónica': 'not-allowed'});
    expect(await say(t, _gato), isFalse);
    expect(synth.asked, hasLength(1));
    synth.errors = {};
    expect(await say(t, _gato), isTrue);
    expect(synth.heard.single.voice, _es);
  });

  testWidgets('after the page was away the stuck queue is emptied', (t) async {
    use(FakeSynth([_es]));
    unawaited(speech.speak(_gato));
    await t.pump(const Duration(milliseconds: 100));
    speech.cancel();
    expect(range.value, isNull);
    synth
      ..paused = true
      ..pending = true;
    speech.back();
    expect(await say(t, _gato), isTrue);
  });

  testWidgets('a long text is said whole, in short parts', (t) async {
    use(FakeSynth([_es])..msPerLetter = 110);
    final long = List.generate(9, (i) => 'Esta es la frase número $i de un texto muy largo.').join(' ');
    expect(await say(t, SpeechRequest(text: long, locale: 'es-ES'), wait: const Duration(minutes: 2)), isTrue);
    expect(synth.heard.length, greaterThan(2));
    expect(synth.heard.map((u) => u.text).join(' '), long);
    expect(synth.heard.every((u) => u.text.length <= 160 && u.text.endsWith('.')), isTrue);
    expect(synth.cancels, 0, reason: 'no part cuts off another');
  });

  testWidgets('no voice of the language, a joke, or an online one that is not allowed: silence', (t) async {
    use(FakeSynth([
      _en,
      const BrowserVoice(name: 'Google español', lang: 'es-ES', local: false),
      const BrowserVoice(name: 'Bells', lang: 'es-ES'),
    ]));
    expect(await say(t, _gato), isFalse);
    expect(synth.asked, isEmpty);
    // The pack of Latin letters names French as a fallback of English.
    use(FakeSynth([const BrowserVoice(name: 'Thomas', lang: 'fr-FR')]));
    expect(await say(t, const SpeechRequest(text: 'cat', locale: 'en-US', fallbackLocales: ['fr-FR'])), isFalse);
  });

  testWidgets('an online voice is the last choice, and only with a network', (t) async {
    const google = BrowserVoice(name: 'Google español', lang: 'es-ES', local: false);
    const old = BrowserVoice(name: 'eSpeak Spanish', lang: 'es-MX');
    var network = true;
    use(FakeSynth([google, old]), online: () => network);
    expect(await say(t, _gato), isTrue);
    expect(synth.heard.last.voice, old, reason: 'on the device, however plain');
    use(FakeSynth([google]), online: () => network);
    expect(await say(t, _gato), isTrue);
    expect(synth.heard.last.voice, google);
    expect(speech.reads('es-ES'), isTrue);
    expect(speech.readsWell('es-ES'), isFalse, reason: 'a voice for the device is still worth having');
    network = false;
    expect(speech.reads('es-ES'), isFalse);
    expect(await say(t, _gato), isFalse);
    network = true;
    expect(await say(t, _gato), isTrue, reason: 'the network is back');
  });

  testWidgets('a sentence keeps a natural speed, a word may be slow', (t) async {
    use(FakeSynth([_es]));
    await say(t, const SpeechRequest(text: 'El gato blanco duerme.', locale: 'es-ES', rate: 0.7));
    await say(t, const SpeechRequest(text: 'gato', locale: 'es-ES', rate: 0.7));
    expect([for (final u in synth.heard) u.rate], [0.85, 0.7]);
  });

  group('the word being spoken', () {
    testWidgets('boundaries lead, and are certain', (t) async {
      use(FakeSynth([_es])..boundaries = (_) => [(0, 0), (150, 3), (400, 8), (900, 15)]);
      final certain = <String, bool>{};
      range.addListener(() {
        final r = range.value;
        if (r != null) certain[r.text.substring(r.start, r.end)] = r.certain;
      });
      expect(await say(t, _gato), isTrue);
      expect(words, ['El', 'gato', 'blanco', 'duerme', '-']);
      expect(certain.values, everyElement(isTrue));
    });

    testWidgets('useless boundaries (always 0, out of range, all at once) leave the estimate', (t) async {
      for (final b in [
        [(100, 0), (300, 0), (600, 0)],
        [(100, 900), (300, -4), (600, 4000)],
        [(1, 0), (2, 3), (3, 8), (4, 15)],
      ]) {
        use(FakeSynth([_es])..boundaries = (_) => b);
        final at = <String, int>{};
        final watch = <int>[];
        range.addListener(() {
          final r = range.value;
          if (r != null) at.putIfAbsent(r.text.substring(r.start, r.end), () => watch.length);
        });
        bool? ok;
        unawaited(speech.speak(_gato).then((v) => ok = v));
        for (var i = 0; i < 100 && ok == null; i++) {
          await t.pump(const Duration(milliseconds: 50));
          watch.add(i);
        }
        expect(words, ['El', 'gato', 'blanco', 'duerme', '-'], reason: '$b');
        expect(at['duerme'], greaterThan(8), reason: 'not all at once: $b');
      }
    });

    testWidgets('never backwards', (t) async {
      use(FakeSynth([_es])..boundaries = (_) => [(50, 8), (400, 8), (420, 3), (700, 15)]);
      expect(await say(t, _gato), isTrue);
      expect(words.toSet().length, words.length);
    });

    testWidgets('null when it is cancelled, and the old voice says nothing more', (t) async {
      use(FakeSynth([_es]));
      unawaited(speech.speak(_gato));
      await t.pump(const Duration(milliseconds: 300));
      expect(range.value, isNotNull);
      speech.cancel();
      expect(range.value, isNull);
      await t.pump(const Duration(seconds: 3));
      expect(range.value, isNull);
    });

    testWidgets('offsets are those of the text asked for', (t) async {
      const text = 'El\u200B *gato*\n___ duerme.';
      use(FakeSynth([_es])..boundaries = (s) => [(0, 0), (150, s.indexOf('gato')), (400, s.indexOf('duerme'))]);
      expect(await say(t, const SpeechRequest(text: text, locale: 'es-ES')), isTrue);
      expect(synth.heard.single.text, 'El gato duerme.');
      expect(words, ['El', 'gato', 'duerme', '-']);
    });
  });
}
