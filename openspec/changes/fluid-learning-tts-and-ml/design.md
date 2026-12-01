# Design: Fluid Learning, Browser TTS, Tiny On-Device ML & Polyglot Language Bridge

## Context

Builds directly on `openspec/changes/design-learning-runtime/` (decisions D1–D16) and the research synthesis in `docs/research/fluid-learning-ml-and-tts.md`.

Constraints remain:
- Free, open-source (**GPL-3.0**) offline-first Flutter web PWA.
- Zero idle frames (`test/perf/idle_frames_test.dart` must remain green).
- Pure-Dart `lib/content/`, `lib/learning/`, and `lib/grading/` cores remain VM-testable without a browser; browser ML (`onnxruntime-web`) and TTS (`Piper` / `speechSynthesis`) sit behind pure-Dart service interfaces with deterministic test stubs.
- Local-only learner data (IndexedDB / OPFS). No accounts, no forced telemetry, no network needed once active script assets are cached.

---

## Decisions

### D1. Progressive Known-Script Collapse & Fading
- **After baseline calibration finishes**, the ungraded `slot-known` Latin writing box **auto-collapses** so 100% of the writing half of the notebook belongs to the target script.
- **Visual reference fades with fluency** (not abruptly):
  - *New / Learning*: the prompt shows both the known-script anchor (glyph/sound/gloss) and the target script.
  - *Acquired*: known-script anchor shrinks to a subtle margin whisper (or disappears on audio dictation / meaning-only word cards).
  - *Mastered / Fluent*: prompt presents **target script / audio / meaning only**—no known-letter crutch unless the learner taps `"hint"`.

### D2. Fluid Cadence, Auto-Advance & Ruled-Line Fluency Strips
- **Fluency-scaled auto-advance:** When `autoAdvance` is ON (default) and a verdict is `legible`, the card schedules an automatic transition after `D_adv`:
  - Scales smoothly from `700 ms` (new/learning, or `ratio > 1.2`) down to `220 ms` (mastered/fluent with `ratio <= 1.0`).
  - **Audio-aware:** Never cuts off an active auto-spoken word/sample—waits until `speechFinished + 180 ms` (unless the learner manually taps/writes next, which triggers immediate flush-and-kill).
  - **Hold-to-linger:** Pen hover over the card, tapping `"compare with model"`, rating thumbs, or any `illegible` verdict cancels auto-advance so the learner can inspect freely.
- **True `Cover-Write-Compare`:** Shows the target model clearly on card entry; the instant the learner touches pen-down (or after a short 1.2 s preview timer), the model smoothly fades away while writing, then reveals as the faint green comparison overlay upon commit.
- **Ruled-line Fluency Strips:** Once a script has `>= 4` mastered/fluent items (or for multi-word phrases), the Practice page can present a **continuous ruled line** (3–5 glyphs or a 2–4 word phrase) with a stable lookahead cue along the script's reading axis (LTR or RTL):
  - **Hybrid spatial + temporal commit:** Starting a stroke past the character-advance boundary (relative to `slotFrame.unit`) immediately commits the previous glyph/chunk with zero dwell delay; adaptive dwell runs only as fallback at the end of the line.
  - Feedback renders inline (subtle green checkmarks / soft amber tips) with a compact summary at line end instead of halting mid-flow.
- **`CompletionDetector` fixes:**
  - Wire dynamic `CompletionTier` (`glyph` vs `word` vs `strip`) per card instead of `final glyph`.
  - Seed `GapEstimator` from calibration + track rolling stroke velocity so single-stroke letters (`а, о, ا, د, ر, 一, ㄱ, ㄴ, ㅇ`) scale their commit wait down smoothly as the learner speeds up.
  - Remove the rigid `ink.width / ref.width >= 0.85` word-completeness stall; use CTC confidence / stable pen-lift extent instead.
  - Clip hover-hold to the writing box (`box.inflate(0.35 * unit)`) so resting the pen near the margin does not stall auto-check.

