# Spec Delta: Neural Handwriting Engine & Calligraphy Polish

## Purpose

Upgrades calligraphy rendering and handwriting recognition into a two-tier client-side engine: script-authentic brushes and aligned stroke demos for guided calligraphy, paired with tiny on-device ONNX (WASM SIMD / WebGPU / WebNN) neural recognizers for fast natural writing, cursive, connected scripts, words, and sentences.

## ADDED Requirements

### Requirement: Script-authentic calligraphy brushes wired to Practice
`PracticePage` SHALL pass each script's configured brush to `WritingCanvas`: `BroadNibBrush` (with per-style nib angle) for Arabic and Hebrew, `PointedBrush` for Han, Kanji, and Kana, `MonolineBrush` for Devanagari and print Cyrillic/Latin, and `PressurePenBrush` for cursive hands. Rendering SHALL preserve zero idle frames.

#### Scenario: Arabic renders with broad-nib calligraphy stroke
- **WHEN** a learner writes an Arabic letter on the Practice page
- **THEN** `WritingCanvas` renders with `BroadNibBrush`, producing directional thick-and-thin strokes matching the script's nib angle

### Requirement: Geometry-aligned stroke demos and proportional timing
`StrokeOrderDemo` and `StrokeHintPainter` SHALL map reference coordinates into `slotFrame.unit` (`0.8 * box`) matching `GuidePainter` and `ReferenceMask.fromStrokes`, without double-scaling Hangul. Demo animations SHALL scale stroke duration proportionally to arc-length and render subtle directional cues.

#### Scenario: Stroke demo aligns with trace guide
- **WHEN** a learner watches the stroke-order demo for a Han character or Hangul block
- **THEN** the animated strokes align within the same 0.8-box lesson frame as the faint trace model

### Requirement: Complete open kana stroke references and exact glyph lookup
Reference lookup SHALL key by full normalized glyph string (never `runes.first`), and `assets/refs/kana/` SHALL bundle all 211 KanjiVG hiragana, katakana, dakuten, and yōon glyphs.

#### Scenario: Multi-codepoint yōon resolves its own reference
- **WHEN** grading or demoing Japanese きゃ
- **THEN** the grader loads the reference for きゃ rather than colliding with base き

### Requirement: Per-script style profiles, preference models, and anchored overlays
`PreferenceModel` SHALL be stored and trained per `(scriptId, styleId)`. `StyleProfile` SHALL adapt to the active hand (allowing natural 15–25° cursive slant without uprightness penalties) and honor `mayMerge` strokes. On partial attempts, error overlays SHALL anchor to drawn ink scale instead of stretching across the box.

#### Scenario: Cursive slant is not penalized as print error
- **WHEN** a learner writes a legible Cyrillic word in a cursive style at an 18° slant
- **THEN** Stage 1 does not emit `"keep it upright"` and thumbs ratings update only the Cyrillic cursive preference model

### Requirement: Tiny client-side ONNX handwriting recognizer
Escriba SHALL provide a pure-Dart `NeuralRecognizer` interface backed on web by `onnxruntime-web` in a Web Worker. Quantized INT8 hybrid **Online-Stroke (1D-Conv + BiGRU + CTC) + 64×64 Micro-CNN** models SHALL stay under 2 MB (alphabetic/abjad/abugida/jamo) and 5 MB (starter CJK), cached lazily per script in OPFS, running on WASM SIMD by default and upgrading to WebGPU or WebNN when supported.

#### Scenario: Offline neural recognition in Web Worker
- **WHEN** a learner writes a fast Arabic or Russian word offline after the script's ONNX model is cached in OPFS
- **THEN** the Web Worker classifies the ink locally without blocking UI frames and returns top-K candidates with character alignment spans

### Requirement: Dual-evaluator routing and legibility decoupling
Guided calligraphy stages (`demo`, `trace`, `copy`) SHALL use the deterministic geometric evaluator for stroke-level coaching. Recall, fluency, cursive, word, and sentence cards SHALL route through `NeuralRecognizer` (with Stage 0 as instant fallback). Confident recognition above confusable margins SHALL pass legibility even with fast coarticulated strokes, while style tips remain non-blocking.

#### Scenario: Fast coarticulated strokes pass legibility
- **WHEN** a fluent learner writes a recognizable character with two naturally linked strokes
- **THEN** the legibility gate passes cleanly without breaking flow, while any style tip stays non-blocking

### Requirement: CTC word and sentence grading with character highlights
For words, phrases, and sentences, CTC decoding SHALL replace brittle square-window clipping—handling connected Arabic ligatures, Devanagari headlines, Russian cursive, and uneven spacing—and SHALL populate per-character error highlights on failed words.

#### Scenario: Connected Arabic word graded fairly with per-character highlight
- **WHEN** a learner writes Arabic بيت with natural cursive spacing and a wrong dot on ت
- **THEN** CTC word grading identifies the mismatched character span and highlights only the problematic region

### Requirement: Permissive FOSS training pipeline
All bundled ML weights SHALL be trained strictly from openly licensed datasets (`KanjiVG` CC BY-SA 3.0, `MakeMeAHanzi`/`AnimCJK` Arphic PL / LGPL, Cyrillic CC0) and reproducible synthetic OFL-font stroke generation under `tool/ml/`, never from non-commercial academic datasets.

#### Scenario: Reproducible open training metadata
- **WHEN** a script's ONNX model is bundled
- **THEN** its dataset sources and open licenses are declared alongside the model and listed in attributions

### Requirement: Local hand adaptation and opt-in anonymous stroke export
Learners MAY enable strictly on-device personal-hand adaptation (local prototype bank). An explicit opt-in Settings action SHALL allow downloading a privacy-scrubbed CC0 anonymous stroke pack (`script`, `targetGlyph`, normalized strokes) to share voluntarily with the open-source project; strokes SHALL never upload automatically.

#### Scenario: Opt-in anonymous stroke export is manual and scrubbed
- **WHEN** a learner taps "export anonymous strokes (CC0)" in Settings
- **THEN** a JSON/NDJSON file containing only script codes, target glyphs, and normalized strokes (with no personal IDs or timestamps) downloads locally and nothing uploads automatically
