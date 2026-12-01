# Fluid Learning, Client-Side ML Recognition, Browser TTS & Polyglot Language Acquisition

*Research and codebase audit informing `openspec/changes/fluid-learning-tts-and-ml/` (2026-12-01).*

---

## 1. Codebase Audit Summary (First Runtime Baseline)

The first learning runtime (`openspec/changes/design-learning-runtime/`) provides a strong pure-Dart learning/grading core, zero-idle-frame `CustomPainter` ink rendering, FSRS + per-script Elo scheduling, and a tactile spiral-notebook shell. A deep audit of `lib/`, `assets/`, `tool/`, and `docs/ux/` identified concrete bottlenecks holding back learning velocity, calligraphy quality, and language pickup:

### A. Flow & Velocity Friction
- **Manual `"next"` tap on every card** (`lib/notebook/pages/practice_page.dart`): Even when `autoCheck` commits a crisp `excellent!` recall, the learner must break writing posture to tap `"next"`. No fluency-scaled auto-advance or multi-glyph/line strip mode exists.
- **Ungraded Known-Latin box uses 50% of the page** (`slot-known` in `practice_page.dart`): Present on every card even for fluent recalls and multi-letter words, though never graded or required.
- **`Cover-Write-Compare` does not cover** (`lib/app/view_models.dart`): `PromptCardView.hidesModel` is true only for `Assistance.recall`, leaving the target model visible during CWC.
- **`CompletionDetector` velocity traps** (`lib/grading/completion.dart`, `lib/app/practice_controller.dart`):
  - `CompletionDetector.tier` is `final` and hardcoded to `CompletionTier.glyph` (words never receive the word wait factor).
  - `GapEstimator` only tracks inter-stroke pauses; single-stroke letters (`а, о, ا, د, ر, 一, ㄱ, ㄴ, ㅇ`) emit zero gaps and stay at cold-start (600–900 ms).
  - `wordEvidence` stalls 3–8 s (`incomplete`) if handwritten word width is `< 85%` of font width, even though `WordGrader` stretches X and passes it.
  - Superset confusables force 54.9% of correct Arabic glyphs into `plausible` waits (900–2500 ms).
- **Quick-settings & pinning friction**: `RunStartPage` is read-only for auto-check/pace; `PracticeController.pin(scriptId)` exists in code with zero UI trigger.
- **Cross-script speed-baseline bug**: `_expectedFor` (`practice_controller.dart`) counts mastered items across *all* scripts instead of per-script.

### B. Calligraphy, Brushes & Grading Bottlenecks
- **Script brushes are implemented but unwired**: `BroadNibBrush` (Arabic/Hebrew), `PointedBrush` (Han/Kana), and `MonolineBrush` exist in `lib/ink/render/brushes.dart`, yet `PracticePage` instantiates `WritingCanvas` without passing a brush (defaulting every script to `PressurePenBrush(size: 6)`).
- **25% stroke-demo / hint scale mismatch**: `StrokeOrderDemo` (`lib/notebook/pages/stroke_demo.dart`) and `StrokeHintPainter` map 0..1 coordinates onto 100% of the box while `slotFrame`, `GuidePainter`, and `ReferenceMask.fromStrokes` use `0.8 * box`. Hangul (pre-fitted to 0.8 in `tool/refs/hangul.lua`) is double-shrunk to 0.64 inside `ReferenceMask.fromStrokes`.
- **Stroke-ref coverage & collision**: `han`, `strokes`, `kanji`, and `hangul` have 100% vector refs, while `kana` has only 30/211 (`あ–そ`, `ア–ソ`) and `arab`, `cyrl`, `deva`, `hebr`, `latin` have 0%. `handwriting_grader.dart` keys refs by `glyph.runes.first`, colliding multi-codepoint yōon (`きゃ`) with base kana (`き`).
- **`WordGrader` breaks on cursive & connected scripts** (`lib/grading/word_grader.dart`): Linear X-stretch assumes identical proportional letter widths to the font; square-window clipping breaks Arabic ligatures and shifts *nuqta* dots across window borders (failing `requireDots: true` in both adjacent windows); failed words emit `InkHighlight.none`.
- **Non-adaptive style & global preference**: `StyleProfile` is static per script (flagging cursive slant as `"keep it upright"`); `PreferenceModel` is a single global model across all 9 scripts seeded with Latin weights (`width = 0`); `mayMerge` is `false` on all 288 ref files.

