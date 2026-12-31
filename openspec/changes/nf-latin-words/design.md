# Design: Latin words read by a small line model

L = `docs/research/latin-recognition/README.md`. Depends on `nf-latin-letters` (the real-ink harness, `LetterVerdict`, the elastic judge used by the fallback).

## D1. Layout

One thing is new on the page, in the notes strip of `nf-practice-page`, on every screen: the neutral verdict of D5, a pencil tilde in place of the ✓ (same size and corner) and one pencil line. Settings gets one pencil line (D4). No progress bar, no dialog, no waiting screen.

## D2. The check

The model is never asked what the ink says. It scores the asked word against every word one letter away.

1. Render the ink of the reading area as the model expects: black on white, 48 px high, width by aspect, strokes at 2.5 px, slant untouched.
2. Run the recogniser once: per time step, log-probabilities over the Latin characters.
3. With the CTC forward algorithm (`ctc_score.dart`, pure Dart) score the asked word and each neighbour: every substitution, deletion and insertion of one letter of the track's alphabet.
4. **Right** when the asked word's score is within 3 nats of the best of them.

The model: PP-OCRv6 tiny recognition, ONNX, Apache-2.0, output layer cut to Latin (2.3 MB) by `tool/linemodel/cut.py` (Python, because the ONNX tooling has no Lua, Rust or Go equivalent in this forge). Runtime: ONNX Runtime Web (WASM, single thread unless cross-origin isolation is on), in the existing recogniser worker.

A word that passes is right in whatever hand it was written; which hand it was (for the record and the model shown) is decided as for letters, by which model font stage 0 fits better.

Stage 0 and `WordGrader` still run for the correction marks and quality. When they disagree with a pass, no error marks are shown (as `nf-latin-letters` D5). When the word is not right, the letters that differ in the best neighbour are the ones marked.

## D3. Bars to ship

