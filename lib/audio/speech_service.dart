/// Browser-side offline multilingual TTS interfaces and deterministic test stub.
///
/// Pure-Dart contract used by `AppServices`, `PracticeController`, and
/// `AlphabetsController`. On web, [createPlatformSpeechService] binds to
/// Piper ONNX/WASM in `web/workers/tts_worker.js` (OPFS-cached, defaulting to
/// small `low` voices with optional Hugging Face `medium` upgrades) plus a
/// zero-download `window.speechSynthesis` immediate fallback. On VM/tests, it
/// returns a silent deterministic [StubSpeechService].
library;

import 'package:flutter/foundation.dart';
import 'spoken.dart';

/// Which local synthesis engine produced an utterance.
enum SpeechBackend { piper, webSpeech, system, stub, none }

/// Piper neural voice quality tier.
enum VoiceTier {
  /// Compact ONNX voice (<25 MiB, default).
  low,

  /// Higher-fidelity voice optionally downloaded directly from Hugging Face.
  medium,
}

/// Download/cache status of a language's local voice.
@immutable
class VoiceStatus {
  const VoiceStatus({
    required this.locale,
    this.cached = false,
    this.tier = VoiceTier.low,
    this.downloading = false,
    this.backend = SpeechBackend.none,
    this.huggingFaceModel,
  });

  final String locale;
  final bool cached;
  final VoiceTier tier;
  final bool downloading;
  final SpeechBackend backend;
  final String? huggingFaceModel;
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
  String norm(String l) {
    final t = l.toLowerCase().replaceAll('_', '-');
    return t.startsWith('cmn') ? 'zh${t.substring(3)}' : (t.startsWith('iw') ? 'he${t.substring(2)}' : t);
  }

  int? best;
  var bestScore = 1 << 30;
  for (final (i, v) in voices.indexed) {
    if (skip.contains(i)) continue;
    final lang = norm(v.lang);
    for (final (rank, loc) in locales.indexed) {
      final want = norm(loc), primary = want.split('-').first;
      final exact = lang == want || lang.startsWith('$want-');
      if (!exact && lang.split('-').first != primary) continue;
      // The region first (zh-TW is not zh-CN), then on-device voices.
      final score = (exact ? rank * 4 : 100 + rank * 4) + (v.local ? 0 : 2);
      if (score < bestScore) {
        bestScore = score;
        best = i;
      }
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

  /// Downloads/caches a Piper voice for [locale] directly from Hugging Face
  /// (`rhasspy/piper-voices`) into OPFS.
  Future<bool> upgradeVoice(String locale, {VoiceTier tier = VoiceTier.medium});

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
  final Map<String, VoiceStatus> _voices = {};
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
      _voices[locale] ?? VoiceStatus(locale: locale, cached: false, backend: SpeechBackend.stub);

  @override
  Future<bool> upgradeVoice(String locale, {VoiceTier tier = VoiceTier.medium}) async {
    _voices[locale] = VoiceStatus(
      locale: locale,
      cached: true,
      tier: tier,
      backend: SpeechBackend.piper,
      huggingFaceModel: 'rhasspy/piper-voices:$locale:${tier.name}',
    );
    return true;
  }

  @override
  void dispose() {
    cancel();
    _speaking.dispose();
  }
}
