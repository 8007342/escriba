/// Speech outside the browser: on iOS the voices of the device, through
/// `ios/Runner/SpeechChannel.swift`. Offline, nothing to download. Elsewhere
/// (the Dart VM in tests; Android has no such channel yet) the silent stub.
library;

import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'speech_service.dart';
import 'spoken.dart';

SpeechService createPlatformSpeechService() => Platform.isIOS ? NativeSpeechService() : StubSpeechService();

class NativeSpeechService implements SpeechService {
  @override
  final ValueNotifier<SpokenRange?> spokenRange = ValueNotifier(null);

  NativeSpeechService() {
    unawaited(_languages());
  }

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
      final spoken = await _ask<bool>('speak', {
        'text': request.text,
        'language': language,
        'rate': systemRate(request.rate),
        'pitch': request.pitch.clamp(0.5, 2.0),
      });
      return spoken == true && _seq == seq;
    } finally {
      if (_seq == seq) _speaking.value = false;
    }
  }

  @override
  Future<void> prefetch(SpeechRequest request) async {
    await _languages();
  }

  @override
  void cancel() {
    _seq++;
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

  /// The voices are the system's: more of them come from its settings.
  @override
  Future<bool> upgradeVoice(String locale, {VoiceTier tier = VoiceTier.medium}) async => false;

  @override
  void dispose() {
    cancel();
    _speaking.dispose();
  }
}
