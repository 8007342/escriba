# Implementation Plan (`fluid-learning-tts-and-ml`)

Each group is designed to land cleanly on a `work/<slug>` branch into `integration`, with pure-Dart unit tests, widget tests, and `test/perf/idle_frames_test.dart` staying green at every step.

---

## Group 1 — Quick High-ROI Calligraphy, Geometry & Layout Fixes (Pure Dart + UI)
- [x] 1.1 Wire script-authentic brushes (`BroadNibBrush`, `PointedBrush`, `MonolineBrush`, `PressurePenBrush`) from `ScriptInfo` into `PracticePage` / `WritingCanvas`; verify with widget tests and `idle_frames_test`
- [x] 1.2 Fix the 25% `StrokeOrderDemo` and `StrokeHintPainter` scale mismatch (`0.8 * box` alignment) and Hangul double-shrink in `ReferenceMask.fromStrokes`; scale demo stroke duration by arc-length and add directional arrowheads; verify with unit & golden/geometry tests
- [x] 1.3 Fix `handwriting_grader.dart` ref lookup key (full normalized glyph string instead of `runes.first`, resolving yōon collisions) and expand `assets/refs/kana/` via KanjiVG from 30 → all 211 hiragana, katakana, dakuten, and yōon; verify with `refs_assets_test`
- [x] 1.4 Partition `PreferenceModel` per `(scriptId, styleId)`, load hand-aware `StyleProfile` parameters (allowing cursive slant without `"keep it upright"` false hints), enable `mayMerge` on fast-linked pairs, and anchor error overlays on partial attempts without box stretching
- [x] 1.5 Fix `Cover-Write-Compare` (hide model on pen-down / preview end, reveal overlay on commit), fix `_expectedFor` per-script mastered count, and fix portrait prompt text wrapping/collision at `390×844` and `800×1280`

## Group 2 — Fluid Cadence, Known-Slot Collapse & Quick Settings Sticky Note
- [x] 2.1 Auto-collapse `slot-known` after baseline calibration; implement progressive fading of the known-script visual prompt reference across `learning → acquired → mastered/fluent` (with on-demand `"hint"`)
- [x] 2.2 Fix `CompletionDetector` dynamic `CompletionTier` (`glyph` / `word` / `strip`), seed `GapEstimator` from calibration + stroke velocity (fixing single-stroke letters), drop the 85% word-width stall trap, and clip hover-hold to `box.inflate(0.35 * unit)`
- [x] 2.3 Implement fluency-scaled `autoAdvance` (`~700 ms` novice → `~220 ms` fluent, audio-aware, cancelled on hover/inspect/illegible); verify with controller & widget tests
- [x] 2.4 Add the top-edge **Quick Settings** sticky note with the **half-unrolled notepad** animation (zero idle frames once settled; preserves ink & pauses auto-check), exposing audio/TTS controls, auto-advance, auto-check/pace, touch writing, calligraphy tips, and **Pin script** (`PracticeController.pin`)

