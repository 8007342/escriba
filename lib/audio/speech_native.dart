/// Speech outside the browser: on iOS the voices of the device, through
/// `ios/Runner/SpeechChannel.swift`. Offline, nothing to download. Elsewhere
/// (the Dart VM in tests; Android has no such channel yet) the silent stub.
library;

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'browser_speech.dart' show BrowserSpeech;
import 'speech_service.dart';
import 'speech_text.dart';
import 'spoken.dart';
import 'spoken_tracker.dart';
import 'voice_library.dart' show VoiceOffer;

SpeechService createPlatformSpeechService() => Platform.isIOS ? NativeSpeechService() : StubSpeechService();

class NativeSpeechService implements SpeechService {
  NativeSpeechService() {
    channel.setMethodCallHandler(_told);
    unawaited(_languages());
  }

  @override
  final ValueNotifier<SpokenRange?> spokenRange = ValueNotifier(null);
  late final SpokenTracker _tracker = SpokenTracker(spokenRange);
  SpeechText? _text;

  /// The system says when a text begins and which word comes next. [_seq]
  /// goes with every text: a late word of the one before is not taken.
  Future<void> _told(MethodCall call) async {
    final args = call.arguments;
    final text = _text;
    if (args is! Map || args['id'] != _seq || text == null) return;
    switch (call.method) {
      case 'started':
        _tracker.part(0, text.original.length, _pace / _rate);
      case 'word':
        if (args['start'] case final int i) _tracker.heard(text.toOriginal(i));
    }
  }

  double _pace = letterMs;
  double _rate = 1;

  static const channel = MethodChannel('escriba/speech');

  final ValueNotifier<bool> _speaking = ValueNotifier<bool>(false);
  List<String> _known = const [];
  int _seq = 0;

  @override
  ValueListenable<bool> get isSpeaking => _speaking;

  @override
  void unlockFromGesture() {}

  Future<T?> _ask<T>(String method, [Object? args]) async {
    try {
      return await channel.invokeMethod<T>(method, args);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// The languages of the device's voices. An empty answer is asked again:
  /// voices can be added while the app runs.
  Future<List<String>> _languages() async {
    if (_known.isEmpty) _known = (await _ask<List<Object?>>('languages'))?.cast<String>() ?? const [];
    return _known;
  }

  /// The device's language for [locales], or null: silence is better than
  /// Arabic read by an English voice.
  static String? _pick(List<String> languages, List<String> locales) {
    final i = pickVoice([for (final l in languages) (lang: l, local: true)], locales);
    return i == null ? null : languages[i];
  }

  /// The iOS rate for a multiplier: 0.5 is normal speed and 1 is several
  /// times as fast, so the upper half is climbed more gently.
  static double systemRate(double rate) => rate <= 1 ? 0.5 * rate : 0.5 + (rate - 1) * 0.3;

  @override
  Future<bool> speak(SpeechRequest request) async {
    cancel();
    final seq = _seq;
    _speaking.value = true;
    try {
      final language = _pick(await _languages(), [request.locale, ...request.fallbackLocales]);
      if (_seq != seq || language == null) return false;
      final text = SpeechText(request.text);
      if (text.spoken.isEmpty) return false;
      _text = text;
      _rate = BrowserSpeech.naturalRate(request.rate, wordsOf(text.spoken).length);
      _tracker.begin(request.text, wordsOf(request.text));
      final spoken = await _ask<bool>('speak', {
        'id': seq,
        'text': text.spoken,
        'language': language,
        'rate': systemRate(_rate),
        'pitch': request.pitch.clamp(0.5, 2.0),
      });
      if (spoken != true || _seq != seq) return false;
      if (_tracker.pace() case final real?) _pace = (_pace + real * _rate) / 2;
      return true;
    } finally {
      if (_seq == seq) {
        _speaking.value = false;
        _tracker.end();
      }
    }
  }

  @override
  Future<void> prefetch(SpeechRequest request) async {
    await _languages();
  }

  @override
  void cancel() {
    _seq++;
    _tracker.end();
    if (!_speaking.value) return;
    _speaking.value = false;
    unawaited(_ask<void>('stop'));
  }

  /// Plays a sound of the app itself, as a WAV file in memory.
  void playWav(Uint8List wav) => unawaited(_ask<bool>('play', {'wav': wav}));

  @override
  VoiceStatus voiceStatus(String locale) {
    final has = _pick(_known, [locale]) != null;
    return VoiceStatus(locale: locale, cached: has, backend: has ? SpeechBackend.system : SpeechBackend.none);
  }

  /// The voices are the system's: better ones come from its settings.
  @override
  final ValueNotifier<VoiceOffer?> voiceOffer = ValueNotifier(null);

  @override
  void wantVoices(List<String> locales) {}

  @override
  void fetchVoices([String? locale]) {}

  @override
  void dispose() {
    cancel();
    channel.setMethodCallHandler(null);
    _speaking.dispose();
  }
}