### C. Dictionaries, Language Pickup & Audio Gaps
- **Early-word dead zones** (`lib/app/adapters.dart` `spellWith`):
  - **Devanagari (`deva-hi`)**: Items 1–11 are all vowels → 0 words unlock until item #12; missing `ॉ` (U+0949) blocks 2 domain words.
  - **Korean (`hang-ko`)**: `spellWith` matches precomposed Hangul blocks (`U+AC00..U+D7A3`) instead of decomposing into jamo → 174/220 domain words are unspellable.
  - **Chinese (`hans`/`hant`)**: 21 standalone strokes precede character #1 → 0 words until item #30, and 188/220 domain words are unspellable.
- **Transliteration-only word cards**: `buildWordCard` always displays `"sounds like <translit>"` + meaning together; single-facet FSRS cards never test audio dictation, meaning-to-write recall, or script-to-meaning reading.
- **Single static example per letter & empty tiers 6–12**: Every target letter has ≤1 example word (27 kana have 0); tiers `phrases` through `freeWriting` have no content.
- **TTS data gaps**: Zero audio/TTS exists; `shortWords.ar[].vocalized` and `shortWords.he[].pointed` exist in `assets/content/domains.json` but are discarded by `adapters.dart`; all 220 Arabic/Hebrew domain words are unvocalized/unpointed; Russian stress marks (`U+0301`) are absent; 14 Hebrew `niqqud` entries in `docs/research/content-seed/hebrew.json` are dropped by `tool/content/normalize.lua`.

---

## 2. Cognitive Science & Second-Language Acquisition (SLA)

1. **Writing-to-Read & Perceptual Variability** *(Wiley & Rapp 2021; James & Engelhardt 2012; Li & James 2016; Longcamp et al. 2008)*:
   - Freehand letter production—not passive tracing or typing—activates the adult visual-motor reading network and builds amodal orthographic representations that generalize to untrained reading and spelling.
   - Aggressive scaffold fading (1–2 traces → ghost → start dot → blank recall) paired with multi-typeface exposure (print + cursive/italic/hand) builds invariant symbol recognition.
2. **Letter Ordering, Cognates & Two-Stage Confusables** *(Carnine 1976/1980; Share 1995; Kang & Pashler 2012; Birnbaum et al. 2013)*:
   - Introduce high-utility, visually distinct graphemes that combine into real words by item #4–6.
   - Use **cognates and internationalisms** immediately (Russian *кофе, такси, метро*; Katakana *コーヒー, ホテル*; Arabic *راديو, سينما*; Hebrew *קפה, טקסי*; Korean *커피, 버스*) so semantic load drops to near zero and Share's Self-Teaching Engine ignites on Day 1.
   - **Separate** confusable pairs during initial encoding (Carnine), then explicitly **interleave** them in discriminative-contrast drills once both are acquired (Kang & Pashler; Birnbaum et al.).
3. **Phonological Binding & High-Variability Phonetic Training (HVPT)** *(Blomert & Froyen 2010; Logan, Lively & Pisoni 1991; Thomson 2018; Johns et al. 2016; MacLeod et al. 2010)*:
   - Sub-second audio immediately upon stroke completion cements arbitrary grapheme-phoneme binding.
   - Rotating **3–5 distinct sample words per letter** across initial, medial, and final word positions prevents overfitting to a single anchor word, teaches positional allophones, and passively seeds vocabulary.