## Group 3 — Content Schema v2, Dead-Zone Fixes & Polyglot Enrichment Data
- [x] 3.1 Fix Hangul `spellWith` with algorithmic Unicode jamo decomposition (`U+AC00..U+D7A3` → `(L, V, T)`) so all 220 domain words unlock from jamo; verify with `catalog_test` and word-unlock tests
- [x] 3.2 Fix Devanagari early-word dead zone (interleave core vowels/mātrās + simple consonants, add `ॉ` U+0949) and Han early-word dead zone (interleave core strokes + 1–3 stroke chars + expand domain-word starter coverage)
- [x] 3.3 Extend content schema v2 (`tool/content/normalize.lua`, `lib/content/model.dart`, `pack_parser.dart`, `adapters.dart`): `ttsLocale`, `tts: {name, sound, carrier, ipa}`, 3–5 position-tagged `examples[]` per letter (`initial`/`medial`/`final`), preserved & backfilled Arabic `vocalized`, Hebrew `pointed` (+ emit `hebrew.json`'s 14 `niqqud`), Russian `stressed` (`U+0301`), and Japanese `kana`
- [x] 3.4 Add `cognateOf[]` tags (relative to `en/fr/es`), `ipa`, concise `etymology`/`morphology`, cross-script `cognateGroup` links (Semitic, Sino-Xenic, Indo-European, Wanderwörter), and starter `formsInContext` + Tiers 6–7 survival micro-phrases & idioms; validate every pack in CI tests

## Group 4 — Browser-Side Offline Multilingual TTS (`lib/audio/`)
- [x] 4.1 Implement pure-Dart `SpeechService` interface, deterministic test stub, and `SpeechScheduler` (strict flush-and-kill with 20 ms fade, `N+1` lookahead prefetch, velocity-aware cadence gating, rotating single-letter sample-word selector)
- [x] 4.2 Implement `web/workers/tts_worker.js` + `lib/audio/speech_web.dart` running lazy-downloaded per-language **Piper ONNX/WASM** voices cached in OPFS (defaulting to small `low` voices `<25 MiB`, with optional direct Hugging Face client download for `medium` voices, sharing `onnxruntime-web`), with zero-download **Web Speech API** immediate fallback (matching `voice.lang`, iOS gesture unlock, `<180`-char chunking)
- [x] 4.3 Wire single-letter rotating sample-word playback (with subtle inline gloss + auto-advance after audio finishes), word/phrase auto-pronunciation, tap-to-speak doodles across Practice & Alphabets, and Quick Settings audio controls
- [x] 4.4 Add **Audio-Only Dictation** recall cards (audio + optional meaning, hiding glyph & transliteration) and verify end-to-end with tests

## Group 5 — Language Launchpad: Multi-Facet FSRS, Organic Enrichment & Polyglot Echoes
- [x] 5.1 Migrate storage schema v1 → v2 additively (preserving all existing progress) to support per-item multi-facet FSRS cards (`form`, `dictation`, `meaningToWrite`, `reading`) and per-script preferences
- [x] 5.2 Update `SessionPlanner` to prioritize cognate bridge words early, progress acquired words past transliteration into `dictation`/`meaningToWrite`/`reading`, credit component letters softly on word recalls, and schedule interleaved **confusable-contrast** & `formsInContext` joining drills
- [x] 5.3 Implement mastery-gated organic card enrichment in `PracticePage`: keep `new`/`learning` cards minimal; progressively reveal IPA (acquired), Polyglot Echoes filtered to the learner's active/known scripts + etymology/morphology (mastered), and contextual examples/idioms (fluent)
- [x] 5.4 Wire Tiers 6–8 (`phrases`, `sentences`, illustrated scenes), **morphological word-builder mini-lines** (3-word root/affix families), **progressive notebook cloze fill-in-the-blank sentences** (1 word → deeper sentences → multiple blanks, including curated Tlatoani & Macron scene prompts), and **stylus margin-circle word lookup** into `adapters.dart`, `SessionPlanner`, and `PracticePage`

## Group 6 — Tiny On-Device ML Handwriting Engine (`onnxruntime-web`)
- [x] 6.1 Build reproducible 100% FOSS training & synthetic-stroke pipeline under `tool/ml/` (`KanjiVG` + `MakeMeAHanzi`/`AnimCJK` + Cyrillic CC0 + OFL-font centerline & cursive/elastic/merge augmentation) exporting INT8 ONNX models (`<2 MB` alphabetic, `<5 MB` CJK) — piloting end-to-end on **Hangul + Kana** first, then scaling cleanly to **all 8 target scripts** (`hang`, `jpan`, `arab`, `cyrl`, `deva`, `hebr`, `hans`, `hant`)
- [x] 6.2 Implement pure-Dart `NeuralRecognizer` interface (`lib/grading/neural_recognizer.dart`) and `web/workers/ml_worker.js` (`onnxruntime-web` WASM SIMD default + automatic WebGPU/WebNN upgrade, OPFS model caching, zero main-thread blocking)
- [x] 6.3 Wire dual-evaluator routing in `HandwritingGrader`: deterministic geometric grader for guided calligraphy (`demo`/`trace`/`copy`), hybrid Online-Stroke BiGRU+CTC + 64×64 Micro-CNN for recall, fluency, cursive, words, and sentences (with Stage 0 instant fallback)
- [x] 6.4 Upgrade `WordGrader` to use CTC decoding + character-span alignment for connected Arabic, Devanagari, Russian cursive, and phrases, populating exact per-character error highlights on failed words; benchmark against an expanded cursive/fast-writer variant harness

## Group 7 — Continuous Fluency Strips & Adaptive Velocity Engine
- [x] 7.1 Implement **Ruled-Line Fluency Strips** (3–5 glyphs or 2–4 word phrases along LTR/RTL axis) with hybrid spatial-boundary instant commit + end-of-strip dwell fallback and inline batch summary feedback
- [x] 7.2 Wire initiation latency, inter-stroke rhythm variance, and kinematic smoothness (NVP / log-dimensionless jerk) into `AttemptRecord` and `MasteryState.fluent` promotion
- [x] 7.3 Implement rolling 10-card 85% ZPD adaptive controller, group test-out (4/5 ≥ 90% probes remainder), and 3-rep burst speed drills for accurate-but-slow items

## Group 8 — Exploratory Notebook & Local Personal Adaptation
- [x] 8.1 Make `AlphabetsPage` glyph cells tappable (inline ruled detail strip with audio, rotating words, stroke demo, forms/etymology, and `"practice this"` jump)
- [x] 8.2 Passively alternate readable script fonts on mastered/fluent prompts to build typeface invariance
- [x] 8.3 Add local-only personal-hand prototype adaptation and explicit opt-in Settings action: `"export anonymous strokes (CC0)"` (scrubbed JSON/NDJSON download, zero automatic upload)

## Group 9 — Verification, Performance & Release Hygiene
- [x] 9.1 Run `openspec validate fluid-learning-tts-and-ml --strict`, `flutter analyze`, full `flutter test`, and `test/perf/idle_frames_test.dart`
- [x] 9.2 Benchmark ONNX ML latency and Piper TTS synthesis across desktop/mobile browsers (WASM SIMD, WebGPU, WebNN) and verify bundle/OPFS budgets stay within Cloudflare Static Assets / R2 limits
- [x] 9.3 Regenerate `docs/ux/` screenshots (including half-unrolled Quick Settings, fluency strip, and Polyglot Echoes card) and validate on real stylus hardware

---

## Follow-Ups (Post-Change Roadmap)
- Rhythmic user pronunciation & vocal shadowing (Production Effect cue + optional local microphone check — writing first!).
- Post-mastery Keyboard / IME bridge over existing FSRS words & phrases.
- Optional higher-fidelity Piper `medium` voice packs (`30–60 MB`) hosted on Cloudflare R2.

## Group 10 — Device fixes (touch alignment, physical writing size)
- [x] 10.1 Root-cause the iPhone finger offset (ink ≈1 cm below the touch): Flutter's full-page embedding replaces `web/index.html`'s viewport tag, dropping `viewport-fit=cover`/`user-scalable=no` under the translucent iOS status bar; restore the descriptors (index.html observer + `lib/app/platform/viewport*.dart`), undo window/visual-viewport displacement; widget tests that a touch at a known global point inks at that point (top inset 0/47 px, collapsed and shown known slot, Cover-Write-Compare, laptop first touch) and pure tests for the viewport math
- [x] 10.2 Physical writing size (`lib/app/writing_size.dart`): mm cells by input class and writing size, slot lines around the cell, latched while ink is on the slot, Quick Settings "writing size"; tests at 1280×720, 1440×900, 800×1280 (30 mm) and 390×844 / 844×390 (unchanged)
- [x] 10.3 Scale-invariant grading: reference glyphs laid out at a canonical unit; variant harness run at 200 px vs 113 px gives identical verdicts
