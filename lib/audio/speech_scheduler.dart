/// Flow-safe speech scheduler, clause chunker, and rotating sample-word picker.
library;

import 'dart:async';

import '../app/adapters.dart' show WordEntry;
import '../app/view_models.dart' show LetterAudioMode, SpeechRateOption;
import '../content/content.dart' as content;
import '../learning/mastery.dart' show MasteryState;
import 'speech_service.dart';

/// Splits long utterances into clauses under [maxChars] (default 175) so
/// browser `speechSynthesis` never stalls on Chrome/Safari 200-char limits.
List<String> chunkSpeechText(String text, {int maxChars = 175}) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return const [];
  if (trimmed.length <= maxChars) return [trimmed];

  final chunks = <String>[];
  final sentences = trimmed.split(RegExp(r'(?<=[.!?。！？؛،,;:])\s+'));
  final buf = StringBuffer();
  for (final s in sentences) {
    final part = s.trim();
    if (part.isEmpty) continue;
    if (buf.isNotEmpty && buf.length + 1 + part.length > maxChars) {
      chunks.add(buf.toString().trim());
      buf.clear();
    }
    if (part.length <= maxChars) {
      if (buf.isNotEmpty) buf.write(' ');
      buf.write(part);
    } else {
      if (buf.isNotEmpty) {
        chunks.add(buf.toString().trim());
        buf.clear();
      }
      // Split overly long clause on whitespace or fixed slice.
      var start = 0;
      while (start < part.length) {
        var end = (start + maxChars).clamp(0, part.length);
        if (end < part.length) {
          final sp = part.lastIndexOf(' ', end);
          if (sp > start + maxChars ~/ 2) end = sp;
        }
        final slice = part.substring(start, end).trim();
        if (slice.isNotEmpty) chunks.add(slice);
        start = end;
        while (start < part.length && part[start] == ' ') {
          start++;
        }
      }
    }
  }
  if (buf.isNotEmpty) chunks.add(buf.toString().trim());
  return chunks;
}

/// Computes the familiarity-adapted speaking rate (`0.65`–`1.35`).
double adaptedSpeechRate({
  required SpeechRateOption preset,
  MasteryState state = MasteryState.learning,
}) {
  final base = switch (preset) {
    SpeechRateOption.slow => 0.82,
    SpeechRateOption.normal => 1.0,
    SpeechRateOption.brisk => 1.18,
  };
  final scale = switch (state) {
    MasteryState.newItem => 0.92,
    MasteryState.learning => 0.95,
    MasteryState.acquired => 1.0,
    MasteryState.mastered => 1.06,
    MasteryState.fluent => 1.12,
  };
  return (base * scale).clamp(0.65, 1.35);
}

/// One selected rotating sample word for single-letter completion audio.
class SampleWordChoice {
  const SampleWordChoice({
    required this.text,
    required this.speakText,
    required this.translit,
    required this.meaning,
    this.position,
  });

  final String text;
  final String speakText;
  final String translit;
  final String meaning;
  final String? position;

  /// Subtle inline gloss displayed beside the verdict (`بيت · bayt · house`).
  String get inlineGloss {
    final parts = <String>[text];
    if (translit.isNotEmpty) parts.add(translit);
    if (meaning.isNotEmpty) parts.add(meaning);
    return parts.join(' · ');
  }
}

/// Picks varied sample words for repeated practices of the same letter without
/// repeating back-to-back, cycling through initial → medial → final positions.
class SampleWordRotator {
  final Map<String, int> _cursor = {};
  final Map<String, String> _lastWord = {};

  /// Picks the next sample word for [item], preferring varied positions.
  SampleWordChoice? nextFor(
    content.Item item, {
    List<WordEntry> extraWords = const [],
    String Function(Map<String, String> meanings)? meaningOf,
  }) {
    String meaning(Map<String, String> m) => meaningOf == null ? m['en'] ?? '' : meaningOf(m);
    final candidates = <SampleWordChoice>[];
    final seen = <String>{};

    void addCandidate(SampleWordChoice c) {
      if (c.text.isEmpty || !seen.add(c.text)) return;
      candidates.add(c);
    }

    for (final ex in item.examples) {
      addCandidate(SampleWordChoice(
        text: ex.text,
        speakText: ex.speakText,
        translit: ex.translit ?? ex.reading ?? '',
        meaning: meaning(ex.meanings),
        position: ex.position,
      ));
    }
    for (final w in extraWords) {
      if (!w.text.contains(item.glyph)) continue;
      final idx = w.text.indexOf(item.glyph);
      final pos = idx == 0
          ? 'initial'
          : (idx + item.glyph.length >= w.text.length ? 'final' : 'medial');
      addCandidate(SampleWordChoice(
        text: w.text,
        speakText: w.speakText,
        translit: w.translit,
        meaning: meaning(w.meanings),
        position: pos,
      ));
    }

    if (candidates.isEmpty) return null;
    if (candidates.length == 1) {
      _lastWord[item.id] = candidates.first.text;
      return candidates.first;
    }

    // Order candidates to interleave initial -> medial -> final -> other.
    final ordered = _interleaveByPosition(candidates);
    final idx = _cursor[item.id] ?? 0;
    var pick = ordered[idx % ordered.length];
    if (pick.text == _lastWord[item.id] && ordered.length > 1) {
      pick = ordered[(idx + 1) % ordered.length];
      _cursor[item.id] = idx + 2;
    } else {
      _cursor[item.id] = idx + 1;
    }
    _lastWord[item.id] = pick.text;
    return pick;
  }

