# Design: Latin letters judged against real hands

L = `docs/research/latin-recognition/README.md`. Its numbers were measured on a desktop, on 60 Spanish adults who saw no model; the limits were set again on the 40 template writers, each judged without their own letters (`tool/uji/limits.dart`), and the 20 held-out writers used only to test.

## D1. Layout

Nothing new is drawn. The verdict, the notes and the correction use the rows of `nf-practice-page` on every screen. One difference is visible: on a right letter that looks unlike the model, no error marks and no model are laid over the ink (D5).

## D2. Real ink in the harness, first

- Data: UJI Pen Characters v2 (UCI dataset 177, CC BY 4.0), 60 writers, a to z twice each, plus its capitals, digits, ñ, ü and acute vowels. `tool/uji/import.dart` reads the donors' file (Dart, so that the templates are prepared by the very code that judges) and writes (a) `test/grading/data/uji/held_out.json`: the 20 held-out writers of L, never shipped; (b) `assets/grading/latn-uji.bin`: the other 40 writers' letters as templates.
- `test/grading/real_ink_test.dart` runs every Latin judge over the held-out letters and prints "right rejected" and "wrong accepted" in the format of `measurements.txt`. It is the only place a change to Latin grading may be judged.
- `looksLikeTofu` in the variant harness takes Noto's straight i and l for missing glyphs: it compares with the font's `.notdef` outline instead of guessing from shape, and the harness test asserts all 26 letters are tested.
- The existing harnesses stay; their Latin numbers are relabelled "traced from the model font" in their output.

## D3. The elastic judge

`lib/grading/elastic.dart`, pure Dart, no model, no runtime:

1. **Prepare** the ink: strokes joined in writing order, moved to its centre, fitted into a box of side 1 with half of its proportions taken away (each side over 15% of the larger is scaled by 1/√(side × larger)), resampled to 40 points by arc length.
2. **Distance** to a template: dynamic time warping over the 40 points with a band of 8, cost = Euclidean distance + 0.25 × (1 − cosine between the directions of movement), divided by 40. A pen-lift between strokes costs nothing extra. This is what L measured; its text left the direction and the proportions out.
3. **Nearest per letter:** `d(L)` = the smallest distance to any template of letter `L`.
4. **Right** when `d(asked) ≤ 1.2 × min over all letters of d` **and** `d(asked) ≤ A`.
5. **Any order.** Otherwise an ink of up to three strokes is tried in every order and direction, and is right when the asked letter is then the nearest of all and within `A`. Learners whose first script is not Latin order and turn strokes their own way: with shuffled strokes the rule of 4 alone rejects 56% of the template writers' letters, with this step 6%.
6. **A careful copy.** Right too when stage 0 finds it legible against the model shown with a match of 0.85 or more, in whatever strokes (on the template writers at most 0.07% more wrong letters).

`A` = 0.2. On the template writers 98% of right letters lie under 0.226 as written and under 0.182 in their best order; 0.2 keeps the wrong ones low and lets no scribble pass (0 of 7,800).

**Templates.** One file, `assets/grading/latn-uji.bin`, 174,673 bytes: a magic number and the number of letters, then per letter its code unit, the count, and 40 points per ink as signed bytes. a to z by 40 writers (80 each), the app's own stroke demo of each letter (so that whoever follows it is right: nobody in the data writes the model's two-storey a), and 76 dotless i. Capitals and digits are not in it: no card asks for one alone. `NOTICE.txt` beside it credits the data set and CC BY 4.0, and the attributions page lists it.

**Letters with a mark** (é, ñ, ç and so on, `lib/grading/latin_marks.dart`): the strokes lying apart over the letter (under it for ç, ș, ț) are its mark. The rest is judged as the base letter, and the mark by its slope, its bend and its length, with limits read off the template writers' own accents. Nothing apart over the letter: the mark is missing. Nothing apart under it (a ç in one stroke): today's rule. Where a track has é, an ink that reads as e with an acute is no e, and no i. Letters with no base in the templates (ß, æ, œ, ø, đ) and digraphs keep today's rule.

**Bars to ship** (held-out writers, `real_ink_test.dart`):

| | Before | Must hold | Measured |
|---|---|---|---|
| right letters rejected (n = 1,040) | 67.1% | at most 6.0% | 4.9% |
| wrong letters accepted (n = 26,000) | 1.00% | at most 1.0% | 0.91% |
| no letter rejected more than | a 98% | 20% | k 18% |
| median time per letter in `flutter test` on the forge | | at most 20 ms | 1.4 ms (compiled to JavaScript: 1 ms, 99% under 3 ms, longest 25 ms) |

Also measured there: strokes shuffled and turned round, 7.1% rejected, 1.22% wrong accepted; á é í ó ú ü ñ as written, 5.7% (n = 280) and 0.68%; à è â ê ç and others put together from the same writers' ink, 4.7% (n = 359) and 1.22%. Not measured on an iPad.