4. **Beyond Transliteration — Triadic Lexical Quality & Polyglot Resonance** *(Ehri 2005/2014; Perfetti 2007; Roediger & Karpicke 2006; Nation Four Strands)*:
   - High-quality lexical memory binds **Orthography + Phonology + Semantics**—which requires moving past visual transliteration into audio dictation, meaning-to-write recall, and reading recall.
   - **Progressive card enrichment** prevents novice cognitive overload while rewarding fluency: simple gloss/sound on first encounter → **IPA & pronunciation** on words → **etymology, morphology, usage examples, and idioms** on mastered/fluent cards.
   - **Cross-Script / Cross-Language Grounding ("Polyglot Resonance")**: Interleaving Escriba's 8 scripts lets shared etymological roots reinforce memory across radically different writing systems:
     - *Semitic roots* (`ar ↔ he`): `بيت / בית` (house), `سلام / שלום` (peace), `كتاب / כתב` (write/book), `شمس / שמש` (sun), `ماء / מים` (water), `يد / יד` (hand).
     - *Sino-Xenic cognates* (`zh-Hans ↔ zh-Hant ↔ ja ↔ ko`): `山` (*shān / san / 산*), `水` (*shuǐ / sui / 수*), `学生 / 學生 / 学生 / 학생`, `电话 / 電話 / 電話 / 전화`.
     - *Indo-European cognates* (`en/fr/es ↔ ru ↔ hi`): `mother/mère/madre ↔ мать ↔ माता`, `name/nom/nombre ↔ имя ↔ नाम`, `two/deux/dos ↔ два ↔ दो`, `new ↔ новый ↔ नया`.
     - *Silk Road & Wanderwörter* across all families: **tea** (`茶 / 차 / чай / चाय / شاي`), **coffee** (`قهوة / קפה / кофе / コーヒー / 커피 / 咖啡`), **sugar** (`سكر / סוכר / сахар / शर्करा / sugar / azúcar / sucre`).

---

## 3. Calligraphy Motor Learning, Flow & Velocity Scaling

1. **Guidance Hypothesis & Kinematic Fluency** *(Winstein & Schmidt 1990; Plamondon Sigma-Lognormal; Viviani Isochrony/Homothety)*:
   - Over-tracing builds reliance on visual rails and weakens internal motor planning.
   - Fluent handwriting exhibits smooth, bell-shaped velocity profiles (low sub-movement fragmentation / low NVP) and invariant relative sub-stroke timing. Broad-edge nibs (*qalam* for Arabic/Hebrew) give intrinsic visual ductus feedback.
2. **Flow Channel, Automaticity & Continuous Writing** *(Csikszentmihalyi 1990; Wilson et al. 2019 85% Rule; Fitts & Posner 1967; Logan 1988; Nielsen/Doherty)*:
   - Optimal learning peaks at **~85% accuracy**; ink echo `<100 ms`; commit & transition `<400 ms`.
   - Track **initiation latency**, **inter-stroke interval (ISI)**, **velocity smoothness**, and **hint-free streak** per glyph/bigram to silently fade guides, compress auto-advance pauses (`~700 ms` novice → `~200–250 ms` fluent), collapse the Known-Latin reference, and graduate learners to continuous ruled-line strips.
   - **Hybrid Spatial + Temporal Segmentation** *(Apple Scribble / Gboard pattern)*: On a continuous line, starting a stroke past the character advance boundary (LTR or RTL) **instantly commits** the previous glyph without waiting for dwell timers; adaptive dwell acts only as fallback.

---

## 4. Client-Side ML Handwriting Recognition (WASM / WebGPU / WebNN)

- **Runtime:** Custom op-stripped **`onnxruntime-web`** running in a Web Worker (~1.5–3 MB brotli). Single-threaded **WASM SIMD** delivers **1–5 ms** (desktop) / **8–25 ms** (mobile) on `<5 MB` models without requiring `COOP`/`COEP` headers; **WebGPU** and **WebNN** execution providers accelerate larger CJK/line models (`<2 ms` compute) when available.
- **Two-Tier Hybrid Evaluator:**
  1. **Guided / Calligraphy Evaluator (Deterministic Geometric, `<1 ms`, 0 MB ML):** Upgraded Stage 0 + DTW/Fréchet/tangent-cosine against vector stroke medians (`KanjiVG` CC-BY-SA, `MakeMeAHanzi`/`AnimCJK` LGPL/Arphic, authored SVG centerlines for `ar/ru/he/hi/ko`).
  2. **Fluency / Cursive / Word & Sentence Evaluator (Tiny INT8 ONNX):** Hybrid **Online-Stroke Encoder** (Carbune-style Bézier/stroke deltas → 1D depthwise-sep CNN + 2-layer BiGRU + **CTC head**) + **64×64 Micro-CNN** raster branch (order-invariant for out-of-order learner strokes & diacritics).
     - Quantized sizes: **0.5–1.8 MB** (INT8) per alphabetic/abjad/abugida/jamo script; **2–5 MB** (INT8) for starter/Jōyō/HSK CJK—all well below Cloudflare Static Assets' 25 MiB per-file limit, lazy-loaded per active script and cached in OPFS / Cache API.
     - **Why CTC:** Implicitly aligns connected Arabic ligatures, Devanagari *shirorekha*, Russian cursive, uneven spacing, and multi-word sentences—eliminating brittle sliding-window clipping and producing per-character alignment highlights.