  List<SampleWordChoice> _interleaveByPosition(List<SampleWordChoice> input) {
    final buckets = <String, List<SampleWordChoice>>{
      'initial': [],
      'medial': [],
      'final': [],
      'other': [],
    };
    for (final c in input) {
      final key = buckets.containsKey(c.position) ? c.position! : 'other';
      buckets[key]!.add(c);
    }
    final out = <SampleWordChoice>[];
    final order = ['initial', 'medial', 'final', 'other'];
    var more = true;
    var i = 0;
    while (more) {
      more = false;
      for (final k in order) {
        final b = buckets[k]!;
        if (i < b.length) {
          out.add(b[i]);
          more = true;
        }
      }
      i++;
    }
    return out;
  }

  void reset() {
    _cursor.clear();
    _lastWord.clear();
  }
}

/// Resolves the TTS-clean text to speak for an item's letter sound or name.
String letterSoundCue(content.Item item) {
  final cue = item.tts;
  if (cue.sound != null && cue.sound!.trim().isNotEmpty) return cue.sound!.trim();
  if (cue.carrier != null && cue.carrier!.trim().isNotEmpty) return cue.carrier!.trim();
  if (cue.name != null && cue.name!.trim().isNotEmpty) return cue.name!.trim();
  return item.glyph;
}

/// Coordinates flush-and-kill playback, lookahead prefetch, and rotating
/// single-letter sample-word audio over a [SpeechService].
class SpeechScheduler {
  SpeechScheduler(this.service);

  final SpeechService service;
  final SampleWordRotator rotator = SampleWordRotator();
  final Set<String> _prefetched = {};
  int _generation = 0;

  /// Immediately stops any active playback and invalidates in-flight chunks.
  void cancel() {
    _generation++;
    service.cancel();
  }

  void unlockFromGesture() => service.unlockFromGesture();

  /// Speaks [text] in [locale] (chunked `<180` chars) with strict flush-and-kill.
  /// Invokes [onSpeakingChanged] around playback so auto-advance can wait.
  Future<bool> speakText({
    required String text,
    required String locale,
    List<String> fallbackLocales = const [],
    double rate = 1.0,
    String? ipa,
    void Function(bool speaking)? onSpeakingChanged,
  }) async {
    final chunks = chunkSpeechText(text);
    if (chunks.isEmpty || locale.isEmpty) return false;
    cancel();
    final gen = _generation;
    onSpeakingChanged?.call(true);
    var ok = false;
    try {
      for (final chunk in chunks) {
        if (_generation != gen) return false;
        ok = await service.speak(SpeechRequest(
          text: chunk,
          locale: locale,
          fallbackLocales: fallbackLocales,
          rate: rate,
          ipa: ipa,
        ));
        if (!ok || _generation != gen) return false;
      }
      return ok;
    } finally {
      if (_generation == gen) onSpeakingChanged?.call(false);
    }
  }

  /// Speaks completion audio for a single letter according to [mode].
  /// Returns the selected [SampleWordChoice] when a sample word was played
  /// (so Practice can show its subtle inline gloss), or null otherwise.
  SampleWordChoice? playLetterCompletion({
    required content.Item item,
    required String locale,
    required List<String> fallbackLocales,
    required LetterAudioMode mode,
    required SpeechRateOption ratePreset,
    required MasteryState state,
    List<WordEntry> extraWords = const [],
    String Function(Map<String, String> meanings)? meaningOf,
    void Function(bool speaking)? onSpeakingChanged,
  }) {
    if (mode == LetterAudioMode.off) return null;
    final rate = adaptedSpeechRate(preset: ratePreset, state: state);
    if (mode == LetterAudioMode.words) {
      final choice = rotator.nextFor(item, extraWords: extraWords, meaningOf: meaningOf);
      if (choice != null) {
        unawaited(speakText(
          text: choice.speakText,
          locale: locale,
          fallbackLocales: fallbackLocales,
          rate: rate,
          ipa: item.tts.ipa,
          onSpeakingChanged: onSpeakingChanged,
        ));
        return choice;
      }
    }
    final cue = letterSoundCue(item);
    unawaited(speakText(
      text: cue,
      locale: locale,
      fallbackLocales: fallbackLocales,
      rate: rate,
      ipa: item.tts.ipa,
      onSpeakingChanged: onSpeakingChanged,
    ));
    return null;
  }

  /// Pre-warms TTS for an upcoming card (`N+1` lookahead).
  Future<void> prefetch({
    required String text,
    required String locale,
    List<String> fallbackLocales = const [],
    double rate = 1.0,
  }) async {
    final chunks = chunkSpeechText(text);
    if (chunks.isEmpty) return;
    final req = SpeechRequest(
      text: chunks.first,
      locale: locale,
      fallbackLocales: fallbackLocales,
      rate: rate,
    );
    if (!_prefetched.add(req.cacheKey)) return;
    if (_prefetched.length > 64) {
      _prefetched.remove(_prefetched.first);
    }
    await service.prefetch(req);
  }
}
