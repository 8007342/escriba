# Proposal: Fluid Learning, Browser TTS, Tiny On-Device ML & Polyglot Language Bridge

## Why

Escriba's first learning runtime (`design-learning-runtime`) proved the wooden-desk notepad shell, offline IndexedDB profile, FSRS + Elo scheduling, and pure-Dart Stage-0 grading. Real inspection of the runtime and pedagogy research shows four big ceilings preventing Escriba from becoming an effortless, high-velocity launchpad from a second alphabet into real language acquisition:

1. **Broken writing cadence:** Every card forces a manual `"next"` tap, devotes half the writing page to an ungraded Known-Latin box, keeps `Cover-Write-Compare` uncovered, and uses a completion detector that stalls on single-stroke letters and narrow handwritten words.
2. **Silent orthography:** Zero audio/TTS exists—so learners cannot form rapid audiovisual grapheme-phoneme bindings, hear rotating sample words across positions, or practice true audio dictation.
3. **Rigid first-draft handwriting recognition:** Script-specific calligraphy brushes exist in code but are unwired; stroke demos have a 25% scale mismatch; and sliding-window raster grading breaks on fast cursive, connected Arabic/Devanagari scripts, and multi-word phrases/sentences.
4. **Transliteration ceiling:** Word cards always show transliteration alongside meaning, several scripts have severe early-word dead zones (Hangul locks out 174/220 domain words; Devanagari has 0 words until item #12; Han until #30), and Escriba does not yet exploit its superpower—grounding multiple scripts against each other via shared cognates, etymological roots, IPA, examples, and idioms.

## What Changes

- **Fluid Practice Flow (`fluid-practice-flow`):**
  - Auto-collapse the Known-Latin writing slot after calibration; show known-script visual reference early and fade it out as target-script fluency rises.
  - Fluency-scaled auto-advance on legible verdicts (paused on hover, touch, audio playback, or errors) and continuous **ruled-line fluency strips** with hybrid spatial + temporal instant commit.
  - Fix `Cover-Write-Compare` (actually hide the model during writing), fix `CompletionDetector` word tier, single-stroke velocity adaptation, and the 85% width stall.
- **Quick Settings Sticky Note & Exploratory Notebook (`quick-settings-and-exploration`):**
  - Add a **Quick Settings** sticky note on the top edge of the notepad that visually **unrolls/lifts half of the pad** to reveal instant toggles (TTS/audio mute & mode, auto-advance, check pace, touch writing, calligraphy notes, and script pinning `pin(scriptId)`).
  - Fix portrait prompt overflow/collision, make `AlphabetsPage` glyph cells tappable (audio, rotating words, stroke demo, jump to practice), and passively expose multiple typographic hands for visual invariance.
- **Browser-Side Multilingual Audio & TTS (`audio-phonology-tts`):**
  - Offline-first browser `SpeechService`: lazy-downloaded per-language **Piper ONNX/WASM** voices cached in OPFS (shared `onnxruntime-web` runtime; GPL-3.0 compatible; bounded size even as sentences/idioms grow) with zero-download **Web Speech API** fallback.
  - Strict flush-and-kill audio interruption, `N+1` lookahead pre-synthesis, and velocity-aware cadence gating.
  - On successful single-letter exercises, auto-play a **rotating sample word** (3–5 words per letter across initial/medial/final positions) and advance organically; on words/phrases, auto-pronounce on completion (disableable in Quick Settings).
  - Content schema v2 TTS fields: `ttsLocale`, preserved & backfilled Arabic `vocalized`, Hebrew `pointed` (+ normalized `niqqud`), Russian `stressed` (`U+0301`), Japanese `kana`, and carrier cues for consonants/signs/kanji.
- **Two-Tier Calligraphy & Neural Handwriting Engine (`neural-handwriting-engine`):**
  - *Phase A (Immediate Pure-Dart & Asset Fixes):* Wire `BroadNibBrush`, `PointedBrush`, and `MonolineBrush` into `PracticePage`; fix the 25% `StrokeOrderDemo`/`StrokeHintPainter` scale mismatch and Hangul double-shrink; complete KanjiVG `kana` refs (30 → 211) and fix `runes.first` yōon lookup collision; per-script `PreferenceModel`, hand-aware `StyleProfile`, and anchored non-warped error highlights.
  - *Phase B (Tiny On-Device ML via `onnxruntime-web` — WASM SIMD / WebGPU / WebNN):* Lazy-loaded per-script INT8 hybrid **Online-Stroke 1D-CNN+BiGRU+CTC + 64×64 Micro-CNN** (`0.5–5 MB` per script, Web Worker) for fast natural handwriting, cursive, connected Arabic/Devanagari, words, and sentences—decoupling legibility pass/fail from non-blocking calligraphy coaching.
  - *Phase C (100% FOSS Training & Optional Local Adaptation):* Permissive training corpus (`KanjiVG`, `MakeMeAHanzi`/`AnimCJK`, Cyrillic CC0, OFL synthetic strokes) + optional local-only personal-hand adaptation and explicit user-triggered anonymous CC0 stroke dataset export.
- **Language Bridge, Organic Card Enrichment & Polyglot Grounding (`language-bridge-and-enrichment`):**
  - Eliminate early-word dead zones: algorithmic Hangul Unicode jamo decomposition (41 → 220 domain words unlocked), interleaved Devanagari vowels+consonants (`+ ॉ`), interleaved Han core strokes + starter chars.
  - Cognate-first bridge layer relative to `knownLanguages` (`en/fr/es`).
  - Multi-facet FSRS cards: *Copy/Form → Audio Dictation → Meaning-to-Write Recall (hiding transliteration) → Script-to-Meaning Reading*.
  - **Progressive card enrichment** tied to mastery (never overwhelming first-time cards): simple gloss/sound → **IPA & pronunciation** on words → **etymology/word origins, cross-script polyglot echoes** (Semitic, Sino-Xenic, Indo-European, Wanderwörter), **morphology, usage examples, and idioms**.
  - Scheduled interleaved **confusable-contrast drills**, `formsInContext` joining drills, and Tiers 6–7 **micro-phrase / survival sentence** packs.
- **Adaptive Mastery & Kinematic Velocity (`adaptive-mastery-velocity`):**
  - Track initiation latency, inter-stroke rhythm, and kinematic smoothness (NVP/jerk) per item/bigram; wire smoothness into `MasteryState.fluent` and fix `_expectedFor` cross-script counting.
  - Rolling 85% ZPD difficulty controller, group test-out, burst speed drills, and fluent-line summary feedback.

## Capabilities

### New Capabilities
- `fluid-practice-flow`: Known-slot auto-collapse, progressive known-script fading, fluency-scaled auto-advance, continuous ruled-line fluency strips with spatial instant-commit, true Cover-Write-Compare, and velocity-aware completion waits.
- `audio-phonology-tts`: Offline browser TTS (Piper ONNX/WASM + Web Speech fallback), flush-and-kill ergonomics, rotating single-letter sample-word playback, word/phrase auto-pronunciation, TTS-clean content schema, and audio dictation.
- `neural-handwriting-engine`: Wired calligraphy brushes, fixed stroke demos/refs, per-script adaptive style/preference models, tiny client-side `onnxruntime-web` (WASM SIMD / WebGPU / WebNN) CTC handwriting recognition, and FOSS training + optional local/anonymous stroke export.
- `language-bridge-and-enrichment`: Early-word dead-zone fixes, cognate bridges, multi-facet FSRS cards, progressive card enrichment (IPA, etymology, polyglot cross-script echoes, examples, idioms), confusable contrast drills, and phrase/sentence tiers.
- `adaptive-mastery-velocity`: Kinematic smoothness and latency telemetry, 85% ZPD adaptive controller, group test-out, burst speed drills, and fluent-line batch summaries.
- `quick-settings-and-exploration`: Top sticky-note Quick Settings with half-unrolled notepad transition, script pinning UI, portrait layout fix, interactive `AlphabetsPage`, and multi-hand visual invariance.

## Impact

- **Code:** Extends `lib/content/`, `lib/learning/`, `lib/grading/`, `lib/ink/`, `lib/notebook/`, `lib/app/`, and `lib/storage/` (schema v2 migration preserving existing v1 IndexedDB learner progress). Adds `lib/audio/` (`SpeechService` + JS interop worker bridge) and `web/workers/` (`ort` Web Worker for handwriting ML + Piper TTS).
- **Assets & Hosting:** Core PWA bundle stays lightweight and under Cloudflare Static Assets' 25 MiB per-file limit. Per-script INT8 handwriting models (`0.5–5 MB`) fit in static assets; Piper TTS voices (`15–40 MB`) are hosted on Cloudflare R2 / static mirrors and lazy-cached in OPFS only for active scripts.
- **Licensing:** 100% free and open source under GPL-3.0 (`piper1-gpl` / `espeak-ng` WASM are GPLv3-compatible; `onnxruntime-web` is MIT; `KanjiVG` is CC BY-SA 3.0; `MakeMeAHanzi`/`AnimCJK` are Arphic PL / LGPL; fonts are OFL; zero non-commercial academic datasets).
- **Privacy:** Local-only by default. All grading, ML inference, TTS synthesis, and learner data run on-device. Any anonymous stroke dataset export is strictly opt-in and user-initiated.