### D3. Quick Settings Sticky Note & Half-Unrolled Notepad UX
- Add a dedicated **Quick Settings** sticky note on the **top edge** of the notepad (alongside `start` and `so far` in Practice, and accessible across Practice).
- Tapping it animates the top half of the notepad sheets **lifting/unrolling back** (as when a writer lifts the front pages to peek at a note further back in the pad), revealing a compact ruled Quick Settings sheet without leaving the current card or losing wet/dry ink (`setCardShown(false)` pauses auto-check/auto-advance while open):
  - **Voice / TTS:** Mute toggle, auto-pronounce words toggle, single-letter audio mode (`rotating sample words` / `letter sound` / `off`), speech rate (`slow / normal / brisk`).
  - **Flow:** Auto-advance toggle, auto-check toggle, check pace (`quick / normal / patient`).
  - **Writing & Focus:** Touch writing toggle, calligraphy tips toggle, **Pin script** selector (wires the already-implemented `PracticeController.pin(scriptId)`).
- The animation respects reduced-motion preferences and settles to zero idle frames once open or closed.

### D4. Browser-Side Offline Multilingual TTS (`SpeechService`)
Pre-rendering audio for every word, idiom, example, and sentence would balloon asset storage; browser synthesis keeps storage bounded to one voice per active script regardless of how large the curriculum grows.

```
lib/audio/
  speech_service.dart         pure-Dart interface (speak, prefetch, cancel, voiceStatus)
  speech_scheduler.dart       flush-and-kill, cadence gating, rotating sample-word picker
  speech_web.dart             JS interop to Piper ONNX Web Worker + Web Speech fallback
  speech_stub.dart            deterministic VM/test stub
```

