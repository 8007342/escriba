/// What speaks: the contract, and a silent stand-in for tests.
///
/// On the web `WebSpeechService`: a downloaded Piper voice, else the browser's
/// own. On iOS `NativeSpeechService`: the voices of the system.
library;

import 'package:flutter/foundation.dart';
import 'spoken.dart';
import 'voice_choice.dart';
import 'voice_library.dart' show VoiceOffer;

/// Which local synthesis engine produced an utterance.
enum SpeechBackend { piper, webSpeech, system, stub, none }

/// Which voice reads a language now.
@immutable
class VoiceStatus {
  const VoiceStatus({required this.locale, this.cached = false, this.backend = SpeechBackend.none});

  final String locale;

  /// It is on the device.
  final bool cached;
  final SpeechBackend backend;
}

/// One TTS utterance request.
@immutable
class SpeechRequest {
  const SpeechRequest({
    required this.text,
    required this.locale,
    this.fallbackLocales = const [],
    this.rate = 1.0,
    this.ipa,
    this.pitch = 1.0,
  });

  /// TTS-clean text (vocalized Arabic, pointed Hebrew, stressed Russian, kana,
  /// or curated letter carrier cue).
  final String text;

  /// Primary BCP-47 locale (e.g. `ar-SA`, `ru-RU`, `ko-KR`, `ja-JP`).
  final String locale;

  /// Ordered fallback BCP-47 locales (e.g. `['ar-EG', 'ar']`).
  final List<String> fallbackLocales;

  /// Speaking rate multiplier (`0.65`–`1.35`).
  final double rate;

  /// Optional IPA hint for logging/diagnostics.
  final String? ipa;

  /// Pitch multiplier (`1.0` default).
  final double pitch;

  String get cacheKey => '$locale|${rate.toStringAsFixed(2)}|$text';

  @override
  bool operator ==(Object other) =>
      other is SpeechRequest &&
      other.text == text &&
      other.locale == locale &&
      other.rate == rate &&
      other.ipa == ipa;

  @override
  int get hashCode => Object.hash(text, locale, rate, ipa);
}

/// The best of the browser's [voices] for [locales] (most wanted first), as
/// an index; null when none speaks the language.
///
/// Android names its voices `ar_SA`, some engines `cmn-CN`: both are read as
/// the usual tags. A voice installed on the device is preferred to one that
/// streams from a server, which is slow to start and silent offline.
/// [skip]: voices that already failed.
int? pickVoice(List<({String lang, bool local})> voices, List<String> locales, {Set<int> skip = const {}}) {
  int? best;
  var bestScore = 1 << 30;
  for (final (i, v) in voices.indexed) {
    if (skip.contains(i)) continue;
    final rank = regionRank(v.lang, locales);
    if (rank == null) continue;
    // The region first (zh-TW is not zh-CN), then on-device voices.
    final score = rank * 4 + (v.local ? 0 : 2);
    if (score < bestScore) {
      bestScore = score;
      best = i;
    }
  }
  return best;
}

/// Local browser/device speech synthesis service.
abstract class SpeechService {
  /// True while an utterance is actively playing.
  ValueListenable<bool> get isSpeaking;

  /// The word being spoken; null when nothing is, or the place is not known.
  ValueListenable<SpokenRange?> get spokenRange;

  /// Unlocks WebAudio / SpeechSynthesis synchronously inside a user gesture.
  void unlockFromGesture() {}

  /// Speaks [request], flushing any active utterance first.
  /// Resolves to `true` when playback finished cleanly, `false` when cancelled
  /// or unavailable.
  Future<bool> speak(SpeechRequest request);

  /// Pre-synthesizes or warms up [request] for instant `<150 ms` onset.
  Future<void> prefetch(SpeechRequest request);

  /// Immediately fades out (<=20 ms) and cancels any active utterance.
  void cancel();

  /// Local cache status for [locale].
  VoiceStatus voiceStatus(String locale);

  /// Better voices to be had with one tap, or on their way after one; null
  /// when there is nothing to show.
  ValueListenable<VoiceOffer?> get voiceOffer;

  /// The languages being learned, the one practised now first: better voices
  /// for them are fetched where that costs nothing, else offered.
  void wantVoices(List<String> locales);

  /// The tap on [voiceOffer]: fetches the voice of [locale], or all that are
  /// offered. From Hugging Face, in the background.
  void fetchVoices([String? locale]);

  /// Releases worker/audio resources.
  void dispose();
}

/// Deterministic in-memory stub for VM tests and headless environments.
class StubSpeechService implements SpeechService {
  @override
  final ValueNotifier<SpokenRange?> spokenRange = ValueNotifier(null);

  StubSpeechService({this.speakDuration = Duration.zero, this.succeed = true});

  /// Optional simulated playback duration (defaults to immediate in unit tests).
  final Duration speakDuration;

  /// Whether [speak] reports successful completion.
  bool succeed;

  final ValueNotifier<bool> _speaking = ValueNotifier<bool>(false);
  final List<SpeechRequest> spoken = [];
  final List<SpeechRequest> prefetched = [];
  int cancelCount = 0;
  int unlockCount = 0;
  int _seq = 0;

  @override
  ValueListenable<bool> get isSpeaking => _speaking;

  @override
  void unlockFromGesture() {
    unlockCount++;
  }

  @override
  Future<bool> speak(SpeechRequest request) async {
    cancel();
    final id = ++_seq;
    spoken.add(request);
    if (!succeed) return false;
    _speaking.value = true;
    try {
      if (speakDuration > Duration.zero) {
        await Future<void>.delayed(speakDuration);
      }
      if (_seq != id) return false;
      return true;
    } finally {
      if (_seq == id) _speaking.value = false;
    }
  }

  @override
  Future<void> prefetch(SpeechRequest request) async {
    prefetched.add(request);
  }

  @override
  void cancel() {
    _seq++;
    cancelCount++;
    if (_speaking.value) _speaking.value = false;
  }

  @override
  VoiceStatus voiceStatus(String locale) =>
      VoiceStatus(locale: locale, backend: SpeechBackend.stub);

  @override
  final ValueNotifier<VoiceOffer?> voiceOffer = ValueNotifier(null);

  List<String> wanted = const [];

  @override
  void wantVoices(List<String> locales) => wanted = locales;

  @override
  void fetchVoices([String? locale]) {}

  @override
  void dispose() {
    cancel();
    _speaking.dispose();
  }
}
