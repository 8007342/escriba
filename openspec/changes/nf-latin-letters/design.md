# Design: Latin letters judged against real hands

L = `docs/research/latin-recognition/README.md`. Its numbers were measured on a desktop, on 60 Spanish adults who saw no model; the limits below are set again by the builder on the data named, and recorded here.

## D1. Layout

Nothing new is drawn. The verdict, the notes and the correction use the rows of `nf-practice-page` on every screen. One difference is visible: on a right letter that looks unlike the model, no error marks and no model are laid over the ink (D5).

## D2. Real ink in the harness, first

- Data: UJI Pen Characters v2 (UCI dataset 177, CC BY 4.0), 60 writers, a to z twice each, plus its capitals, digits, ñ, ü and acute vowels. `tool/uji/import.lua` reads the donors' file and writes (a) `test/grading/data/uji/held_out.json`: the 20 held-out writers of L, never shipped; (b) `assets/grading/latn-uji.bin`: the other 40 writers' letters as templates.
- `test/grading/real_ink_test.dart` runs every Latin judge over the held-out letters and prints "right rejected" and "wrong accepted" in the format of `measurements.txt`. It is the only place a change to Latin grading may be judged.
- `looksLikeTofu` in the variant harness takes Noto's straight i and l for missing glyphs: it compares with the font's `.notdef` outline instead of guessing from shape, and the harness test asserts all 26 letters are tested.
- The existing harnesses stay; their Latin numbers are relabelled "traced from the model font" in their output.

## D3. The elastic judge

`lib/grading/elastic.dart`, pure Dart, no model, no runtime:

1. **Prepare** the ink: strokes joined in writing order, resampled to 40 points by arc length, moved to its centre, scaled so the larger side of its bounding box is 1 (aspect kept).
2. **Distance** to a template: dynamic time warping over the 40 points with a band of 8, cost = Euclidean distance, divided by the path length. A pen-lift between strokes costs nothing extra.
3. **Nearest per letter:** `d(L)` = the smallest distance to any template of letter `L`.
4. **Right** when `d(asked) ≤ 1.2 × min over all letters of d` **and** `d(asked) ≤ A`.

`A` is the absolute limit that L says is missing: the distance under which 98% of the held-out writers' right letters lie. The builder computes it in `tool/uji/limits.lua`, writes it to `ElasticConfig.absolute` and into this file. It keeps scribbles and half-written letters from passing on the ratio alone; "too little ink" is still caught before, by the completion rule.

**Templates.** One file, `assets/grading/latn-uji.bin`: a header (version, count), then per template the code point (u32) and 40 points as signed bytes (x, y in 1/127 of the unit box): 84 bytes each, about 2,080 templates for a to z and as many again for capitals and digits. Loaded once, when a Latin track is first practised; kept offline with the other assets. `NOTICE.txt` beside it credits the data set and CC BY 4.0, and the attributions page lists it.

**Letters without templates** (ç, à, è, ß, å, ø and so on): the base letter is judged by the elastic judge when the ink without its smallest detached stroke matches the base, and the accent's presence and place by today's comparison. A letter with no base in the templates keeps today's rule, with the forms of both hands' model fonts as accepted forms (L option A).

**Bars to ship** (held-out writers, `real_ink_test.dart`):

| | Measured in L | Must hold |
|---|---|---|
| right letters rejected | 5.2% | at most 6.0% |
| wrong letters accepted | 0.95% | at most 1.0% |
| no letter rejected more than | k 17.5% | 20% |
| median time per letter in `flutter test` on the forge | not measured | at most 20 ms |

If a bar fails the judge is not switched on (`LatinJudgeConfig.enabled = false`) and Latin letters keep today's rule; the harness and its numbers still merge.

## D4. Routing

`lib/grading/latin_judge.dart`: `LetterVerdict judgeLatinLetter(strokes, asked, {competitors})`. One call in `pipeline.dart`, for a single letter of a Latin track: its result replaces the legibility verdict of stage 0. Everything else of the pipeline runs as today and still fills `scores`, `feedbackKeys`, `confusedWith` and the error regions.

- `confusedWith` is the nearest other letter when the asked one is rejected.
- Cyrillic and Hebrew are not routed here. For them either hand is accepted through the forms of both hands in the existing grader (`OtherHand` counts as right, `nf-pace-and-hands` D7).
- Which hand a Latin letter was written in (for the record and the model shown) is the hand whose model font fits the ink better by stage 0; if neither fits (D5), the hand of the model shown.

## D5. Correction marks

Stage 0's comparison stays for marks and quality. Let `form` be the accepted model form that fits the ink best by stage 0: the print model, the cursive model, or the school hand (Kalam).