If a bar fails the judge is not switched on (`LatinJudgeConfig.enabled = false`) and Latin letters keep today's rule; the harness and its numbers still merge.

## D4. Routing

`lib/grading/latin_judge.dart`: `LatinJudge.judge(strokes, asked, {competitors})` gives a `LetterVerdict`, or null for a letter that is not for it. One call in `pipeline.dart`, for a single letter of a Latin track: its result replaces the legibility verdict of stage 0. Everything else of the pipeline runs as today and still fills `scores`, `feedbackKeys`, `confusedWith` and the error regions.

- `confusedWith` is the nearest other letter when the asked one is rejected. On a right letter it is set when another letter is nearer still, so "the asked letter is the nearest of all" (D6) reads `confusedWith == null`.
- The automatic check asks the judge too: a letter it finds right and nearest is finished, though the model finds parts missing. Held-out letters seen as finished: 34% before, 92% now (n = 520). A missing dot still means unfinished.
- `HandwritingGrader(judgesLatin: false)` gives today's rule; so does a file that cannot be read, until it can.
- Cyrillic and Hebrew are not routed here. For them either hand is accepted through the forms of both hands in the existing grader (`OtherHand` counts as right, `nf-pace-and-hands` D7).
- Which hand a Latin letter was written in (for the record and the model shown) is the hand whose model font fits the ink better by stage 0; if neither fits (D5), the hand of the model shown.

## D5. Correction marks

Stage 0's comparison stays for marks and quality. Let `form` be the model shown when the ink fits it, else the best fitting other form: the print model, the school hand (Kalam), or the hands the caller names in `otherHands` (the cursive model, once `nf-pace-and-hands` names it for Latin).

| Elastic | Stage 0 against `form` | Shown |
|---|---|---|
| right | legible (match ≥ 0.70) | as today: quality notes and marks against `form` |
| right | not legible | "right, own shape": the ✓, no error marks, no model laid over, quality as in D6. The eye still shows the model on request |
| not right | any | not legible, with the correction against the model shown, as today |

## D6. What "beautiful" means for a letter of one's own shape

Quality has features that need a model (how well the shape matches, its proportions against the model's) and features that do not (how it sits on the line, its size against the guidelines, smoothness, fluency, stroke width). Evenness of slant cannot be told from one letter, so slant too is left out for an own shape.

- **Legible against `form`:** all features are scored against `form`, as today. A cursive letter is thus compared with the cursive model, never with the print one.
- **Right, own shape:** only the model-free features are scored; `match`, `aspect` and `slant` are marked "not measured" (null in `scores`), and `quality.beauty` is the weighted mean of the measured features with today's weights renormalised.
- A feature that was not measured is never praised, never corrected and never enters the thermometer.
- **For the rewards** (`nf-ink-and-bling`): a letter of one's own shape can be "good" (beauty ≥ 0.75, weakest measured feature ≥ 0.50, at least 4 features measured, and the asked letter is the nearest letter of all: `d(asked) = min d`). It cannot be "woah!": that level needs match ≥ 0.85 against a model form, which is what a teacher of the script would hold it to. This is a known limit, stated in Settings under "What is beta".

## D7. States and transitions

None of its own.

## D8. Data

| What | Where |
|---|---|
| templates | `assets/grading/latn-uji.bin`, `NOTICE.txt` |
| held-out test ink | `test/grading/data/uji/held_out.json` (not shipped) |
| limits | `ElasticConfig` (`ratio = 1.2`, `absolute = 0.2`, `points = 40`, `band = 8`, `direction = 0.25`), `LatinJudgeConfig.copied = 0.85` |
| per attempt | `meta.assessment.judge = "elastic"`, `meta.assessment.ownShape = true` when D5's second row applied |

No handwriting leaves the device; the templates are other people's published letters.

## D9. Files

**Owned:** `lib/grading/elastic.dart`, `lib/grading/latin_judge.dart`, `lib/grading/latin_marks.dart`, `assets/grading/`, `tool/uji/`, `test/grading/real_ink_test.dart`, `test/grading/elastic_test.dart`, `test/grading/data/uji/`.

**Touched at a seam:** `lib/grading/pipeline.dart` (the one call and the null features); `lib/grading/quality.dart` (renormalised mean when a feature is null); the variant harness (`looksLikeTofu`); `lib/grading/handwriting_grader.dart` (loading, the forms, the estimate); `lib/grading/assessment.dart`; `InkHighlightView.ownShape` in `lib/app/view_models.dart`, set in `practice_controller.dart` and read by one condition in `practice_page.dart` (the model is not laid over an own shape unasked); `pubspec.yaml` under its comment line; the attributions list.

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
