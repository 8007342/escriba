# Audit: `fluid-learning-tts-and-ml` (feb09a0..de0c6b1)

Date: 2026-12-04. Audited commit: `de0c6b1` (`integration`, same content merged to `main`).
Range: 14 commits, 314 files, +41,250 / −15,182 (about 33,000 of the added lines are
`assets/content/*.json`; the `lib/` change is about 5,500 lines).
Baseline for regressions: `feb09a0`, built against `openspec/changes/design-learning-runtime/`.

How to read this: every finding says whether it was **verified** (code read end to end, or
measured) or **inferred** (a behavioural prediction that was not executed). Nothing in
production code was changed by this audit.

## Summary

The change ticks all 33 tasks in Groups 1–9. The pure-Dart flow work (brushes, stroke-demo
geometry, kana refs, Hangul decomposition, quick settings, auto-advance, content reordering)
is real and tested. The two headline features are not what the tasks and docs say:

- **"Tiny on-device ML"** is a 64-feature nearest-prototype table (one `MatMul`), 2.5–18 KB per
  script. For Arabic, Cyrillic, Devanagari and Hebrew the prototypes are hash-seeded random
  curves that have nothing to do with the letters. `onnxruntime-web` is never loaded, so the
  Web Worker always answers "fallback". There is no CNN, no BiGRU and no CTC model.
- **"Offline Piper TTS"** cannot run: no ONNX runtime, no phonemizer, and no UI calls the voice
  download. Speech is the browser's Web Speech API only.

Meanwhile the matcher is wired into word grading for every script. Measured with the bundled
models, it almost never overrules a failed word (1 of 1,200 wrong-ink trials), so it does
little harm there, but it also decides which letters of a failed word are marked in red,
and for four scripts that choice is noise.

Checks run on `de0c6b1`: all green (analyze clean, 521 tests pass, strict OpenSpec validation
passes, release build succeeds). The green suite does not cover the points above: the ML and
TTS tests exercise fakes or feed the matcher its own reference data.

One finding predates this range but matters more now that the app has an install button:
the release build's service worker is Flutter's self-unregistering stub, so the installed
app does not work offline (S1-6).

## Check results

