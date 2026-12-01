# Spec Delta: Browser Audio, Offline TTS & Phonological Binding

## Purpose

Adds local, browser-side text-to-speech and phonological reinforcement to Escriba so written letters, rotating sample words, vocabulary, and phrases bind orthography to sound with a bounded per-language footprint.

## ADDED Requirements

### Requirement: Local Piper ONNX/WASM primary synthesis
Escriba SHALL provide a pure-Dart `SpeechService` interface (with a deterministic VM test stub) backed on web by lazy-downloaded per-language **Piper ONNX/WASM** neural voices cached in OPFS (sharing `onnxruntime-web`), defaulting to small `low` voices (`<25 MiB`) with optional direct Hugging Face client download of larger `medium` voices. All synthesis SHALL execute locally on the device.

#### Scenario: Offline pronunciation after voice cache
- **WHEN** a learner has practiced Arabic with its Piper voice cached in OPFS and goes offline
- **THEN** Arabic letters, words, and phrases still pronounce locally with no network access

### Requirement: Zero-download Web Speech API fallback
Whenever a script's Piper voice is not yet downloaded or unavailable, `SpeechService` SHALL fall back to `window.speechSynthesis` gated by an exact matching `voice.lang` prefix, synchronous user-gesture unlock, and clause chunking under 180 characters.

#### Scenario: Immediate fallback before neural voice finishes downloading
- **WHEN** a learner begins Russian practice before the Russian Piper voice finishes downloading
- **THEN** `SpeechService` uses a matching local Web Speech API voice if available and transitions seamlessly to Piper once cached

### Requirement: Single-letter rotating sample-word playback
On legible single-letter completion (when audio is enabled), the app SHALL automatically play pronunciation audio. Across repeated practices of the same letter, the app SHALL rotate through different short sample words containing that letter in varying positions (initial, medial, final), showing a subtle inline gloss before auto-advancing. Quick Settings SHALL allow switching between rotating sample words, letter sound only, or muted.

#### Scenario: Repeating the same letter plays varied sample words
- **WHEN** a learner successfully writes Arabic ب three times across a session
- **THEN** each completion pronounces a different sample word containing ب (such as initial بيت, medial كَبير, final كِتاب) without repeating the same word back-to-back

#### Scenario: Letter sound mode
- **WHEN** the learner selects "letter sound" in Quick Settings and writes Cyrillic б legibly
- **THEN** the app plays the letter's phonetic carrier sound or name instead of a sample word

### Requirement: Automatic word and phrase pronunciation
On legible word or phrase completion (when auto-pronounce is enabled), the app SHALL pronounce the full word or phrase at a familiarity-adapted speech rate. Prompts and examples SHALL remain tap-to-replay, and auto-pronunciation SHALL be disableable in one tap from Quick Settings.

#### Scenario: Auto-pronounce on word completion
- **WHEN** a learner legibly writes a Russian word with auto-pronounce enabled
- **THEN** the word is pronounced immediately upon commit

#### Scenario: Quick mute suppresses automatic playback
- **WHEN** the learner taps mute in Quick Settings
- **THEN** no automatic audio plays on letter or word completion

### Requirement: Flow-safe audio ergonomics
Audio playback SHALL enforce strict flush-and-kill interruption: advancing cards or starting a new stroke SHALL fade out and cancel any active utterance within 30 ms so voices never overlap. The scheduler SHALL pre-synthesize audio for upcoming cards (`N+1`) to keep onset under 150 ms and SHALL suppress per-letter chatter mid-word.

#### Scenario: Fast writer never hears stacked voices
- **WHEN** a learner completes card 1 and immediately starts writing card 2 while card 1's word is still playing
- **THEN** card 1's audio fades out and cancels immediately without overlapping card 2

### Requirement: TTS-clean pack metadata and letter cues
Content packs (schema v2) SHALL declare a BCP-47 `ttsLocale` (and fallbacks), explicit `tts` cues (`name`, `sound`, `carrier`, `ipa`) for non-standalone glyphs (bare consonants, silent signs, Han strokes, polyphonic kanji), and 3–5 position-tagged `examples` (`initial`, `medial`, `final`) per letter.

#### Scenario: Bare consonant uses carrier cue instead of raw glyph
- **WHEN** TTS speaks a bare consonant or silent sign such as Russian ь or Arabic ب in letter-sound mode
- **THEN** `SpeechService` uses the item's curated `tts` cue rather than passing the raw glyph unpredictably to the engine

### Requirement: Vocalized, pointed, and stressed TTS text on words
Word records SHALL preserve and supply TTS-accurate text independent of displayed orthography: Arabic `vocalized` (*harakat*), Hebrew `pointed` (*niqqud*, including emitting the seed's 14 `niqqud` entries), Russian `stressed` (`U+0301`), and Japanese `kana`.

#### Scenario: Unvocalized Arabic word card speaks with harakat
- **WHEN** an Arabic word card displays unvocalized كتب and triggers TTS
- **THEN** `SpeechService` receives the stored vocalized string (e.g., كَتَبَ) so short vowels are pronounced accurately

### Requirement: Audio-only dictation recall
When audio is enabled and an item reaches recall, Practice SHALL support audio-prompted dictation cards that play the target sound or word (with optional meaning gloss) while hiding both target glyph and transliteration.

#### Scenario: Listening dictation card
- **WHEN** an audio dictation card for Arabic بيت appears
- **THEN** the card plays the spoken word with a replay cue and meaning "house", hides both بيت and "bayt", and grades the handwritten Arabic