| Elastic | Stage 0 against `form` | Shown |
|---|---|---|
| right | legible (match ≥ 0.70) | as today: quality notes and marks against `form` |
| right | not legible | "right, own shape": the ✓, no error marks, no model laid over, quality as in D6. The eye still shows the model on request |
| not right | any | not legible, with the correction against the model shown, as today |

## D6. What "beautiful" means for a letter of one's own shape

Quality has features that need a model (how well the shape matches, its proportions against the model's) and features that do not (how it sits on the line, its size against the guidelines, evenness of slant, smoothness, fluency, stroke width).

- **Legible against `form`:** all features are scored against `form`, as today. A cursive letter is thus compared with the cursive model, never with the print one.
- **Right, own shape:** only the model-free features are scored; `match` and `aspect` are marked "not measured" (null in `scores`), and `quality.beauty` is the weighted mean of the measured features with today's weights renormalised.
- A feature that was not measured is never praised, never corrected and never enters the thermometer.
- **For the rewards** (`nf-ink-and-bling`): a letter of one's own shape can be "good" (beauty ≥ 0.75, weakest measured feature ≥ 0.50, at least 4 features measured, and the asked letter is the nearest letter of all: `d(asked) = min d`). It cannot be "woah!": that level needs match ≥ 0.85 against a model form, which is what a teacher of the script would hold it to. This is a known limit, stated in Settings under "What is beta".

## D7. States and transitions

None of its own.

## D8. Data

| What | Where |
|---|---|
| templates | `assets/grading/latn-uji.bin`, `NOTICE.txt` |
| held-out test ink | `test/grading/data/uji/held_out.json` (not shipped) |
| limits | `ElasticConfig` (`ratio = 1.2`, `absolute = A`, `points = 40`, `band = 8`) |
| per attempt | `meta.assessment.judge = "elastic"`, `meta.assessment.ownShape = true` when D5's second row applied |

No handwriting leaves the device; the templates are other people's published letters.

## D9. Files

**Owned:** `lib/grading/elastic.dart`, `lib/grading/latin_judge.dart`, `assets/grading/`, `tool/uji/`, `test/grading/real_ink_test.dart`, `test/grading/elastic_test.dart`, `test/grading/data/uji/`.

**Touched at a seam:** `lib/grading/pipeline.dart` (the one call and the null features); `lib/grading/quality.dart` (renormalised mean when a feature is null); the variant harness (`looksLikeTofu`); `pubspec.yaml` under its comment line; the attributions list.

`nf-latin-words` builds on `real_ink_test.dart` and on `LetterVerdict`.

## D10. Replaces

| Change, capability | Requirement | What happens |
|---|---|---|
| `design-learning-runtime`, handwriting-assessment | "Legibility gate" | For a single letter of a Latin track the gate is "Latin letters are judged against real hands". Its meaning (legible or not, nothing weaker) stands |
| same | "Listed confusables by the better fit", "The script's other letters as competitors" | For Latin letters the competitors are all letters in the templates |
| same | "Calligraphy quality score" | "against the active calligraphy style" becomes: against the accepted form that fits best, and model-free features only when none fits |
| same | "Error regions", "Model placement on the ink" | Not shown when stage 0 disagrees with a pass |
| `writing-hands`, hand-grading | "Right, other hand or not legible", "The reference follows the hand asked" | For Latin replaced by D4 and D5 |
| `personal-hand`, handwriting-assessment | "Several accepted forms per letter", "Legibility ignores the personal profile" | Met: real people's letters are the accepted forms; nothing about this learner changes a verdict |
| `fluid-learning-tts-and-ml`, neural-handwriting-engine | "Dual-evaluator routing and legibility decoupling" | Stands; this is its Latin letter route, without a neural model |

## D11. Reduced motion

Nothing moves.

## D12. Tests

1. `elastic_test.dart`: the same letter twice at different sizes and places has distance near 0; a mirrored letter does not pass; one stroke of scribble passes for no letter (the absolute limit).
2. `real_ink_test.dart`: the four bars of D3, printed and asserted.
3. Harness: all 26 letters are tested; i and l are not skipped.
4. A held-out single-storey "a": right; stage 0 against Noto says not legible; no `error-highlight` is built; `scores` has no `match`; beauty is the mean of the measured features.
5. A letter traced from the cursive model is scored against the cursive model.
6. "o" written for "a": not legible, `confusedWith` is "o".
7. With `enabled = false` every Latin letter verdict equals today's.
8. The templates load only when a Latin track is practised, and from the offline cache.