| Check | Result |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test --concurrency=2` | 521 passed, 0 failed, 0 skipped (3 min 41 s) |
| `test/perf/idle_frames_test.dart` | 12 passed (run again on its own); every section still settles to zero scheduled frames, including quick settings open and closed |
| `test/grading/variant_harness_test.dart` | passed; table below |
| `openspec validate --all --strict` | 2 passed, 0 failed |
| `flutter build web --release` | succeeded: 560 files, 44.7 MiB, largest file 6.9 MiB |

Skipped tests: none (`skip:` appears nowhere under `test/`).

Variant harness on `de0c6b1` (limits: false reject ≤ 2% overall and ≤ 5% per script):

| script | correct variants | false reject | delayed | confusables accepted | other letters accepted |
|---|---|---|---|---|---|
| latn | 262 | 0.0% | 12.6% | 0.0% | 0.0% |
| cyrl | 256 | 0.0% | 0.0% | 0.0% | 2.1% |
| arab | 286 | 0.7% | 54.9% | 0.0% | 0.0% |
| hebr | 256 | 4.7% | 12.5% | 2.3% | 0.0% |
| deva | 256 | 0.0% | 20.7% | 0.0% | 2.1% |
| jpan | 256 | 0.8% | 0.0% | 0.0% | 0.0% |
| hans | 256 | 0.0% | 0.0% | 0.0% | 2.1% |
| all | 1828 | 0.9% | 15.0% | 0.7% | 0.9% |

These match the last table in `docs/research/error-highlighting.md` (for example `hebr`
4.7% / 12.5%), so single-glyph geometric grading has not regressed. Two limits of that
statement: the harness builds its graders without the recogniser, and it has no Hangul row
and no word cases.

## Findings

Severity: **S1** ships wrong behaviour or a false claim that affects learners or licensing;
**S2** real defect or regression with limited reach; **S3** gap, polish or hygiene.

### S1-1. Four of eight "models" are random curves; none is a neural network

- `tool/ml/train_export_onnx.lua:236-262` (`synthetic_strokes_for`) builds 1–3 quadratic
  Béziers from an FNV hash of the glyph's bytes. It is used whenever a script has no stroke
  refs, and `:288-297` gives `refs = {}` for `arab`, `cyrl`, `deva`, `hebr`.
  `assets/models/manifest.json` confirms `refStrokeClasses: 0` for those four (32, 33, 69 and
  41 classes).
- There is no training. Each class weight is the mean of five affine-augmented feature vectors
  of one reference (`:299-352`). The graph is `DequantizeLinear → MatMul → Add` (`:117-131`).
  File sizes are 2.5–18 KB against a specified 0.5–5 MB CNN+BiGRU+CTC.
- `hang`, `jpan`, `hans`, `hant` do use real stroke refs (108, 262, 88, 88 classes), so they
  are honest nearest-prototype matchers, not neural models.
- Verified by reading the tool and the manifest.
- Recommendation: remove the four random models now (or gate every use of them off), rename
  the feature to what it is (prototype matcher), and untick 6.1.

### S1-2. The matcher picks the red letters on every failed word, and can overrule the grader

- `lib/app/services.dart:176` passes `neural` to `WordGrader` for all scripts.
  `lib/grading/word_grader.dart:67-68,127`: `legible = ctcStrongPass || (overall.legible && failed.isEmpty)`,
  so a "strong pass" overrides both the whole-word and the per-window stage-0 verdicts.
- "CTC" is not a sequence model: `lib/grading/neural_recognizer.dart:387` cuts the ink into
  equal-width slices, one per code point, and a slice "matches" when the expected class is
  within 0.06 of the best score (`:428`). That is the equal-slice windowing the design said
  it replaced, with a looser pass rule. Code points are not graphemes, so Devanagari mātrās
  and Arabic joining forms get their own slice.
- Measured (temporary probe, bundled models, pure Dart; ink was 3–5 random KanjiVG kana laid
  side by side, expected word was random letters of the script):

  | script | wrong ink "strong pass" | slices judged "matched" |
  |---|---|---|
  | cyrl | 1 / 300 | 173 / 1201 (14%) |
  | arab | 0 / 300 | 159 / 1187 (13%) |
  | hebr | 0 / 300 | 147 / 1194 (12%) |
  | jpan | 0 / 300 | 43 / 1223 (4%) |

  So the override almost never passes wrong ink. The other half of the result is the
  problem: for `cyrl`, `arab`, `hebr` (and `deva`) the prototypes are random, so a slice
  "matches" at the same chance rate whether the letter is right or wrong. On a failed word
  `word_grader.dart:142-143` marks the "unmatched" slices in red, which is about 86% of the
  letters picked without regard to what was written. Before this range a failed word had no
  per-letter marks; now it has misleading ones. (The chance-rate claim for correct ink is by
  construction of the prototypes; there are no Cyrillic, Arabic, Hebrew or Devanagari stroke
  refs to measure it with.)
- Even where the prototypes are real, the matcher is fragile. Kana medians recognised as
  themselves: 201/211 clean, 200/211 at 0.12 slant, 147/211 at 0.3 slant, and 112/211 (53%)
  with ±4% point jitter. Real handwriting is further from the reference than that.
- The glyph override (`lib/grading/handwriting_grader.dart:83-116`) has the same shape
  (score ≥ 0.72, margin ≥ 0.08) but only runs when the style key contains `cursive`
  (`lib/app/services.dart:173`), not on recall cards as task 6.3 says. Measured with kana ink
  against a random target among four candidates (the shape of a real call, which passes the
  target plus its confusables): accepted 32/600 `cyrl`, 22/600 `arab`, 32/600 `hebr`,
  43/600 `deva`, so 4–7% of unrelated scribbles would be passed as the target letter.
- No test measures false accepts on this path. `test/grading/variant_harness*` builds graders
  without `neural`; `test/grading/group6_neural_grader_test.dart:167-212` uses a `_FakeNeural`
  with canned output; the "pilot recognition" tests (`:110-136`) feed back the same reference
  strokes the weights were built from.
- Recommendation: stop building highlights from spans for scripts without real refs (return
  to the failed-window highlight, which is geometric), remove the two overrides until a
  wrong-word and scribble case set through `LocalNeuralRecognizer` is in the variant harness
  with a false-accept ceiling, and untick 6.3 and 6.4.

### S1-3. `onnxruntime-web` is never loaded; both workers always fall back

- `web/workers/ml_worker.js:67` and `web/workers/tts_worker.js:109` test
  `typeof self.ort === 'undefined'`. Neither worker calls `importScripts`, `web/index.html`
  has no runtime script, and no `ort*.js`/`.wasm` is in the repository or the build.
- Effect: every glyph check on a `cursive` style posts to the worker, gets
  `{ok:false, fallback:true}` and then runs the Dart matcher
  (`lib/grading/neural_recognizer_web.dart:122-160`). WebGPU/WebNN/WASM-SIMD selection, OPFS
  model caching and "zero main-thread blocking" are unreachable; inference runs on the main
  thread. Task 9.2 ("benchmark ONNX latency and Piper synthesis across browsers") is ticked
  with no benchmark artefact in the repository.
- Latent bug if ORT is ever added: `ml_worker.js:42-49` reads OPFS before the network with no
  version key, so an updated model is never picked up.
- Verified by reading and in the release build: `build/web` contains the two worker files
  and no ONNX runtime file of any kind.
- Recommendation: delete both workers until there is a real model, or vendor ORT (MIT) and
  add a version key from `manifest.json`. Untick 6.2 and 9.2.

### S1-4. Piper TTS cannot run; the catalogue points at restricted voices

- No runtime (S1-3). No phonemizer: `tts_worker.js:128-135` maps raw text characters through
  `phoneme_id_map`, which is keyed by espeak phonemes, so even with ORT the output would be
  noise for every language.
- `upgradeVoice` (`lib/audio/speech_web.dart:314`) has no caller in `lib/`, so no voice is
  ever downloaded. That is fortunate for privacy (see S2-6) but task 4.2 is not delivered.
- Catalogue (`tts_worker.js:11-44`): no `ja-JP`, `ko-KR` or `he-IL` (five of eleven packs);
  the "low" entries for `ru`, `hi`, `es` are `medium` files (60 MB class, not "<25 MiB");
  `zh-TW` reuses a `zh_CN` voice.
- Licences are unclear and at least partly incompatible with the project's rule. From memory,
  not checked against the model cards: `ru_RU-ruslan` (RUSLAN corpus, CC BY-NC-SA),
  `en_US-lessac` (Blizzard Challenge licence), `es_ES-sharvard` look non-commercial or
  restricted. `docs/research/fluid-learning-ml-and-tts.md:94` calls the voices "MIT voice
  weights", which is wrong.
- Recommendation: describe TTS as "browser voices (Web Speech)" in README and specs; remove
  the worker or keep it behind a flag; before any voice ships, read each `MODEL_CARD`, show
  the licence in the download prompt and drop NC voices. Untick 4.2.

### S1-5. Ticked tasks whose features are unreachable in the app

Verified by call-site search in `lib/`:

| Task | Claim | Reality |
|---|---|---|
| 7.1 | Fluency strips with spatial-boundary commit | `presentFluencyStrip` (`lib/app/practice_controller.dart:564`), `commitStripCell` (`:652`) and `stripCellIndexForX` (`lib/notebook/pages/fluency_strip.dart:13`) are called only from `test/learning/group7_velocity_zpd_test.dart`. `FluencyStripRow` is a display row; there is no continuous writing line. |
| 5.4 | Tiers 6–8, word-builder mini-lines, cloze scenes, margin-circle lookup | `presentMorphLine` (`:796`) and `presentClozeScene` (`:854`) are called only from themselves (`:1895`, `:1903`) and tests. `phrasesFor`, `morphLinesFor`, `clozeFor` (`lib/content/enrichment.dart:338-343`) have no production caller. "Margin circle" is a tap `GestureDetector` (`lib/notebook/pages/practice_page.dart:278-280`). Data: 17 phrases, 8 morph lines, 10 cloze scenes. |
| 7.3 | Burst drills | The planner emits a card with `stripCount: 3` (`lib/learning/session_planner.dart:1159`) that is shown as one ordinary recall card; `stripCount` is read nowhere. ZPD `support` has no effect; `accelerate` adds one rung skip. |
| 5.1/5.2 | Multi-facet FSRS | Facet cards are stored (`lib/learning/item_state.dart:88-92`) but due selection still uses the primary card, which every facet attempt also reviews. The `reading` facet is never issued. |
| 6.3 | Neural routing for recall/fluency/words | Keyed on the style id containing `cursive` (`lib/app/services.dart:173`). |
| 9.2 | Benchmarks across browsers | No artefact. |
| 9.3 | Screenshots and "validate on real stylus hardware" | Commit `293faa8` changes only 14 PNGs; none shows quick settings, a strip or Echoes. `docs/e2e/2026-11-29-headless-chromium.md:13` still lists pen hardware as not covered. The iPhone tap bug below was reported by a user after this tick. |

Latent bug if the unreachable paths are wired: `_activeMorphLine`, `_activeClozeScene` and
`_stripTargets` are cleared only in `next()`, so `pin()` or "start over" leaves the card
flagged synthetic and later real cards are not recorded (`practice_controller.dart:1746`).

Recommendation: untick 5.4, 6.1–6.4, 7.1, 7.3, 9.2, 9.3 and 4.2 in `tasks.md`, or move them
to a follow-up change, so the next reader does not build on them.

### S1-6. The installed app is not offline-capable (pre-existing, newly material)

- `build/web/flutter_service_worker.js` from the pinned Flutter 3.47.7 is 784 bytes: on
  activation it calls `self.registration.unregister()` and reloads its clients.
  `flutter_bootstrap.js` carries the note "Flutter's service worker is deprecated and will be
  removed". Nothing is precached and there is no other service worker in `web/`.
- README line 7 says "installable, offline-capable via Flutter's service worker"; the
  proposal says "No network needed once active script assets are cached". Neither holds.
  This range adds icons and an "install app" button, so learners are now invited to install
  something that shows a browser error page without a connection.
- The Flutter pin did not change in this range, so this is not a regression of it. Verified
  in the build output; not tested in a browser.
- Side effect that is good news for first load: nothing is precached, so a first visit
  fetches only what it uses (see Size and performance).
- Recommendation: add a small hand-written service worker in `web/` (cache-first for
  `/assets/`, `/canvaskit/` and fonts, network-first for the entry points already marked
  `no-cache` in `web/_headers`), with a test that the file in `build/web` is not the stub.

### S2-1. iPhone: finger taps land about 1 cm low (reported; not fixed here)

No cause was found in the diff. Verified unchanged since `feb09a0`: the ink input path
(`lib/ink/input/listener_ink_source.dart:66-67` uses `e.localPosition`), `ink_surface.dart`,
`writing_canvas.dart`, `lib/notebook_ui/gestures.dart`, the viewport meta, `web/manifest.json`
display mode, the Flutter pin (3.47.7) and `SafeArea` (`lib/notebook/desk.dart:24`). The diff
adds no `Transform`, `globalToLocal`, `devicePixelRatio`, `viewPadding`, text field or focus
node. `lib/grading/local_hand_adapter.dart` normalises strokes for storage and applies no
offset to input. The one `lib/ink` change (`ink_controller.dart:131-137`) affects pen hover only.

Hypotheses, all inferred, most likely first:

1. **Safe-area mismatch in the host page, pre-existing and newly exposed.** One centimetre is
   the 47–59 CSS px top inset of a notched iPhone. `web/index.html:19,24` combines
   `viewport-fit=cover` and `apple-mobile-web-app-status-bar-style: black-translucent` with
   `html, body { height: 100% }`. If the layout viewport is displaced by the inset, every tap
   (buttons too) lands low by exactly that amount. This range adds real icons and an install
   affordance, so home-screen standalone use, where `black-translucent` applies, is now likely.
   A stylus on Windows/Linux has no inset, which fits the report.
2. Flutter's `SafeArea` padding and the engine's pointer origin disagreeing on iOS Safari
   (`lib/notebook/desk.dart:24`, unchanged).
3. Not the cause of a uniform offset, but a real input defect: the quick-settings backdrop is
   `HitTestBehavior.translucent` (`lib/notebook/notebook.dart:491-496`), so the tap that closes
   the sheet probably also reaches the writing slot underneath and leaves a dot that auto-check
   may grade.

For whoever is fixing it: on the device log `visualViewport.offsetTop`, `window.scrollY`, the
`flutter-view` bounding rect top, `env(safe-area-inset-top)`, and a tap's `clientY` against
Flutter's `localPosition`; compare a Safari tab with the home-screen app. Candidate fixes:
`position: fixed; inset: 0` (or `100dvh`) on `body`, or dropping `black-translucent`.

### S2-2. Contrast and burst cards pre-empt due reviews every round

- `lib/learning/session_planner.dart:466` orders
  `_nextPlacement ?? _nextGroupTestOut ?? _nextContrast ?? _nextBurst ?? _nextRegular`.
- `_contrastedPairs` (`:260`) and `_burstScheduled` (`:265`) are per-planner fields, and a
  planner is built per round (`lib/app/practice_controller.dart:380`), so every acquired
  confusable pair yields two recall cards at the start of every round, before due reviews.
- `_nextContrast` has no `_scriptAllowed` check, so it ignores a pinned script and the
  "more of" choices on the "so far" page (a regression against the practice-bookmarks spec).
- Verified in code; the size of the effect on a real profile is inferred.
- Recommendation: place after due reviews, cap at one or two pairs per session, persist the
  pair history, honour `_scriptAllowed`.

### S2-3. Auto-check loosened; tests edited to match

- `lib/grading/completion.dart:154,157`: `wordComplete` 0.90 → 0.65 and `wordIncomplete`
  0.85 → 0.55. A seven-letter word with five letters written can now classify as complete
  and be checked while the learner is still writing.
- `_schedule(at: penUp)` (`:887-902`) starts the wait at pen-up rather than when the estimate
  arrives, so on a slow phone the deadline can already have passed and the check fires at once.
- `velocityFactor` (0.55–1.35) multiplies every wait for every script on top of the gap
  estimator (`:687-690`).
- `test/grading/completion_test.dart:281-282` was edited from 0.87/0.95 to 0.60/0.72 to fit.
- Inferred impact: more premature "not yet" verdicts on words, which the earlier spec
  (auto-check D11) was tuned to avoid. The variant harness "delayed" metric still passes
  (see check results) but has no "checked too early" metric for words.
- Recommendation: add an early-check metric for partially written words to the harness and
  retune; anchor the deadline at `max(penUp + wait, now + minimum)`.

### S2-4. Auto-advance behaves differently for pen and finger

- Default on, 220–900 ms after the verdict (`lib/app/practice_controller.dart:174-188`). That
  leaves little time to use the thumbs rating or "compare with model".
- Any `InkEvent.hover` cancels it with no re-arm (`:1471`). A stylus normally hovers after
  lifting, so pen users will often get no advance while finger users always do. Inferred.
- If speech never reports the end of playback, `_advanceAfterAudio` waits indefinitely
  (manual "next" still works). Timer hygiene is otherwise sound (verified: cancelled in
  `dispose`, `_clearCard`, `setCardShown(false)`, undo, clear, rate; card identity checked).
- `test/app/auto_check_test.dart` now forces `autoAdvance` off, so the default configuration
  is not what the auto-check tests exercise.

### S2-5. Existing learners lose their trained preference model

`lib/app/services.dart:588` keys preference models by style id. The v1 `preferenceModel` and
`preferenceRatings` are neither migrated nor consulted when a style key is present. Verified.
Recommendation: seed each script's default style from the v1 model on first load.

### S2-6. Privacy and security

- **Nothing new leaves the device today** (verified: the only remote URL in `lib/` and `web/`
  is `HF_BASE` in `tts_worker.js:9`, and its only trigger, `upgradeVoice`, has no caller).
- If that download is wired: it sends the learner's IP and chosen language to
  `huggingface.co` from the app origin with no consent text. Add an explicit prompt naming
  the host, size and licence.
- **Web Speech may be a network voice.** `_findMatchingVoice`
  (`lib/audio/speech_web.dart:252-275`) takes the first voice matching the language and does
  not check `voice.localService`. In Chrome the "Google" voices synthesise on Google's
  servers, so every practised word is sent there, which contradicts "all TTS synthesis runs
  on-device" (proposal, Privacy). Inferred from the API contract, not observed on the wire.
  Recommendation: prefer `localService === true`; use a remote voice only after an opt-in.
- **No Content-Security-Policy** in `web/_headers` (pre-existing). With a third-party fetch in
  the code it now matters: add `default-src 'self'; connect-src 'self'` (plus the voice host
  if ever enabled), `worker-src 'self'`, `script-src 'self' 'wasm-unsafe-eval'`.
- **Local hand adaptation defaults on** (`lib/app/services.dart:238`), where the design says
  the learner "can enable" it. Data stays in IndexedDB (verified); the CC0 export carries
  normalised x/y only, with no timestamps, pressure or ids (verified).
- **Self-reinforcing acceptance:** `neural_recognizer.dart:330` raises a class score to the
  best similarity with any stored personal sample, and samples are stored on every legible
  attempt (`services.dart:241-246`). One wrongly accepted attempt makes the next one easier
  to accept. Also: the whole bank is rewritten to prefs on every legible attempt, stored
  samples are not replayed into the recogniser after a restart, and "erase all" does not
  clear the in-memory prototypes.

### S2-7. Licensing

| Asset | State |
|---|---|
| `assets/models/LICENSE.txt`, manifest `source` | **False for four models**: says "OFL font & parametric stroke prototypes" and "OFL Amiri/Noto Naskh synthetic cursive strokes"; no font is read (S1-1). Written by the tool at `train_export_onnx.lua:421-433`. |
| `jpan.onnx` | Derived from KanjiVG medians: a CC BY-SA 3.0 derivative. Must be labelled as such and kept as separately licensed data; CC BY-SA 3.0 is not one-way compatible with GPL-3.0 (only 4.0 is). |
| `hans.onnx`, `hant.onnx` | Derived from Make Me a Hanzi medians (Arphic PL for the glyph data, LGPL for the project's own additions). The file says "Arphic PL / LGPL"; state which part is which. |
| `assets/refs/kana/` (211 files) | OK: each file has `source` and `license`; `ATTRIBUTION.txt` and `KANJIVG-COPYING.txt` present. Missing the "separately licensed data, not GPL" sentence that `assets/refs/han/NOTICE` has. |
| Fonts | Unchanged (22 files, OFL texts and `SOURCES.txt`). |
| Icons | Procedural, Go standard library (`tool/pwa/generate_icons.go`). |
| `assets/content/enrichment.json` | Declares "CC0-1.0 / GPL-3.0 (original…)" with no `sources` block. Texts read as short original sentences and factual etymologies; no copied proverb or quotation was seen (inferred from reading, not provable). Pick one licence and add provenance. |
| "Macron" scenes | `enrichment.json` (cloze scenes from line 543) and `lib/notebook/pages/scene_illustration.dart:148-185` draw a beret-and-scarf figure named "Macron" beside Tlatoāni. It reads as the living French president. Presumably the diacritic is meant; rename or document as a fictional mascot. |
| Piper voices | Not bundled; see S1-4. |
| Repository | No top-level `NOTICE`/`THIRD_PARTY`. The Settings attributions (`lib/app/real_view_models.dart:427-446`) list KanjiVG and Make Me a Hanzi but not the models. |

### S2-8. Content schema v2 is thinner than tasks 3.3/3.4 say

Counted with Lua over `assets/content/`:

| Field | Reality |
|---|---|
| Hebrew `pointed` | 0 anywhere; Hebrew reuses `vocalized` (72 examples) |
| Russian `stressed` / U+0301 | 0 in `cyrl-ru.json` and `domains.json` |
| Japanese `kana` on examples | 0 |
| `domains.json` | still `schema: 1`; none of the 220 words has TTS fields |
| IPA | 0 in `hans`, `hant`, `hira`, `kana`, `jpan-kanji`; `hang` 40/108; `deva` 57/69 |
| Items with ≥ 3 examples | `hans` 21/88, `kana` 18/106, `jpan-kanji` 9/51, `hang` 38/108 |
| `etymology`, `cognateOf`, `cognateGroup`, `morphology` on pack items | 0 of 768 (only 22 words and 18 groups in `enrichment.json`) |
| Repeated examples | खिड़की ×6, だいどころ ×5, カレンダー ×5 |

`test/content/group3_schema_v2_test.dart:40-62` checks one letter (ب) and two words, so it
passes whatever the coverage is. Hangul: decomposition maths and double finals are correct
(`lib/app/adapters.dart:133-157`) and all 220 words decompose, but `:272-275` drops
single-syllable words and words over seven components, leaving about 159 usable (estimate;
the test asserts `> 180` candidates before that filter).

### S3. Smaller items

- **Cover-Write-Compare** covers only on pen-down (`practice_controller.dart:1439-1441`); the
  1.2 s preview timer in D2 does not exist.
- **Font alternation (8.2)** only in one word-card builder (`:1021-1026`); grading and the
  compare overlay use the base style, so the overlay can show a different hand than the prompt.
- **"practice this"** (`lib/app/real_view_models.dart:260-265`) swaps the card but does not
  turn the notebook to Practice, and bypasses the planner.
- **Fluent gate** needs median smoothness ≥ 0.65 (`lib/learning/mastery.dart:511`) from a
  velocity-peak count on unsmoothed samples (`lib/grading/kinematics.dart`). With real
  60–240 Hz input the peak count is probably high and the score near 0, so `fluent` may be
  unreachable. Inferred; tests use synthetic strokes. Needs a recorded-ink check.
- **Soft credit** applies a full FSRS review to component letters with no attempt record.
- **iOS speech unlock:** `speak()` awaits a worker round trip (up to 4 s) before
  `speechSynthesis.speak` (`speech_web.dart:157-181`), and `unlockFromGesture` (`:136`) only
  calls `getVoices`. iOS Safari needs the first `speak` inside a user gesture, so auto-played
  audio may be silent on iPhone. Inferred.
- **Known-slot collapse** is unconditional (`showKnownSlot` defaults false, no UI toggle),
  not "after calibration"; acceptable while calibration has its own page.
- **Rule alignment:** new prompt rows use raw `SizedBox(height: 4/6)`, `Wrap` and padding
  inside `PageRow`s (`practice_page.dart:264-266`, `fluency_strip.dart:57`), off the ruled
  grid; the "quick" tab at 65% width may overlap the nav tabs on narrow portrait (not measured).
- **Tests changed in the range:** `e2e_test.dart:69` (`lines.last` → exactly one recorded),
  `idle_frames_test.dart:111` (feedback assertion replaced by `done == 1` because auto-advance
  moves on; open/closed quick-settings idle checks added, so not weakened),
  `catalog_test.dart` (`examples.single` → `examples.first`), `slot-known` → `slot-target`
  in four files (expected from the collapse).

### Verified fine

- Quick settings: pauses auto-check through `setCardShown`, keeps ink, honours reduced motion,
  no repeating controller or `Timer.periodic` anywhere in `lib/`.
- Brushes wired (`practice_page.dart:1010-1021,1047-1057`); demo and hint em-box alignment;
  Hangul double-shrink fix (`reference_mask.dart:55-70`); yōon ref lookup
  (`handwriting_grader.dart:181`); `refs_assets_test.dart` checks every kana glyph against its file.
- Recall "?" and "don't know" paths, practice bookmarks, placement and the never-empty queue:
  unchanged logic; their tests pass (see check results).
- Devanagari and Han reordering as described; `hans.json` and `hant.json` differ legitimately.
- Storage v1 → v2 is additive (`lib/storage/idb_repository.dart:54`), though its test uses a
  hand-made record, not a real v1 fixture.

## Size and performance

| | `feb09a0` | `de0c6b1` |
|---|---|---|
| `assets/` files | 337 | 529 |
| `assets/` bytes | 3.81 MiB | 4.51 MiB |

- Largest asset: `KleeOne-Regular.ttf`, 494 KB. Models total 66 KB. Far below Cloudflare's
  25 MiB per file and 20,000 files.
- Release build: 560 files, 44.7 MiB in total. Most of that is six CanvasKit/Skwasm variants
  of which a browser downloads one (largest file `canvaskit/canvaskit.wasm`, 6.9 MiB).
  `main.dart.js` is 2.4 MiB (0.73 MiB gzip). Both Cloudflare limits hold with a wide margin.
- First load: one renderer `.wasm` (3.4–6.9 MiB before compression), `main.dart.js`, the font
  and asset manifests, then fonts and content packs as they are used. Nothing is precached
  (S1-6), so the 4.5 MiB of assets are not downloaded up front.
- Models are loaded lazily per script on first use (`neural_recognizer.dart`, `_loadModel`);
  voices are never loaded. Phone memory is not at risk from this change as shipped. It would
  be if real Piper voices (60 MB class, held as `ArrayBuffer` plus an ORT session) were wired
  as written: `tts_worker.js` keeps every session in `loadedSessions` with no eviction.
- Idle frames: `test/perf/idle_frames_test.dart` passes (12 tests) and was not weakened; the
  quick-settings animation settles and no repeating ticker or periodic timer was added.
- Main-thread cost: the matcher runs in Dart on the UI thread (S1-3). It is a 64 × N
  multiply (N ≤ 262), so it is negligible; the cost that remains is the worker round trip
  that always fails first.

## What to add next (prioritised)

1. **Make grading honest again (about a day).** Delete the four random models, stop using
   spans for word highlights where there are no real refs, remove the two overrides, correct
   `assets/models/LICENSE.txt` and the manifest, and add wrong-word, wrong-glyph and scribble
   cases through `LocalNeuralRecognizer` to `test/grading/variant_harness.dart` with a
   false-accept ceiling. Add Hangul and word rows to the harness while there.
2. **Real offline support:** a hand-written service worker (S1-6). Without it the install
   button and every "offline" claim are untrue.
3. **Reconcile `tasks.md` with reality** and open a follow-up change for the real work:
   untick 4.2, 5.4, 6.1–6.4, 7.1, 7.3, 9.2, 9.3; fix README/proposal wording ("browser
   voices", "prototype matcher").
4. **Fix the planner ordering** (S2-2) and migrate the v1 preference model (S2-5). Both are
   small and affect every returning learner.
5. **iPhone pass on real hardware:** the tap offset (S2-1), the translucent backdrop, speech
   unlock inside the first gesture, and prefer `localService` voices. Add the device to
   `docs/devices.md` with what was checked.
6. **Wire one of the unreachable features end to end, properly:** cloze scenes are the
   cheapest (data and controller exist; needs planner emission, `_clearCard` cleanup and a
   widget test). Fluency strips need the continuous line and the spatial commit and are a
   larger piece.
7. Add a CSP to `web/_headers` and a top-level `NOTICE` listing KanjiVG, Make Me a Hanzi,
   fonts and any model derived from them.
8. Fill schema v2 where it matters for speech: Russian stress, Hebrew pointing, IPA for
   kana and Hangul; make `group3_schema_v2_test.dart` assert coverage per pack.
9. Retune word auto-check with an "checked too early" harness metric (S2-3), and re-arm
   auto-advance after hover ends (S2-4).
10. If real on-device recognition is still wanted: start with Hangul and kana only, a real
   small model trained from the bundled medians with stroke-level augmentation, vendored
   ORT WASM, a version-keyed cache, and an acceptance bar stated up front (false accept and
   false reject on the variant harness plus recorded ink).

## Method

- Read `README.md`, both OpenSpec changes, `git log feb09a0..de0c6b1`, and the diff of
  `lib/`, `web/`, `tool/`, `test/` and asset manifests. Content packs were counted with Lua.
- Ran `flutter analyze`, `flutter test --concurrency=2`, `flutter build web --release` and
  `openspec validate --all --strict` in a worktree at `de0c6b1`.
- Measured the recogniser with a temporary test (not committed) that drives
  `LocalNeuralRecognizer` with the bundled models and KanjiVG kana medians as ink.
- The host job queue held both submissions on memory for about 15 minutes, so the Flutter
  commands were run directly in the worktree, one at a time.
- Not done: no run on a real iPhone, no real stylus, no browser run of the release build, no
  network capture, no check of Piper model cards against upstream, no build of `feb09a0`
  for a size comparison of the compiled output.