Measured by `test/grading/real_ink_words_test.dart` (the UJI words in a line and the simulated joined words of L's `experiment.patch`) and by one timed run in the host browser:

| | Measured in L | Must hold |
|---|---|---|
| real letters set in a line, right word accepted | 91% | at least 90% |
| simulated joined words, right word accepted | 96% | at least 94% |
| one look-alike letter wrong, accepted | 4% / 4% | at most 5% |
| one random letter wrong, accepted | 0% / 0% | at most 1% |
| the owner's own joined words, if the owner supplies about 50 (L question 2) | – | reported, not a gate |
| time per word on the forge's host browser, WASM | not measured | median at most 40 ms, slowest at most 150 ms |
| time per word on the iPad A16 (owner's device, read from Settings' pencil line) | not measured | at most 120 ms |
| time from "needed" to "ready" with the files already kept | not measured | at most 1.5 s |
| memory held while Latin is not practised | – | none: the session is released when the last Latin track leaves the round |

If a bar fails, or the change is dropped: `LineModelConfig.enabled = false`, nothing is fetched, and D5's fallback is the rule for everyone.

## D4. Fetched once, by those who need it

- **Who:** a learner with a Latin track in which words are open (three letters acquired). Nobody else ever requests the files.
- **When:** in the background, when the first Latin word becomes eligible, not when it is shown. Never while the pen is down.
- **From:** this site only: `models/latn-words/model.onnx`, `ort-wasm.wasm`, `ort.min.js`. They are files of `web/`, not Flutter assets, and are left out of `precache.json` (`tool/pwa/precache.sh` skips `models/`), so the "fetch the rest" pass does not download them for everybody.
- **Kept:** `web/sw.js` answers `models/` from the cache first and keeps what it fetched; the page already asks for persistent storage when installed. A new release with another model has another file name.
- **Failure:** three tries, 5 s, 30 s and 5 min apart; then again at the next start. A partial file is never used (the length is checked against `models/latn-words/manifest.json`).
- **Settings**, under "What is beta", one pencil line through the settings-rows seam (`lib/notebook/pages/settings/latin_words.dart`): "joined Latin words: checked on this device" / "… : fetching the reader (6 MB, once)" / "… : not on this device yet, compared by eye". On the owner's device the first form ends with the last word's time in ms.
- No handwriting is sent anywhere. The request carries no ink and no word.

## D5. Before it arrives, and if it never does

| The word was written | Check | Verdict |
|---|---|---|
| in separate letters (`word_letters.dart` shares the strokes out, at least one stroke per letter, and every letter gets ink) | each letter by the elastic judge of `nf-latin-letters` | right when every letter is right; else not legible with the failing letters marked |
| joined, or it cannot be shared out | none | **neutral**: a pencil tilde and "joined writing: compare it with the model", the model laid over the ink in green. No pass, no failure, no gate, no schedule change. The word is not asked again in this round |

The neutral verdict never appears once the model is ready. A learner who writes joined words before the model has arrived loses no progress and gains none on those words; letters go on counting.

## D6. States and transitions

| State of the reader | Entered | Leaves |
|---|---|---|
| `off` | disabled, or no Latin words open | words open → `fetching` |
| `fetching` | first Latin word eligible | files kept → `loading`; failure → `waiting` |
| `waiting` | a fetch failed | next try by the schedule of D4 |
| `loading` | files kept | session made → `ready` (at most 1.5 s) |
| `ready` | | last Latin track leaves the round → session released, back to `loading` when needed |

No state is animated. With reduced motion nothing differs.

## D7. Data

| What | Where |
|---|---|
| model, runtime, manifest | `web/models/latn-words/`, kept in the service worker's cache |
| state | memory; derived at start from what the cache holds |
| limits | `LineModelConfig` (`enabled`, `nats = 3.0`, `height = 48`) |
| per attempt | `meta.assessment.judge = "line"`, the margin in nats |

## D8. Files

**Owned:** `lib/grading/line_model.dart` (with `_web` and `_stub`), `lib/grading/ctc_score.dart`, `lib/grading/latin_word_judge.dart`, `web/models/latn-words/`, `tool/linemodel/`, `lib/notebook/pages/settings/latin_words.dart`, `test/grading/real_ink_words_test.dart`, `test/grading/ctc_score_test.dart`, `test/app/latin_words_fallback_test.dart`.

**Touched at a seam:** `lib/grading/word_grader.dart` (one call for Latin tracks, as `nf-latin-letters` did in `pipeline.dart`); `web/sw.js` (one rule for `models/`, beside the cover rule of `nf-opening`); `tool/pwa/precache.sh` (skip `models/`); the recogniser worker (one message type); `lib/app/adapters.dart` (`toneFeedback`: the neutral case, one branch); the attributions list (PP-OCRv6, ONNX Runtime).

## D9. Replaces

| Change, capability | Requirement | What happens |
|---|---|---|
| `design-learning-runtime`, practice-session | "Word grading", "Words of separate letters are judged letter by letter" | For Latin tracks: the line check when ready; letter by letter with the elastic judge before |
| `design-learning-runtime`, handwriting-assessment | "Words graded letter by letter", "Completion of words" | Stand for marks and completion; the verdict comes from D2 |
| `writing-hands`, hand-grading | "Words follow the hand", "Words in a joined hand", "Joined words ship only when measured" | For Latin: either hand is right; "only when measured" is D3 |
| `language-pairs-and-latin`, latin-writing | "Joined writing" | Graded for legibility by D2; before the reader arrives it is compared by eye |
| `fluid-learning-tts-and-ml`, neural-handwriting-engine | "CTC word and sentence grading with character highlights" | This is its first shipped form, for Latin words; the letters that differ in the best neighbour are the highlights |
| `design-learning-runtime`, learner-profile | "No data leaves the device by default" | Stands: the fetch is of the model, from this site |

## D10. Reduced motion

Nothing moves.

## D11. Tests

1. `ctc_score_test.dart`: on hand-made logits the forward score equals a brute-force sum over alignments; the neighbour set of "cat" over a–z has 25·3 + 3 + 26·4 members.
2. `real_ink_words_test.dart`: the first four bars of D3 (runs the ONNX model with the test runtime).
3. Host browser: the time bars; the files are requested only after a Latin word is eligible; a second start offline reaches `ready`.
4. `latin_words_fallback_test.dart`: reader `off`: a word in separate right letters is right; with one wrong letter not legible; a joined word is neutral, records nothing and moves no schedule; with the reader `ready` no neutral verdict can occur.
5. A learner of Arabic only never requests `models/`.
6. A truncated model file is not used and is fetched again.
7. With `enabled = false` nothing is fetched and every verdict equals the fallback's.
