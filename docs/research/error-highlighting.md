# escriba: fair grading and showing what went wrong

Research and diagnosis report, 2026-11-30. It answers user feedback from a real stylus device:

> "When a letter is detected correctly the autocheck kicks in right away, but every now and then when I've written
> the letter and to me it looks identical to the reference, the autocheck will wait longer; as a user it makes me feel
> it's waiting for more strokes, and every time the autocheck doesn't mark it as correct right away it then marks it as
> wrong, sometimes with legit feedback but a few times what looks correct is marked as wrong. Is there a way for us to
> highlight what's wrong, and what chars should look like, after a check? Can we highlight with a marker/neon sharpie
> the errors detected on the handwriting?"

Scope:
1. How tutors and studies show errors after a check (§1).
2. Matching that tolerates natural handwriting variation (§2).
3. Why escriba rejected correct letters, measured on a variant harness, and what changed (§3).
4. The error highlight (§4).

Markers, as in [stylus-and-grading.md](stylus-and-grading.md): **[verified]** primary source or code read;
**[reported]** abstract, snippet, forum or secondary summary. From this forge only github.com answered direct fetches,
so most non-GitHub sources below were read as search results and abstracts.

---

## 1. How tutors show errors after a check

- **hanzi-writer quiz mode** [verified]. Defaults: `showHintAfterMisses: 3`, `highlightOnComplete: true`,
  `highlightColor: '#AAF'`, `drawingFadeDuration: 300`, `leniency: 1`. A wrong stroke is not painted red: the
  learner's ink fades out, and after N misses the expected stroke is animated in the highlight colour. On success the
  strokes are replaced by the clean font strokes and the character flashes once. A per-stroke `onMistake` callback
  reports `drawnPath` and `isBackwards`. ([Quiz.ts](https://github.com/chanind/hanzi-writer/blob/master/src/Quiz.ts),
  [defaultOptions.ts](https://github.com/chanind/hanzi-writer/blob/master/src/defaultOptions.ts))
- **hanzi-writer's matcher is relative** [verified]: start/end distance, direction cosine, length ratio and a Fréchet
  distance tried at small rotations; if a later, not-yet-drawn stroke fits the ink better, leniency is reduced and the
  test re-run. A stroke is rejected for a competitor only when the competitor fits better.
  ([strokeMatches.ts](https://github.com/chanind/hanzi-writer/blob/master/src/strokeMatches.ts))
- **Skritter** [reported]: strokes snap to the font shape by default; "raw squigs" keeps the learner's own ink while
  grading still runs, recommended past the beginner stage; "grading colors" tints the finished character by its grade.
  ([mobile settings](https://docs.skritter.com/article/266-mobile-settings),
  [raw squigs](https://blog.skritter.com/2014/07/improve-your-character-writing-by-enabling-raw-squigs/))
- **Ringotan** [reported]: "snap strokes" can be turned off to show raw ink; a missed stroke shows its start and end.
  Users complain about a strict checker when they cannot see their own strokes, and about a reveal that comes too early.
  ([forum](https://ringotan.helprace.com/i375-option-to-reveal-answer-after-drawing))
- **Terminal vs concurrent feedback** [reported]: the guidance hypothesis (Sigrist et al. 2013 review) — feedback given
  all the time during practice makes learners depend on it; terminal visual feedback (after the attempt) beat concurrent
  feedback in their rowing study. ([review](https://link.springer.com/article/10.3758/s13423-012-0333-8))
- **Handwriting** [reported]: Danna & Velay (2015) review the visual and proprioceptive control of handwriting and
  computer-added feedback ([HAL](https://amu.hal.science/hal-01219688)); the Kaligo classroom study flags poorly traced
  letters and wrong direction after each exercise ([HAL](https://hal.science/hal-02480182v1/document)); hiding the trace
  while children write improved fluency ([Learning and Instruction 2020](https://www.sciencedirect.com/science/article/abs/pii/S0959475220307349)).

Takeaways for escriba:
- Show feedback after the check, not while writing (escriba already does: the auto-check is silent while writing).
- Keep the learner's own ink visible: they must see what was judged (Ringotan's complaint).
- Mark only the part that is wrong, and show the correct missing part rather than painting the whole attempt red.
- One accent per kind of mark; the verdict colour stays for the overall result.
- No controlled study was found on overlaying the model aligned to the learner's ink; it is common app practice
  (Skritter's snapping is its strong form), so escriba offers it as a toggle rather than forcing it.

## 2. Matching tolerant of natural variation

- **Aspect ratio.** Forcing characters into a square distorts narrow or wide ones; aspect-ratio-adaptive normalisation
  (ARAN, Liu et al.) maps the input aspect smoothly instead of keeping or discarding it, and moment-based normalisation
  beats bounding-box normalisation [reported]. ([ARAN](https://link.springer.com/content/pdf/10.1007/3-540-40063-X_55.pdf),
  [normalisation study](https://www.sciencedirect.com/science/article/abs/pii/S0031320303002243))
- **$P / $Q** [reported]: resample, scale uniformly, translate the centroid, match point clouds; order- and
  direction-invariant, so they suit shape-only grading. ([$P](https://faculty.washington.edu/wobbrock/pubs/icmi-12.pdf))
- **Slant.** Deslanting by shearing over a range of angles and keeping the best (Vinciarelli & Luettin 2001), or by the
  mean angle of near-vertical strokes [reported]. ([Idiap](https://publications.idiap.ch/publications/show/1273))
- **Stroke width.** Thinning both images (Zhang–Suen) removes pen width and font weight; at 64² skeletons have spurs,
  so compare against a tolerance band [reported]. ([CACM 1984](https://dl.acm.org/doi/abs/10.1145/357994.358023))
- **Robust distances.** Chamfer matching over distance transforms (Borgefors); partial Hausdorff takes a ranked
  distance instead of the maximum so a stray mark does not dominate [reported].
  ([Borgefors](https://www.sciencedirect.com/science/article/abs/pii/0734189X84900355))
- **Small deformations.** Elastic matching with bounded displacement (Uchida & Sakoe survey), or a few rotations as in
  hanzi-writer [reported]. ([survey](http://human.ait.kyushu-u.ac.jp/~uchida/Papers/e88-d_8_1781.pdf))
- **Handwritten forms that differ from fonts.** Russian cursive т looks like m, д like g, и like u
  ([Wikipedia](https://en.wikipedia.org/wiki/Russian_cursive)); Arabic writers often write two dots as one dash and three
  as a caret, and recognisers do badly on these dot groups [reported] ([arXiv](https://arxiv.org/pdf/1402.6650)).
- **Rejecting confusables.** Accept on an absolute threshold and reject only when a competitor fits clearly better
  (hanzi-writer's relative test above).

Implications: normalise to the letter, not the box; let the aspect move part way; try a few slants; compare skeletons
with a tolerance; accept several valid models of a letter (font, stroke data, other hands); reject for a confusable only
when it fits better.

## 3. Diagnosis: why correct letters were rejected

### 3.1 The variant harness

`test/grading/variant_harness.dart` (run by `variant_harness_test.dart`; every failure is listed in
`build/variant_harness.log`) grades, with the app's own fonts, lesson frames, confusables and grader:

- **Correct variants** of up to 16 letters per script (Latin, Cyrillic, Arabic, Hebrew, Devanagari, kana, Han), drawn
  from the model font's skeleton, or from the reference stroke medians where they exist (Han, first kana rows), under:
  smaller (0.8×) and larger (1.15×); narrow (0.82 width), wide (1.18) and short (0.85 height); slanted right (≈11°) and
  left (≈7°); rotated 6°; offset; a smooth wobble; different proportions (a taller upper half); dots moved, dots written
  as short dashes, a dot pair as one dash; and four random mixes of mild versions of these ("natural").
- **Other hands**: the same letter in another bundled font (Latin in Noto Sans and Caveat, Cyrillic in Caveat,
  Devanagari in Kalam, kana in LXGW WenKai, Han in Klee One), reported apart: some are true allographs (Caveat's
  cursive Cyrillic) that a print model should not be expected to accept.
- **Wrong attempts**: each listed confusable (two natural variants), three random other letters of the script, the
  letter without its dots and with an extra dot.

The completion estimate after the last stroke is recorded too: "delayed" is a correct variant whose estimate is not
*complete*, i.e. the automatic check waits the idle wait instead of the short one.

### 3.2 Before

Grader 1.0.0 (`origin/integration` at dda0ba9), same harness:

| script | correct | false reject | delayed (not complete) | other hands rejected | confusables accepted | look-alikes accepted | other letters accepted | missing dot accepted | extra dot accepted |
|---|---|---|---|---|---|---|---|---|---|
| latn | 262 | 0.0% | 26.0% | 22.6% | 0.0% | – | 25.0% | 0.0% | 0.0% |
| cyrl | 256 | 0.0% | 23.4% | 71.9% | 0.0% | 100.0% | 27.1% | – | – |
| arab | 286 | 2.1% | 57.0% | – | 0.0% | – | 6.3% | 0.0% | 70.0% |
| hebr | 256 | 18.0% | 26.2% | – | 2.3% | 62.5% | 16.7% | – | – |
| deva | 256 | 0.0% | 41.8% | 28.1% | 0.0% | 100.0% | 37.5% | – | – |
| jpan | 271 | 10.3% | 18.8% | 0.0% | 0.0% | – | 0.0% | 20.0% | 80.0% |
| hans | 256 | 31.3% | 0.0% | 0.0% | 0.0% | – | 0.0% | – | – |
| **all** | 1843 | **8.7%** | **28.0%** | 25.8% | 0.7% | 81.3% | **16.1%** | 5.9% | **64.7%** |

False rejects by variant group: size 5.8%, aspect 9.5%, slant/rotation 10.1%, offset 6.3%, wobble 8.0%,
proportions 8.0%, dots 21.6%, natural mixes 8.5%.

"Look-alikes" are listed confusables with the same shape as the target (Cyrillic а and Latin a, false friends):
no shape grader can tell them apart, and both versions skip them on purpose.

### 3.3 Causes found

1. **The estimate and the verdict share the shape match.** A correct-looking letter whose match fell between 0.6× and
   1× the threshold was estimated *plausible* (the idle wait, ≈ 2 s instead of ≈ 0.5 s), and then graded with the same
   match below the threshold: not legible. The user's "it waits, then marks it wrong" is exactly this band. Fixing the
   false rejects fixes the wait.
2. **The font is not the shape learners are taught.** Han and kana learners follow the stroke-order demo, drawn from
   the reference stroke medians (Make Me a Hanzi, KanjiVG); the kai brush font (LXGW WenKai, Klee One) draws 人's sweep
   and 口's corners differently. 31% of correct Han variants failed, *including the unmodified medians*.
3. **Near-identical confusables rejected correct letters.** The target had to beat every confusable by 0.03; Hebrew
   ר/ד/ך and ו/ז/ן are within a hand's natural variation of each other, so a correct ר often lost to ד or ך by a hair
   (Hebrew 18% false rejects). ו and ן (and ר and ך) share a shape and differ by where they sit, which the
   shape-only comparison ignored.
4. **Tolerances were a share of the box, not of the letter.** The 3-pixel tolerance on the 64² grid is 6% of a capital
   or a Han character but 11% of an x-height letter: big letters were judged strictly (slant, aspect), small ones so
   loosely that *other* letters passed — 16% of random other letters were accepted (с for о, з for э 0.95).
5. **Slant and aspect.** The attempt was scaled uniformly onto the reference; a narrower or slanted hand moved every
   edge out of tolerance (slant/rotation 10% false rejects).
6. **Dots counted only from the raster.** A dot written touching the body merges with it at 64², so the dot count
   dropped and the match was cut by 20%; a reference whose small parts count as dots (ぶ's side ticks plus dakuten) was
   especially fragile. Conversely an extra dot only cost 20% of the match, so 65% of letters with an extra dot passed.
7. **Short strokes counted as dots in the estimate.** Any stroke under 12% of the grid counted as a dot, so g's ear,
   a crossbar or a Devanagari tick made a finished letter look *overfull* (more dots than the reference) and wait.
   Latin, Cyrillic and Devanagari showed 23–42% delayed estimates on correct letters, most of them from this.
8. **Superset confusables keep the idle wait by design** (ب with ت ث ن ي around: the learner may add dots). This is
   the remaining source of "delayed" in Arabic; it never ends in a wrong verdict.

### 3.4 What changed (stage 0, `lib/grading/stage0.dart`, thresholds in `config.dart`)

- **Shape frame relative to the letter** (`shapeSize` 40): a reference whose skeleton is smaller than 40 grid pixels is
  compared enlarged to 40 (at most 2×), so tolerance and chamfer scale are a share of the letter.
- **Half-free aspect** (`aspectFreedom` 0.5): after the uniform fit, each side is stretched by half of its remaining
  ratio (clamped, and not along a line's thin side). Aspect is still scored as proportion feedback.
- **Slant search** (`slants` ±0.15, about ±8.5°): the attempt is also sheared, best fit kept, for target and
  confusables alike.
- **Reference strokes as a second model**: for glyphs with stroke data the medians are rendered as a reference
  (`ReferenceMask.fromStrokes`) and the attempt is graded against whichever model fits best.
- **Listed confusables by the better fit** (`confusableMargin` 0): a confusable rejects only when it fits at
  least as well as the target; the fit is weighed with where the ink sits in the box (`placementWeight` 0.15), which
  separates ו/ן and ר/ך.
- **The script's other letters as competitors** (`competitorLead` 0.05): up to 24 letters of the same kind nearest the
  target in teaching order; one rejects only when it fits clearly better, and is named in the feedback.
- **Dots** (`requireDots`, on for Arabic and kana): counted from the raster, from the learner's taps and short dashes
  (a dash 2–3 dots long is a pair or a triple, up to 1.3× the reference's largest mark), or one learner mark per
  reference mark (an accent or a dakuten tick is one mark however many dots the font's shape reads as); a reference
  with dots needs the same count ("check the dots"). Off where reference strokes exist (a Han dot is a stroke the
  stroke matcher checks) and for scripts whose small marks are accents.
- **Completion**: a short stroke counts as a dot only when the reference has dots, or when it is a tap (under 2.5 grid
  pixels).

### 3.5 After

Grader 1.1.0 (this change), same harness (`variant_harness_test.dart` asserts the targets):

| script | correct | false reject | delayed (not complete) | other hands rejected | confusables accepted | look-alikes accepted | other letters accepted | missing dot accepted | extra dot accepted |
|---|---|---|---|---|---|---|---|---|---|
| latn | 262 | 0.0% | 12.6% | 22.6% | 0.0% | – | 0.0% | 0.0% | 0.0% |
| cyrl | 256 | 0.0% | 0.0% | 78.1% | 0.0% | 100.0% | 2.1% | – | – |
| arab | 286 | 0.7% | 54.9% | – | 0.0% | – | 0.0% | 0.0% | 0.0% |
| hebr | 256 | 4.7% | 12.5% | – | 2.3% | 75.0% | 0.0% | – | – |
| deva | 256 | 0.0% | 12.5% | 31.3% | 0.0% | 100.0% | 0.0% | – | – |
| jpan | 271 | 0.7% | 1.8% | 6.3% | 0.0% | – | 0.0% | 0.0% | 0.0% |
| hans | 256 | 0.0% | 0.0% | 0.0% | 0.0% | – | 2.1% | – | – |
| **all** | 1843 | **0.9%** | **14.1%** | 28.7% | 0.7% | 87.5% | **0.6%** | 0.0% | **0.0%** |

False rejects by variant group: size 0.4%, aspect 0.6%, slant/rotation 0.3%, offset 2.7%, wobble 0.9%,
proportions 0.0%, dots 7.8%, natural mixes 0.9%.

Reading it:
- False rejects fell from 8.7% to 0.9% (Han 31% → 0, kana 10% → 0.7%, Hebrew 18% → 4.7%), while other letters
  accepted fell from 16% to 0.6% and wrong dots from 65% to 0 (Arabic, kana).
- Delayed estimates fell from 28% to 14%. What is left is mostly Arabic's superset rule (cause 8, by design: it ends
  legible), Devanagari ऐ's headline and Latin i, where the harness's traced strokes split a stroke a hand would write
  whole.
- Hebrew's remaining rejects are ר/ד against ך and ז against ו under offsets and narrowing: pairs that differ by a
  descender or a head a few pixels wide. They are within the 5% target; real attempts will tell whether the
  placement weight needs another notch.
- "Other hands" rejected rose a little (26% → 29%): with tolerances relative to the letter, small letters are judged as
  strictly as capitals, so a true allograph (Caveat's cursive Cyrillic т, Kalam's single-storey forms) fails as it
  should under a print model. Learners who write cursive pick the handwritten model hand (`cyrl-hand`, `deva-hand`).
- Tuning (16 letters per script, false reject / confusables accepted): margin −0.03 (target must lead) 3.9% / 0%,
  Hebrew 10.6%; margin 0 2.9% / 1.5%, Hebrew 3.8%; margin 0 without placement 3.6%, Hebrew 8.8%; placement 0.3 no
  better than 0.15. Before the Han fix (dots not required where reference strokes exist) these runs included 10% Han
  rejects.

## 4. The error highlight

After a check, the grader's own comparison is mapped back onto the slot (`lib/grading/highlight.dart`):

- **Stray ink**: runs of the learner's ink whose fitted position lies farther than the tolerance from the model's
  skeleton, drawn as a translucent **neon pink highlighter** swash (multiplied over the ink, which stays as written).
- **Missing parts**: runs of the model's centrelines (the traced, smoothed 256² skeleton, or the stroke medians) with no
  ink near them, mapped through the inverse fit onto the ink and drawn as **dashed red-pen ghost lines**.
- **Rejected strokes**: learner strokes the stroke matcher could not match or found reversed, under a **yellow
  highlighter** (also on legible attempts: an order or direction error is a red-pen problem).
- **The model on the ink**: the style font's glyph, laid out exactly as the grader rendered it, mapped by the fit (scale
  per axis, slant, shift) onto the learner's ink, in **faint green pen**: "this is how it looks, where you wrote it".
  It shows at once on a not-legible attempt; a legible one gets a "compare with model" tick; "hide model" hides it.

Pink and red only appear on not-legible attempts; legible ones keep their green/blue verdict clean. The layer is a
`CustomPainter` in a `RepaintBoundary` that repaints only when the feedback or the toggle changes, so an idle page with
the marks schedules no frames (`test/perf/idle_frames_test.dart`).

Not done yet: animating the missing stroke (hanzi-writer's hint after N misses) and fading the model as proficiency grows
(Skritter's raw squigs); both are natural next steps once device feedback comes in.

## Sources

- hanzi-writer: https://github.com/chanind/hanzi-writer (src/Quiz.ts, src/defaultOptions.ts, src/strokeMatches.ts)
- Skritter: https://docs.skritter.com/article/266-mobile-settings ; https://docs.skritter.com/article/195-quick-settings ;
  https://blog.skritter.com/2014/07/improve-your-character-writing-by-enabling-raw-squigs/
- Ringotan: https://ringotan.helprace.com/i375-option-to-reveal-answer-after-drawing ;
  https://kanaconbini.com/learn/ringotan-vs-kanji-study-vs-kana-conbini/
- Sigrist et al. 2013: https://link.springer.com/article/10.3758/s13423-012-0333-8
- Danna & Velay 2015: https://amu.hal.science/hal-01219688
- Kaligo: https://hal.science/hal-02480182v1/document ; SpARklingPaper: https://dl.acm.org/doi/10.1145/3550337
- Trace deletion: https://www.sciencedirect.com/science/article/abs/pii/S0959475220307349
- ARAN: https://link.springer.com/content/pdf/10.1007/3-540-40063-X_55.pdf ;
  https://www.sciencedirect.com/science/article/abs/pii/S0031320303002243
- $P: https://faculty.washington.edu/wobbrock/pubs/icmi-12.pdf ; https://depts.washington.edu/acelab/proj/dollar/pdollar.html
- Deslanting: https://publications.idiap.ch/publications/show/1273
- Zhang–Suen: https://dl.acm.org/doi/abs/10.1145/357994.358023
- Borgefors: https://www.sciencedirect.com/science/article/abs/pii/0734189X84900355
- Uchida & Sakoe: http://human.ait.kyushu-u.ac.jp/~uchida/Papers/e88-d_8_1781.pdf
- Russian cursive: https://en.wikipedia.org/wiki/Russian_cursive ; Arabic dot groups: https://arxiv.org/pdf/1402.6650