- **FOSS Data Licensing Strategy:** Classic academic datasets (`CASIA`, `IAM-OnDB`, `KHATT`, `OnHW`) carry non-commercial/research-only licenses and MUST NOT be used. Train strictly on permissive data (`KanjiVG` CC-BY-SA, `MakeMeAHanzi`/`AnimCJK` LGPL/Arphic, Russian Cyrillic CC0) + **synthetic perturbed strokes** rendered/centerline-extracted from OFL fonts (elastic warp, slant, stroke-merge, dot jitter), plus optional local-only personal-hand adaptation and explicit user-triggered anonymous CC0 stroke export.

---

## 5. Browser-Side Multilingual TTS Architecture

Pre-rendering audio for every word, future sentence, idiom, and usage example would grow without bound. Keeping synthesis in the browser bounds storage to a fixed per-language voice footprint:

1. **Primary Offline Neural TTS — Piper ONNX / WASM (Tier 1, lazy-cached in OPFS):**
   - High-quality VITS ONNX voices running locally in a Web Worker via `onnxruntime-web` (shared with the handwriting ML runtime!).
   - **100% license-compatible**: Escriba is **GPL-3.0**, matching `piper1-gpl` / `espeak-ng` WASM (GPLv3) and MIT voice weights.
   - Voice weights (`low`: ~15–20 MB; `medium`: ~30–60 MB, hosted on Cloudflare R2 if >25 MiB) are downloaded lazily only for the learner's active scripts and cached in OPFS for offline use.
   - *Coverage note:* Piper covers `ar`, `ru`, `zh-CN`, `hi`, `ja`, `ko`, `he` (check/bundle lightweight G2P for `ja/ko/he` and `zh-TW` mapping/fallback).
2. **Zero-Download Immediate Fallback — Web Speech API (`window.speechSynthesis`, Tier 2):**
   - Used immediately before a Piper voice finishes downloading (or if the user prefers zero downloads), gated by matching `voice.lang`, synchronous gesture unlock on iOS Safari, and `<180`-char chunking to avoid Chrome's 15-second stall.
3. **Ergonomics at High Speed:**
   - Pre-synthesize `N+1` audio in the background (`<150 ms` onset budget).
   - **Strict flush-and-kill** interruption (15–30 ms fade-out) whenever the user advances or begins writing—never stack stale utterances.
   - **Velocity-aware cadence gating:** Speak rotating sample words after single-letter wins and full words/phrases on completion; suppress per-letter chatter mid-word; gently scale speech rate (`0.85×` new → `1.0–1.15×` fluent).
   - **TTS-clean text fields:** Feed `vocalized` (Arabic), `pointed` (Hebrew), `stressed` (Russian `U+0301`), `kana` (Japanese), and carrier syllables/names for standalone consonants or silent signs—independent of what is displayed visually.

---

## 6. Key References

- **SLA & Literacy:** Wiley & Rapp (2021) *Psych. Science*; James & Engelhardt (2012) *Trends Neurosci. Educ.*; Li & James (2016) *JEP: General*; Longcamp et al. (2008) *J. Cogn. Neurosci.*; Carnine (1976, 1980); Share (1995) *Cognition*; Ehri (2005, 2014); Perfetti (2007); Blomert & Froyen (2010); Logan, Lively & Pisoni (1991); Thomson (2018); Johns, Dye & Jones (2016); MacLeod et al. (2010); Roediger & Karpicke (2006); Kang & Pashler (2012); Birnbaum et al. (2013); Nation *Four Strands*.
- **Motor Learning & Flow:** Winstein & Schmidt (1990); Plamondon *Sigma-Lognormal*; Viviani *Isochrony/Homothety*; Csikszentmihalyi (1990); Wilson et al. (2019) *Nature Comms.* (85% Rule); Fitts & Posner (1967); Logan (1988); Casiez et al. (2012) *1€ Filter*.
- **Recognition & Open Data/Engines:** Wobbrock et al. (`$1`), Vatavu et al. (`$P/$P+/$Q`), Carbune et al. (Google Digital Ink Bézier+BiLSTM+CTC), `onnxruntime-web`, `KanjiVG` (CC BY-SA 3.0), `MakeMeAHanzi` / `AnimCJK` (Arphic PL / LGPL), `OHF-Voice/piper1-gpl` (GPLv3).
