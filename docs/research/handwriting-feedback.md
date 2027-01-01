# escriba: feedback a learner can act on

Research and design report, 2026-12-31, for items 14 to 16 of `plan/notebook-round-two.md`. The owner's complaint:
a note "sometimes just says 'steady lines' in a yellow sharpie. I don't know if my lines are steady and that's good,
or steady and that is bad, or not steady"; "a part is missing" and "extra parts" "provide zero valuable information".

Markers. Evidence: **[S]** well supported (meta-analysis or several independent studies), **[M]** mixed or contested,
**[C]** teachers' custom with no controlled test found. Code: **[code]** read in this checkout at `2d3cc8a`.
All web sources were read as search summaries and abstracts, not full texts: check the original before quoting a number.
`lib/grading/feedback.dart` and `stage1*` do not exist; the keys are `FeedbackKeys` in `lib/grading/assessment.dart:281`
and stage 1 is `lib/grading/quality.dart`.

## 1. Findings

### 1.1 What the evidence says about feedback

- **Feedback often hurts.** Kluger and DeNisi (1996, 607 effect sizes): feedback helps on average (d = .41), but over
  one third of interventions lowered performance, most when it pulled attention from the task to the self **[S]**.
  ([abstract](https://psycnet.apa.org/buy/1996-02773-003)) A wrong or vague note is not neutral.
- **Information is what works.** Wisniewski, Zierer and Hattie (2020, 435 studies, d = 0.48): the effect depends on
  the information carried; reward and punishment alone are weak (about 0.24 in a secondary summary), "high
  information" feedback much stronger **[S]** for the direction, **[M]** for the sizes.
  ([paper](https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2019.03087/pdf))
- **Three questions.** Hattie and Timperley (2007): useful feedback answers where am I going, how am I going, what
  next, about the task or the process. Feedback about the person ("you are great") rarely helps **[S]**.
  ([paper](https://assess.ucr.edu/sites/default/files/2019-02/hattietimperley_2007.pdf)) "Steadier lines" answers none.
- **Specific, small, about the task.** Shute (2008): be specific and clear, give elaborated feedback "in manageable
  units", focus on the task, use praise sparingly, immediate feedback for hard tasks **[S]** as a review's guidelines.
  ([paper](https://myweb.fsu.edu/vshute/pdf/shute%202008_b.pdf))
- **How many points at once.** "One cue at a time" is universal coaching advice and fits cognitive load theory, but
  no study comparing one cue with several was found **[C]**.
  ([youth cue study, wording only](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC9980803/))
- **Not after every attempt.** Guidance hypothesis (Salmoni, Schmidt and Walter 1984): constant feedback steers
  performance but weakens the learner's own error detection. Bandwidth feedback speaks only outside a tolerance, and
  silence inside it works as confirmation; it helps delayed retention **[S]** for the direction.
  ([gymnastics study](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC3796837/),
  [review](https://link.springer.com/article/10.3758/s13423-012-0333-8))
- **Praise.** Brophy (1981): praise works only when contingent, specific and credible, and teachers' praise usually
  is none of these **[S]** as a review. ([abstract](https://journals.sagepub.com/doi/abs/10.3102/00346543051001005))
  Praise of ability undermines motivation against praise of effort (Mueller and Dweck 1998) **[M]**: small samples.
- **Feedback after good trials, and talking about the line and not the hand.** Chiviacowsky and Wulf (2007) and
  Wulf's external-focus work report better learning; McKay and colleagues' bias-corrected meta-analyses find these
  effects much exaggerated by reporting bias **[M]**.
  ([2007](https://ccs2.ufpel.edu.br/wp/wp-content/uploads/2017/06/2007-RQES-78-1-Chiviacowsky-Wulf-new-version.pdf),
  [critique](https://osf.io/preprints/psyarxiv/3nhtc_v1)) Cheap to follow, not a reason to build anything.
- **Handwriting teaching.** Santangelo and Graham (2016): explicit teaching improves legibility and fluency,
  motor-only drills do not **[S]**. ([paper](https://link.springer.com/article/10.1007/s10648-015-9335-1)) Graham
  (2009): short practice, then the learner circles their own best letter; the teacher reinforces successes and
  corrects as needed **[C]**, widely used. ([article](https://www.aft.org/sites/default/files/graham.pdf))
- **Wrong flags cost trust.** Writing-evaluation tools are tuned for precision over recall because a false alarm is
  held to do more harm than a missed error; learners then reject correct notes too **[M]**, practice more than proof.
  ([Criterion study](https://www.researchgate.net/publication/366645137_Feedback_precision_and_learners'_responses_A_study_into_ETS_Criterion_automated_corrective_feedback_in_EFL_writing_classrooms))
- Timing: `error-highlighting.md` §1 already covers it (after the check, never while writing).

### 1.2 How teachers phrase corrections (all **[C]**: custom, sources are curricula, guides and teaching blogs)

| Script | What teachers check, in their words | Source |
|---|---|---|
| Latin print | Four keys: shape, size, spacing, slant; "circle your best letter that has a vertical line". Check letter: "start correctly, do each step, bump the lines" | [Zaner-Bloser](https://www.zaner-bloser.com/sites/default/files/2025-03/Zaner-Bloser-Handwriting-G3-Teacher-Edition-Sample.pdf), [Learning Without Tears](http://cdn.lwtears.com/downloads/TGDC.pdf) |
| Latin cursive, calligraphy | "Slow down until each stroke is deliberate"; one slant, checked against slant lines; even exit strokes give even spacing; a and c and e the same height | [Longbourn](https://longbournpapers.com/journal/fixing-common-calligraphy-mistakes/), [OT Toolbox](https://www.theottoolbox.com/diagnosing-cursive-writing-problems/) |
| Cyrillic cursive | Count the humps (и one, ш three); л and м start with a hook, without it they read as и and ш; т looks like m; о в б ю join high | [Wikipedia](https://en.wikipedia.org/wiki/Russian_cursive), [dailycyrillic](https://dailycyrillic.com/learn/russian-cursive) |
| Greek | ν: pointed bottom, curved right side, or it reads as v; υ round; ρ starts below the line and closes its circle | [greekalphabet.org](https://greekalphabet.org/greek-handwriting/) |
| Hebrew | ר is a curve, ד has a corner; ז's bar overhangs both sides; ו reaches the line and ן goes below it; final forms at the end only; cursive letters do not join | [Cursive Hebrew](https://en.wikipedia.org/wiki/Cursive_Hebrew), [elon.io](https://elon.io/grammar/hebrew/pronunciation/print-vs-cursive) |
| Arabic | Body of the word first, then the dots; which letters sit on the line and which drop below; proportions counted in dots (alif 5 to 7, schools differ); "slow right down" | [arabic123](https://arabic123.com/blog/how-to-write-arabic-step-by-step-guide), [Kalimah](https://kalimah-center.com/naskh-arabic-calligraphy/) |
| Devanagari | Do not leave out or break the headline; even letter height; place the matras with care. Sources disagree on when the headline is drawn | [verbacard](https://verbacard.com/blogs/news/common-mistakes-learning-devanagari-how-to-fix) |
| Hangul | Each block fills its square; ㄹ is three strokes, ㅁ four, ㄷ is not a c; ㅊ has one stroke more than ㅈ; the final consonant sits centred at the bottom | [hangeulmate](https://www.hangeulmate.com/blog/hangul-stroke-order), [cursa](https://cursa.app/en/page/writing-hangul-clearly-stroke-order-proportions-and-handwriting-tips) |
| Kana, kanji | Stroke endings stop, flick or sweep (tome, hane, harai). Japan's Agency for Cultural Affairs (2016): these are not errors when the skeleton of the character can be read | [unihongo](https://unihongo.com/japanese-stroke-endings-tome-hane-harai), [report on the guideline](https://nlab.itmedia.co.jp/cont/articles/3276773/) |
| Chinese | Close the box last; 撇 before 捺; verticals straight, horizontals steady; do not exaggerate hooks | [hanzistroke](https://www.hanzistroke.com/blog/basic-strokes), [elon.io](https://elon.io/grammar/chinese-mandarin/hanzi/stroke-order-rules) |

What the cues share: they name a **part** (the top, the tail, the hook, the bar), give a **verb** (round, close, carry,
start, count), and often a **contrast** with the look-alike letter. None is a bare quality noun like "steady lines".

### 1.3 What the grader measures today **[code]**

- **Stage 0** (`stage0.dart:120-228`): `match`, `coverage`, `extraInk`, dots equal or not, and the best fitting
  look-alike (`confusedWith`, named from 0.8 × the match threshold). Keys: `tooLittleInk`, `scribble`, `confusable`,
  `confusableDots`, `missingParts` (coverage < 0.65), `extraInk` (> 0.3), `shape` (match < 0.7); on a legible
  attempt `writeLarger`/`writeSmaller` (size ratio < 0.75 or > 1.33), `aspect`, `baseline`, `moveIntoBox` (`:368-391`).
- **Where**: `InkHighlight` (`highlight.dart`) holds `extra` (runs of ink off the model), `missing` (runs of the
  model with no ink, placed on the learner's ink), `strokes` (indices the stroke matcher rejected or found
  reversed). `highlightView` shows `extra` and `missing` only on an illegible attempt (`practice_controller.dart:155`).
- **Strokes** (`stroke_order.dart`, glyphs with reference strokes; `assets/refs` has all ten tracks): expected and
  actual count, `orderErrors` and `directionErrors` as stroke indices, and per stroke `lengthOk`, `startEndOk`,
  `shapeOk`. Order-error strokes are not in `highlight.strokes` today (`pipeline.dart:74-79`).
- **Quality** (`quality.dart`, legible single glyphs only): `size`, `aspect` and `baseline` as signed ratios, `slant`
  as an unsigned angle (absent for round glyphs and own shapes), `fluency` (speed peaks per stroke), `smoothness`
  (log dimensionless jerk), `width` (variation of pressure). A key is emitted when a score is under 0.5.
- **"Steadier lines"** is `smoothness` under 0.5 (`practice_controller.dart:54`). The measure is jerk of the pen's
  speed over time. It says the movement had stops and restarts. It does not measure wobble of the line on paper, and
  a slow, careful first attempt (what every calligraphy teacher asks for) scores badly. The note is unsupported as
  worded, and `fluency` reports nearly the same thing.
- **Words** (`word_grader.dart`): cells (Han, kana, Hangul) and apart letters (Hebrew, Greek, print Cyrillic and
  Latin) are judged letter by letter; `Assessment.letters` says which failed, and the highlight holds only the failing
  letters' runs. The stroke groups per letter (`LetterSplit.groups`) and each letter's own keys are computed and then
  dropped (`:392-418`). Joined writing (Arabic, Devanagari, cursive hands) is compared in letter-wide stretches
  (`WordWindow`: x, drift `dx`/`dy`, match, coverage, extra ink); failing stretches give `departures`, and the neural
  reader's misread spans give x ranges. Dots: `DotVerdict` ok, missing or extra, with place and side per dotted letter
  inside `word_shape.dart:448-500`, reduced to one key. A passing word gets only the two size notes; no quality.
- **Selection today**: stroke keys, then stage 0, then quality by lowest score; two notes shown (`maxFeedback = 2`).
- **Praise today**: green "easy to read" on a plain pass, the reward levels, and "best yet" when beauty beats the
  item's best by `bestYetBy` (`rewards.dart:377`).

## 2. Messages

Wording rule: say what was seen, then what to do, in two short sentences with a verb each; name the part or point to
the mark; talk about the ink, not the hand; never a bare noun phrase. Each key needs its parameters (N, the glyph)
for localisation. Colours: **red** = clear error (red pen), **yellow** = legible, could improve (amber text on the
yellow highlighter), **green** = recognised progress. A mark on the ink always has the colour of its note (§5).

### 2.1 Measurable today (the data is already in `Assessment`; wording and selection change)

| # | Condition (existing data) | Message | Colour | Mark on the ink | Scripts |
|---|---|---|---|---|---|
| 1 | `tooLittleInk` | That is only a tap. Write the whole letter. | red | none | all |
| 2 | `scribble` (fails, extra ink > 0.4, coverage fine) | The letter is under extra lines. Write it once, cleanly. | red | the `extra` runs | all |
| 3 | `confusable`, `confusedWith` = X, attempt illegible | This reads as X. Look at how the model differs. | red | `missing` ghost and `extra` runs | all |
| 4 | Legible Latin letter with a nearer look-alike X (`confusedWith` on a pass) | It is close to X. Make the difference clearer. | yellow | none | Latin |
| 5 | `missingParts` and `missing` runs exist, no `extra` runs | A part is not written yet. Add the dashed part. | red | dashed ghost | all |
| 6 | Fails, both `missing` and `extra` runs exist | The marked part is out of place. It belongs on the dashed line. | red | `extra` run and ghost | all |
| 7 | `extraInk`, `extra` runs exist, no `missing` runs | The marked line is not part of this letter. Leave it out. | red | `extra` runs | all |
| 8 | `strokeCount`, counts from `order` | This one takes N strokes. You wrote M. | red in Han, kana, Hangul; yellow elsewhere | none | glyphs with reference strokes |
| 9 | `strokeDirection`, index from `directionErrors` | The marked stroke runs the wrong way. Start it from the other end. | as row 8 | that stroke | same |
| 10 | `strokeOrder`, index from `orderErrors` | The marked stroke came at the wrong moment. Watch the order once more. | as row 8 | that stroke (add the indices to the highlight) | same |
| 11 | Matched stroke with `lengthOk` false | The marked stroke is too short. Carry it to its end. | yellow if legible, red if not | that stroke | same |
| 12 | 2 or 3 stroke character with one stroke more (`_strict`) | One stroke too many. That makes another character. | red | none | Han, kana, Hangul |
| 13 | `writeLarger` / `writeSmaller` | Write it larger. Fill the space between the lines. / Write it smaller. Keep it between the lines. | yellow | none | all, words too |
| 14 | `aspect`, sign from `features['aspect']` | Make it wider. / Make it narrower. | yellow | none | all but own shapes |
| 15 | `baseline`, sign from `features['baseline']` | It sits too high. Bring it down to the line. / It sits too low. Lift it to the line. | yellow | short yellow line where the model's foot is | single glyphs |
| 16 | `moveIntoBox` | Write it in the middle of the box. | yellow | none | single glyphs |
| 17 | `slant` score < 0.5 | It leans more than the model. Stand the long strokes up. | yellow | none | glyphs with a long axis |
| 18 | `fluency` or `smoothness` < 0.5, **and** the item has passed before, **and** not a word | The pen stopped and started inside a stroke. Now that you know it, write each stroke in one go. | yellow | none | all, with timestamps |
| 19 | Word judged letter by letter, exactly one letter L failed | The letter L is not clear yet. Compare it with the model. | red | that letter's runs | Hebrew, Greek, print Cyrillic and Latin, cells |
| 20 | Joined word, failing stretches with `departures` | This part of the word does not match. Compare it with the model. | red | the stretch's runs | Arabic, Devanagari, cursive hands |
| 21 | `confusableDots` (no detail carried yet) | Check the dots. | red | none | Arabic, kana |
| 22 | Only `shape`, or any case of §4.3 | This does not look right yet. Compare it with the green model. | red | none; show the model on the ink | all |

Say nothing for `widthRhythm` ("vary the pressure"): pressure is not line width, the target is a guess per script, and
a finger has none. Keep it in the beauty score only. Row 18 replaces both "one smooth movement" and "steadier lines".

### 2.2 Needs a small new measurement or plumbing

| # | What to add | Message | Colour | Mark | Scripts |
|---|---|---|---|---|---|
| A | Carry `DotVerdict` and the unserved `WordDots` out of `_dotVerdict`; for one glyph, the attempt's dot count beside `target.dots` | A dot is missing here. / One dot too many. / This letter has N dots. | red | ring at the model's dot place | Arabic, kana marks |
| B | Carry the "dots in the wrong order" case (`word_shape.dart:489-497`) | The dots sit on the wrong letter. | red | the dots | Arabic |
| C | Keep `LetterSplit.groups` and each letter's keys in `Assessment` | Rows 3 to 17 said of one named letter: "In L: ..." | per row | all ink of that letter | apart scripts, cells |
| D | A sentence per look-alike pair in the content packs (written by a person, shown when `confusedWith` is that pair) | "ד has a corner at the top. Yours is round like ר." "л starts with a hook. Without it this reads as и." | red | ghost and runs | every script with look-alikes |
| E | Signed slant: the sign of the best shear (`ShapeComparison.shear`) or of the axis difference | It leans to the right. Stand it up. / It leans to the left. | yellow | thin yellow line along the ink's axis | glyphs with a long axis |
| F | Count closed counters: holes in the rasterised ink against holes in the reference (both helpers exist) | The loop is open here. Close it. | yellow if legible, red if not | ring at the model's hole | Latin, Cyrillic, Greek, Arabic, Hebrew ם ס, Hangul ㅇ ㅁ, kana, Devanagari |
| G | A `missing` run that reaches the end of a model line (glyphs without reference strokes) | The line stops short. Carry it to the end. | as row 11 | ghost of the missing end | all |
| H | Trend of `WordWindow.dy` along the word | The word climbs. Keep it level. / The word sinks. | yellow | yellow line from first to last foot | all line words |
| I | Spread of letter heights from the letter groups (needs C) | The letters differ in height. Keep the small ones the same size. | yellow | the tallest and the smallest | apart scripts |
| J | Put `headlineCoverageOf` (already used by the completion estimate) into the assessment | Draw the top line across the whole word. | red when absent, yellow when short | ghost of the headline | Devanagari |
| K | Wobble on paper: mean distance of a stroke from its own smoothed path, on long model strokes only | The marked line wavers. Draw it in one pull. | yellow | that stroke | all |
| L | Remember the last note shown for this card | Praise rows of §3 | green | where the old mark was | all |

D is the cheapest way to real calligraphy cues ("round the top"): the grader already measures that the look-alike
fits better, and a person writes what tells the pair apart. Every new measurement must pass §6 before it speaks.

### 2.3 Not possible now

| Cue teachers give | Why not |
|---|---|
| "Round the top well", "sharper corner", by itself | The model has no named parts and no curvature comparison. Only through D, per look-alike pair. |
| "Don't rush the tail" | Needs speed per part and part labels, and proof that end speed predicts a bad tail. Row 11 and G say the measurable half: the stroke stops short. |
| Stroke endings (stop, flick, sweep), hooks, thick and thin | No pen angle; pressure is not width. In Japanese they are officially not errors. |
| Joins and exit strokes in cursive | Joined Latin is judged by eye (`Assessment.eye`); no join model. |
| Naming the wrong letter in joined writing | Letters cannot be cut apart. Only a stretch, or a misread span of the neural reader, can be shown. |
| Proportions in dots, height of the teeth, balance inside a Hangul block | No segmentation into parts or jamo. |
| Spacing between words, grip, posture, arm movement | One word per card; no data on the hand. |

## 3. Praise

Green means **progress the grader can show**, not a good mood. All rows need a legible attempt with no red note.

| Condition | Message | Mark | Status |
|---|---|---|---|
| The fault of the last note on this card is gone (L) | "On the line now." "The dots are right now." "All N strokes, in order." "No extra lines this time." | green highlighter where the old mark was | small (L) |
| First legible attempt on this card after a failed one | That fixed it. | none | today (`firstTry` false, legible) |
| `bestYet` (beauty beats the item's best by `bestYetBy`) | Your best one yet. | none | today |
| First pass from memory (`recall`, never `met` before) | Written from memory. | none | today |
| Plain pass, nothing to improve | easy to read | none | today (kept) |
| Hard item, clean | that was a hard one | none | today (kept) |

Stay silent when: the attempt is illegible (no consolation praise beside a red note); nothing changed since the last
attempt and the reward level already speaks; the quality was not measured (words, own shapes, no pressure, no
timestamps); the pass came from the neural reader alone; the same green sentence was shown on the previous card.
Never praise the person or their talent, only the ink. Speed is praised only for a well formed letter (as today).
A good attempt with no note is itself the confirmation (bandwidth feedback): do not fill the silence.

## 4. Choosing the one message

1. **Gates first**, as today: `tooLittleInk`, "unfinished?", judged by eye, "known, untidy". Their text stands alone.
2. **Illegible attempt: one red sentence.** First candidate that passes §6, in this order: look-alike named (3, D),
   dots (A, B, 21), stroke count in cell scripts (8, 12), headline (J), out of place (6), missing (5), extra (7),
   one failed letter (19), one failed stretch (20), direction and order (9, 10). Reason for the order: the earlier
   ones change which letter it is; the later ones change how it looks.
3. **Catch-all (row 22)** when any of these holds: no candidate passes §6; three or more kinds of fault are present;
   the marks would cover more than about half of the ink; more than a third of a word's letters or stretches fail;
   the match is a near miss (within 0.10 under the threshold) with no located runs. Show the model on the ink and
   no other mark. The catch-all is honest: it says the grader sees a difference and cannot name it.
4. **Legible attempt: at most one yellow sentence**, and none at reward level woah (as today). Order: stroke rows
   (8 to 11) where they are yellow, then size, baseline, width, slant, level word, loop, movement. A quality note
   (13 to 18, E to K) speaks only when its score is under 0.35, or under 0.5 on two attempts of this item in a row.
5. **Green replaces yellow** when §3 row 1 applies: progress on the thing just taught beats a new correction.
6. So a card shows one sentence, or one green and nothing else. `maxFeedback` drops from 2 to 1 for display; the
   second key stays in the stored assessment for the next attempt's comparison.

The thresholds in 3 and 4 are proposals. Measure them on the grading harness before shipping (§6).

## 5. Colour on the ink

- **One note, one colour, the same on the ink.** Tone and form go together, so that colour is never the only signal
  (red and green are the pair most often confused): red = thin pen (ring, underline, dashed ghost), yellow = wide
  highlighter swash, green = wide green swash. Today's neon pink for stray ink becomes the red pen ring, and today's
  yellow on rejected strokes follows the tone of its note (red in cell scripts, yellow elsewhere).
- **A word with a few errors** (the 10 letter word with 2 small errors): mark up to **three** places. The place of
  the sentence gets the full mark; the others get the same form, fainter, with no sentence. If both places have the
  same fault the sentence may count them: "Two letters are not clear yet." More than three places, or more than a
  third of the word: catch-all, model on the ink, no marks.
- **Letters that stand apart** (Hebrew, Greek, print Cyrillic and Latin, cells): with C, underline all the ink of
  the failing letter in red and draw its ghost or runs on top. The sentence names the letter.
- **Joined writing** (Arabic, Devanagari, cursive hands): never claim a letter. Mark the stretch: the learner's ink
  clipped to the failing window's x range (`_clip` does this for misread spans), widened by a quarter letter each
  side because windows drift. Say "this part". Exceptions that may be exact: a dot (A, B: each dot group has a place
  and belongs to one letter), the headline (J), and a misread span when the neural reader matched every other span.
- **Legible attempts** show no red at all. Yellow marks are guides drawn beside the ink (the line it should sit
  on, the axis it leans along) and the swash on one stroke. `showErrors` stays false for runs and ghosts.
- **Green** is drawn only where a yellow or red mark stood on the previous attempt of the same card.
- The model on the ink stays a faint green pen line, thinner than the green highlighter, so the two are not confused.

## 6. Risks of a wrong note, and how sure the grader must be

Risks, worst first:
1. **A red note on a correct letter.** The learner unlearns a right habit, and stops believing every later note.
   Likely where a legitimate hand differs from the font: other hands and own shapes (already exempt from shape
   notes), strokes natives merge (ㄹ, ㅁ), stroke endings, Arabic dots written as a dash or a caret.
2. **A named look-alike that is wrong.** "This reads as X" is the strongest claim the app makes. Today X is named
   from a match of 0.56. Name it only when X beats the target by at least `competitorLead` (0.05) and X itself
   reaches the match threshold; otherwise use the catch-all.
3. **A located mark in the wrong place.** In joined writing the stretch can be off by a letter. Hence "this part".
4. **A movement note on careful writing.** Rows 18 and K punish the slow, deliberate strokes that teachers ask of a
   beginner, and they depend on the device's sampling. Never on a new item, never on words, never red.
5. **Stroke count, order and direction outside Han, kana and Hangul.** There they are conventions, not correctness
   (left-handed writers often pull horizontals the other way: custom, not verified). Yellow, and never the reason an
   attempt fails.
6. **Praise that is not earned** teaches the learner to ignore green.

Rule: **a specific note needs more evidence than the verdict does.** The verdict may fail an attempt at the threshold;
a sentence that names a cause needs a margin beyond it, or it falls back to the catch-all.

| Note kind | Speak only when |
|---|---|
| Red, located (5, 6, 7, 19, 20, G, J) | the run is at least twice the minimum run length and the score is 0.10 past its threshold |
| Red, names a letter or look-alike (3, 19, D) | the margin of risk 2; in words, exactly one letter failed and it scores under `_clearlyRead` |
| Dots (A, B) | the body of the letter or word passes without them |
| Stroke rows (8 to 12) | the reference has strokes for this exact form, and the shape matched it (not another hand) |
| Yellow, quality (13 to 18, E to K) | §4.4: clearly off once, or mildly off twice in a row |
| Green | the fixed fault was shown as a note on the previous attempt and its score is now above 0.6, not just above 0.5 |

Before any row ships, measure it on the harness of labelled and simulated attempts: of the times the note fires, how
often is it true? Proposed bars: 90% for red, 80% for yellow, 95% for a named look-alike. A row under its bar stays
silent and the catch-all covers it. These bars are a judgement, not a research result; what the research supports is
the direction: fewer, surer, more specific notes do more good than many uncertain ones (§1.1).

## 7. Not verified

- No full text was read: effect sizes and quotations come from abstracts and search summaries.
- Teachers' cues (§1.2) come mostly from curricula samples and teaching blogs. No controlled study of any particular
  cue wording for handwriting was found. For kana beyond stroke endings and for Greek ζ and ξ the sources are thin
  or disagree; for Devanagari they disagree on when the headline is written.
- The Japanese guideline was read through news reports, not the Agency's own document.
- No study was found on colour-matched marks on a learner's own ink, or on how many marks a learner can use at once.
  The limit of three places is a design choice.
- Whether the controller already remembers the last note per card (L) was not checked.
- The thresholds and bars in §4 and §6 are untested proposals; no harness was run for this report.
