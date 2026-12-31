import 'dart:async';
import 'dart:typed_data';

import 'package:escriba/audio/riffle_player_native.dart';
import 'package:escriba/audio/speech_native.dart';
import 'package:escriba/audio/speech_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The iOS speech service against a fake of the system's side.
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late List<MethodCall> calls;
  late List<Completer<bool>> words;

  setUp(() {
    calls = [];
    words = [];
    binding.defaultBinaryMessenger.setMockMethodCallHandler(NativeSpeechService.channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'languages':
          return ['ar-001', 'en-US', 'he-IL', 'zh-CN', 'zh-TW'];
        case 'speak':
          final c = Completer<bool>();
          words.add(c);
          return c.future;
        case 'stop':
          if (words.isNotEmpty && !words.last.isCompleted) words.last.complete(false);
      }
      return null;
    });
  });
  tearDown(() => binding.defaultBinaryMessenger.setMockMethodCallHandler(NativeSpeechService.channel, null));

  Iterable<Map> spoken() => calls.where((c) => c.method == 'speak').map((c) => c.arguments as Map);

  test('speaks with the voice of the language and says when it ends', () async {
    final s = NativeSpeechService();
    final done = s.speak(const SpeechRequest(text: 'بيت', locale: 'ar-SA', fallbackLocales: ['ar-EG', 'ar']));
    expect(s.isSpeaking.value, isTrue);
    await pumpEventQueue();
    expect(spoken().single, {'text': 'بيت', 'language': 'ar-001', 'rate': 0.5, 'pitch': 1.0});
    words.single.complete(true);
    expect(await done, isTrue);
    expect(s.isSpeaking.value, isFalse);
  });

  test('the region counts: Taiwan is not read by the mainland voice', () async {
    final s = NativeSpeechService();
    unawaited(s.speak(const SpeechRequest(text: '學', locale: 'zh-TW')));
    await pumpEventQueue();
    expect(spoken().single['language'], 'zh-TW');
  });

  test('without a voice for the language it is silent', () async {
    final s = NativeSpeechService();
    expect(await s.speak(const SpeechRequest(text: 'क', locale: 'hi-IN')), isFalse);
    expect(spoken(), isEmpty);
    expect(s.isSpeaking.value, isFalse);
    expect(s.voiceStatus('hi-IN').backend, SpeechBackend.none);
    expect(s.voiceStatus('he-IL').backend, SpeechBackend.system);
    expect(await s.upgradeVoice('hi-IN'), isFalse);
  });

  test('a new word stops the one before, and is not ended by it', () async {
    final s = NativeSpeechService();
    final first = s.speak(const SpeechRequest(text: 'one', locale: 'en-US'));
    await pumpEventQueue();
    final second = s.speak(const SpeechRequest(text: 'two', locale: 'en-US'));
    expect(await first, isFalse);
    await pumpEventQueue();
    expect(calls.map((c) => c.method), containsAllInOrder(['speak', 'stop', 'speak']));
    expect(s.isSpeaking.value, isTrue);
    words.last.complete(true);
    expect(await second, isTrue);
  });

  test('cancelled before the voices are known, nothing is spoken', () async {
    final s = NativeSpeechService();
    final word = s.speak(const SpeechRequest(text: 'one', locale: 'en-US'));
    s.cancel();
    expect(await word, isFalse);
    expect(spoken(), isEmpty);
  });

  test('speed: normal is the system default, and brisk stays moderate', () {
    expect(NativeSpeechService.systemRate(1), 0.5);
    expect(NativeSpeechService.systemRate(0.65), closeTo(0.325, 1e-9));
    expect(NativeSpeechService.systemRate(1.35), closeTo(0.605, 1e-9));
  });

  test('the riffle becomes a WAV file', () {
    final w = wavOf(Float32List.fromList([0, 1, -1]), 44100), d = ByteData.sublistView(w);
    expect(String.fromCharCodes(w.sublist(0, 4)) + String.fromCharCodes(w.sublist(8, 12)), 'RIFFWAVE');
    expect(w.length, 50);
    expect(d.getUint32(24, Endian.little), 44100);
    expect([for (var i = 0; i < 3; i++) d.getInt16(44 + i * 2, Endian.little)], [0, 32767, -32767]);
  });
}