- **Tier 1 (Primary Offline Neural TTS): Piper ONNX / WASM** running in the shared `onnxruntime-web` Web Worker, defaulting to small `low` voice models (`~15–20 MB`, fitting directly inside Cloudflare Static Assets' `<25 MiB` cap with zero extra infra) downloaded lazily per active script and persisted in **OPFS** (Origin Private File System). Learners can optionally upgrade any script to a larger `medium` Piper voice downloaded directly from **Hugging Face** (`rhasspy/piper-voices`) straight into client OPFS (zero server egress). Escriba's **GPL-3.0** license is directly compatible with `piper1-gpl` / `espeak-ng` WASM (GPLv3) and MIT voice weights.
  - *Per-language G2P:* Use lightweight JS/WASM phonemizers for `ja` (kana→phoneme), `ko` (Hangul jamo→IPA/phoneme), and `zh` (pinyin/hanzi table), alongside `espeak-ng` WASM for `ar, ru, he, hi, en, fr, es`.
- **Tier 2 (Immediate Zero-Download Fallback): Web Speech API (`window.speechSynthesis`)** used immediately on first run before Piper finishes downloading (or if the user opts out of voice downloads), strictly gated by exact `voice.lang` prefix match, synchronous iOS Safari gesture unlock, and `<180`-char clause chunking.
- **Flow-Safe Audio Ergonomics:**
  - **Lookahead pre-synthesis:** While the user writes card `N`, synthesize the audio buffer for `N`'s completion word and card `N+1` in the worker (`<150 ms` playback onset).
  - **Strict flush-and-kill:** Advancing or starting the next stroke immediately fades out (20 ms ramp) and cancels any prior utterance—zero overlapping voices.
  - **Single-letter rotating sample words (HVPT):** Each letter carries 3–5 curated sample words (spanning initial, medial, and final positions) plus eligible `domains.json` words containing that letter. On legible single-letter completion:
    - First rep (or when mode = letter sound): plays letter sound/carrier syllable (or sample word if configured).
    - Subsequent reps: cycles through different sample words without repeating back-to-back, showing a subtle inline pencil whisper (`بيت · bayt · house`) next to the green checkmark, then auto-advancing smoothly after the word finishes.
  - **TTS-Clean Content Schema v2:**
    - `ContentPack`: add `ttsLocale` (`ar-SA`, `ru-RU`, `zh-CN`, `zh-TW`, `ja-JP`, `he-IL`, `hi-IN`, `ko-KR`) and `ttsFallbacks[]`.
    - `Item`: add `tts: { name?, sound?, carrier?, ipa? }` so silent signs (`ъ`, `ь`), bare consonants (`ب`, `ב`, `ㄱ`, `г`), Han strokes, and polyphonic Kanji always speak cleanly; expand `examples[]` to 3–5 entries tagged with `position: initial|medial|final`, `cognateOf[]`, and `ttsText?`.
    - `DomainWord` & `WordEntry`: preserve & backfill Arabic `vocalized`, Hebrew `pointed` (and emit `hebrew.json`'s 14 `niqqud` in `normalize.lua`), Russian `stressed` (`U+0301` in `ttsText`), and Japanese `kana`.

### D5. Two-Tier Calligraphy & Neural Handwriting Engine (`onnxruntime-web`)

#### Phase A — Immediate Pure-Dart & Asset Upgrades
1. **Wire script brushes into `PracticePage`:** Map `ScriptInfo` → `BroadNibBrush` (Arabic/Hebrew with per-style nib angle), `PointedBrush` (Han/Kanji/Kana), `MonolineBrush` (Devanagari/print Cyrillic/Latin), `PressurePenBrush` (cursive/default).
2. **Fix stroke-demo & ref geometry:** Align `StrokeOrderDemo` and `StrokeHintPainter` to `slotFrame.unit` (`0.8 * box`); fix Hangul double-shrink in `ReferenceMask.fromStrokes`; scale demo stroke duration by stroke arc-length + render subtle directional arrowheads.
3. **Complete open stroke refs & fix lookup:** Expand `assets/refs/kana/` from 30 → all 211 KanjiVG kana/dakuten/yōon; key ref lookup by full normalized `glyph` string (fixing `runes.first` yōon collision).
4. **Per-script adaptive style & preference:** Partition `PreferenceModel` per `(scriptId, styleId)` in storage; load hand-aware `StyleProfile` parameters per style (allowing natural 15–25° cursive slant without `"keep it upright"` false hints); enable `mayMerge` on natural cursive/fast pairs; anchor error overlays to the drawn ink's centroid/scale on partial attempts so missing-part ghosts do not warp across the box.

#### Phase B — Tiny On-Device ML Recognizer (`onnxruntime-web` Web Worker)
- **Runtime:** Op-stripped `onnxruntime-web` in a dedicated Web Worker (`web/workers/ml_worker.js`), bridged via `dart:js_interop` behind a pure-Dart `NeuralRecognizer` interface in `lib/grading/neural_recognizer.dart`.
  - Execution provider priority: **WASM SIMD** default for `<3 MB` recurrent models (1–5 ms desktop, 8–25 ms mobile, no `COOP`/`COEP` needed), upgrading to **WebGPU / WebNN** automatically when available and beneficial (e.g., CJK or multi-word CTC batches, `<2 ms` compute).
- **Dual-Evaluator Routing:**
  - *Guided / Acquisition / Calligraphy Mode (`demo`, `trace`, `copy`, or explicit calligraphy drill):* Deterministic geometric grader (Stage 0 + DTW/Fréchet/order) gives exact stroke-level feedback in `<1 ms`.
  - *Fluency / Recall / Cursive / Words / Phrases / Sentences:* Runs **hybrid tiny INT8 ONNX model**:
    1. **Online Stroke Encoder:** Carbune-style resampled stroke deltas `(dx, dy, pen_down, stroke_start)` or fitted cubic Bézier segments → 1D depthwise-separable CNN stem + 2-layer BiGRU (128–256 units) + **CTC head**.
    2. **Order-Invariant 64×64 Micro-CNN Branch:** Fused for CJK, Arabic dots, and Devanagari *shirorekha* so valid out-of-order learner strokes are never falsely rejected.
  - **Model Budget:** `0.5–1.8 MB` INT8 for alphabetic/abjad/abugida/jamo scripts (`ar, ru, he, hi, ko, latn`); `2–5 MB` INT8 for starter/HSK/Jōyō CJK (`zh-Hans, zh-Hant, ja`). Lazy-loaded per active script, cached in OPFS.
  - **Rollout order:** Pilot end-to-end first on **Hangul + Kana** (100% open stroke medians already bundled, fastest calibration loop), then expand systematically to cover **all 8 target scripts** (`hang`, `jpan`, `arab`, `cyrl`, `deva`, `hebr`, `hans`, `hant`).
  - **CTC Word & Sentence Grading:** Replaces brittle sliding-window clipping in `WordGrader`. CTC beam-search outputs top-K transcriptions + per-character time/stroke alignment spans—scoring connected Arabic, Devanagari headlines, Russian cursive, and uneven spacing fairly AND driving exact per-character red/amber highlights on failed words!
  - **Legibility vs. Calligraphy Decoupling:** If the neural evaluator confidently recognizes the target glyph/word above margin against confusables, legibility **passes** (preserving fast flow); geometric/style features still run asynchronously to provide optional non-blocking calligraphy tips.

#### Phase C — 100% FOSS Training Pipeline & Local Personal Adaptation
- **Training data (zero NC/research-only datasets):** `KanjiVG` (CC BY-SA 3.0) + `MakeMeAHanzi`/`AnimCJK` (Arphic PL / LGPL) + Russian Cyrillic CC0 + **synthetic stroke generator** (centerline extraction + OFL handwriting fonts + elastic warp, slant, speed-merge, and dot-offset augmentation) built as reproducible tooling under `tool/ml/`.
- **Local-only personal adaptation & opt-in export:** Accepted attempts already live in IndexedDB (`attempts` store). Learners can:
  1. Enable **local hand adaptation** (prototype/$Q centroid bank + per-script `PreferenceModel` updated strictly on-device so the recognizer adapts to their personal handwriting style).
  2. Explicitly opt in to **Export Anonymous Handwriting Pack** (downloads a privacy-scrubbed JSON/NDJSON bundle of `(script, targetGlyph, normalizedStrokes)` under CC0 that contributors can voluntarily submit to improve the open-source model—never uploaded automatically).

### D6. Beyond Transliteration — Organic Card Enrichment & Polyglot Grounding
Cards stay **radically simple on first sight** and expand organically as mastery climbs (`new → learning → acquired → mastered → fluent`), stored in content schema v2 (`ipa`, `etymology`, `roots[]`, `cognateGroup`, `morphology`, `examples[]`, `idioms[]`):

| Learner Stage on Item / Script | What Appears on the Card | Pedagogical Purpose |
|---|---|---|
| **Stage 1: First Sight (`new` / `learning`)** | Target glyph + simple sound/gloss + 1 short example (no clutter!) | Minimize extraneous cognitive load (Sweller) |
| **Stage 2: Word Pickup (`acquired`)** | **IPA phonetic transcription** + auto-TTS + optional cognate cue; **transliteration fades out** as recall strengthens | Bind Orthography ↔ Phonology (Ehri/Perfetti) |
| **Stage 3: Deepening (`mastered`)** | **Polyglot Echoes** margin note showing cognates/shared roots *only in scripts the learner already knows or studies* (e.g., `بيت ↔ בית (he)`, `чай ↔ 茶 (zh) · चाय (hi)`, `学生 ↔ 학생 (ko)`, `мать ↔ माता (hi) · mother`) + **brief word origin / morphological root** | Exploit Escriba's multi-script interleaving for associative memory |
| **Stage 4: Fluency (`fluent` / phrases)** | **Contextual usage examples** (2–4 word micro-phrases) + **everyday idioms / proverbs** written on ruled lines | Turn writing directly into A1–A2 language comprehension |

### D7. Killing Early-Word Dead Zones & Multi-Facet FSRS
1. **Hangul algorithmic jamo decomposition:** In `lib/app/adapters.dart` (`spellWith`), decompose any Hangul syllable (`0xAC00..0xD7A3`) via Unicode math `(L, V, T)` into its taught jamo keys (plus optional layout gate), immediately unlocking **220/220 domain words** instead of 41.
2. **Devanagari & Han early-word interleaving:** Reorder `deva-hi` so high-frequency vowels/mātrās (`अ आ इ ई + ा ी`) interleave with simple consonants (`क म न र ल`) and add missing `ॉ` (U+0949), unlocking real words by item #4–5 instead of #12. Interleave Han's 8 core strokes with 1–3 stroke characters (`一 二 三 人 大 口 日 月 木 水 火`) and expand starter domain-word characters so domain words unlock early.
3. **Cognate-First Bridge Layer:** Tag internationalisms/cognates relative to `knownLanguages` (`en/fr/es`) and prioritize them as the first 5–10 words per script (zero semantic friction → immediate decoding wins).
4. **Multi-Facet FSRS Scheduling:** Track separate FSRS stability/due states per word/item facet rather than one combined card:
   - `form` (trace/copy/recall of shape)
   - `dictation` (audio-only prompt → write target script)
   - `meaningToWrite` (meaning only, transliteration hidden → write target script)
   - `reading` (target script → recall sound/meaning, quick self-check or spoken confirmation)
   - Word recalls also grant soft review credit to their component letters.
5. **Confusable-Contrast, Joining, Morphological Mini-Lines & Cloze Sentences:**
   - Once both members of a `confusables` or `falseFriendOf` pair are `acquired`, `SessionPlanner` schedules brief interleaved contrast cards (audio or meaning prompted).
   - Implement `ContentTier.formsInContext` (2–3 letter Arabic joining pairs, Devanagari consonant+mātrā matrices, Hangul CV/CVC builders).
   - **Morphological Word-Builder Mini-Lines:** 3-word root/affix families written on a single ruled line so one pattern unlocks a whole lexical family (Arabic trilateral roots `كتب → كتاب → مكتب`, Japanese particle frames `みず を のむ`, Korean polite stems `먹다 → 먹어요`, Russian gender/plural shifts `дом → дома`).
   - **Notebook Cloze Sentences, Illustrated Scenes & Margin-Circle Reading (Tiers 6–8):** Short spoken+written sentences with ruled blank lines (`"Я пью ____"` → handwrite `кофе`), including curated **illustrated scenes** (e.g., Tlatoani & Macron scenes sketched onto the notebook page, asking questions about the scene). Complexity scales organically with fluency: single simple missing word → deeper multi-clause sentences → longer target words → **multiple blanks in one sentence**. On short *i+1* texts, circling an unfamiliar word with the stylus plays Piper TTS and pops a handwritten margin gloss.

### D8. Adaptive Mastery & Kinematic Velocity Engine
- Fix `_expectedFor` to count mastered items **per script**.
- Track **initiation latency** (card ready → first pen-down), **inter-stroke rhythm variance**, and **kinematic smoothness** (NVP + log-dimensionless jerk from Stage 1) on every attempt; require smoothness stability for `MasteryState.fluent`.
- Add a rolling **10-card 85% ZPD controller** (adjusting scaffolding fade rate and new-item pacing smoothly), **group test-out** (4/5 ≥ 90% probes the rest of the group), **burst speed drills** (`"write it 3× smoothly"` for accurate-but-slow items), and **fluent-line summary feedback**.

### D9. Notebook Polish & Direct Exploration
- Fix portrait prompt text wrapping/collision (observed in `docs/ux/phone-portrait-feedback-good.png`).
- Make `AlphabetsPage` glyph cells interactive: tapping a cell opens an inline ruled detail strip (hear letter sound & rotating sample words, view IPA/origin if unlocked, replay stroke-order animation, or `"practice this"` jump).
- Passively alternate font hands (e.g., print + handwritten/italic) on mastered cards to build visual invariance across typefaces.

---

## Risks & Trade-Offs

- **[Piper ONNX voice download size (15–40 MB per active script)]** → Strictly lazy-loaded per selected script into OPFS, with immediate zero-download Web Speech API fallback so first-time users hear audio on second 1 without waiting.
- **[Browser WebGPU / WebNN fragmentation]** → Default tiny `<3 MB` handwriting models to single-threaded **WASM SIMD** (universally supported, zero `COOP`/`COEP` friction, 1–25 ms), and opt into WebGPU/WebNN as progressive accelerators where supported.
- **[Synthetic-trained handwriting ML accuracy vs. real human strokes]** → Train with aggressive realistic augmentation (multiple OFL cursive/hand fonts, elastic distortion, slant, connected ligatures, stroke-order permutations), validate against an expanded adversarial variant harness + real stylus recordings, and keep deterministic Stage 0 as an instant fallback.
- **[Card clutter from idioms/etymology/polyglot links]** → Enforce strict mastery-gated progressive disclosure: new/learning cards remain ultra-minimal; richer layers unlock organically only on acquired/mastered/fluent items and stay tucked neatly in notebook margin notes.
- **[IndexedDB schema v2 migration]** → Additive fields only (`facets`, `perScriptPrefs`, `ttsSettings`, `flowSettings`), preserving 100% of v1 learner history cleanly.

---

## Follow-Ups (Explicitly Deferred After Writing & TTS Core)

- **Rhythmic User Pronunciation / Shadowing:** Encouraging learners to vocalize aloud alongside Piper TTS (MacLeod's *Production Effect*) with an optional subtle breath/rhythm cue—and potentially optional client-side microphone/Whisper-tiny pronunciation feedback—is intentionally deferred so the core experience nails writing velocity and listening first.
- **Post-Mastery Keyboard / IME Bridge:** Once a script reaches handwritten mastery (locking in Wiley & Rapp's visual-motor reading circuit), an optional typing transition mode over the same FSRS words and phrases can bridge learners straight into messaging and typing in their new language.
- **Optional Piper `medium` Voices on R2:** Offer higher-fidelity `medium` voices (`30–60 MB`) as an opt-in download hosted on Cloudflare R2 once the `<25 MiB` `low`-voice baseline is shipping cleanly.
