# escriba: what to say after a refusal

Research and design, 2027-01-02, for requests 40 to 44 of `plan/notebook-round-four.md`. It goes on from
`handwriting-feedback.md` (round two), which chose one sentence a card and its marks. The owner's experience since:
the notes are better but sometimes hard to relate to the ink; an Arabic ب was refused again and again with nothing
said about height, and passed with "sits right on the line" once it was written lower.

The design that follows from this is `openspec/changes/r4-feedback/`. No app code was written.

Markers. Evidence: **[S]** well supported, **[M]** mixed or contested, **[C]** custom with no controlled test found,
**[none]** looked for and not found. Code: read in this worktree at `7691802`. **Measured** means: run here, on the
harness of `tool/feedback/`, with simulated hands over the model fonts and one planted fault. The probes are kept in
`docs/research/feedback-after-grading/` (rename to `.dart`, put in `tool/feedback/`, run with `flutter test --no-pub`).

## 0. The five findings

1. **The ب was refused for its dot, not for its height.** The letter grader fits the whole ink, dot included, into the
   outline of the model. The dot of ب is the lower edge of that outline. A dot one tenth of the letter too near the
   body shortens the outline, the body lands beside the model, and the match falls from 0.90 to 0.59. The scores then
   say "extra lines", which is false, and the note falls back to "This is not right yet". The praise "sits right on
   the line" measures the lowest ink against the model's lowest point, which for ب is again the dot. So the praise
   and the refusal looked at the same dot, and only the praise could say so (section 2.1).
2. **Most refusals say nothing.** Measured with one planted fault: 69 % of refused Arabic letters, 81 % of Hebrew,
   87 % of Cyrillic and 92 % of Devanagari got only the catch-all sentence (2.5).
3. **A cause can be proven by repairing it.** Measure one deviation, undo exactly that on a copy of the ink, grade the
   copy. If the copy passes, that was the cause. For a displaced dot this was right in 90 % of the cases in which it
   spoke and found every case. Without the measurement, or without the repair, it is wrong about half the time (2.4).
4. **The grader knows more than it tells in four more places**: height and size of a refused letter, the look-alike
   that won only because of where the ink sat, what exactly is missing in "unfinished", and ink left out because it
   lies outside the box (2.2).
5. **The research is firm on two things and silent on the rest.** Firm: feedback that says what is wrong and what
   to do teaches far more than right or wrong alone (0.49 against 0.05 in a meta-analysis of 40 studies), and
   feedback belongs after the attempt, not into the moving hand. Silent: nobody tested one correction against
   several for any motor skill, nor any order of corrections, nor what to do at the fifth refusal. Those parts of
   the design are reasoned from custom and are marked so (1, 7).

## 1. What the evidence says

Round two read abstracts only and found no study on how many corrections to give. This round opened what could be
opened. How each source was read is marked: **FT** full text, **ABS** abstract only, **TLDR** a one-line machine
summary, **SEC** reported inside another text that was read. The forge's network could not reach PubMed Central or
most publishers, so several central works are still unread (1.7). The pages were opened by a research agent of this
session, and the quotations are as it copied them.

### 1.1 How many corrections at once

- **No study compares one correction with several in handwriting or in any motor skill [none].**
- The nearest tests are in second-language writing, and they do not settle it **[M]**. Wang and Jiang (2015, FT):
  only two studies compared correcting one kind of error with correcting all within one design; the question
  "cannot, at this stage, be fully answered". Kassim and Ng (2014, FT, twelve weeks): both ways beat no correction,
  with "no significant difference" between them. Van Beuningen and colleagues (ABS, 268 learners): correcting
  everything also helps against correcting nothing. Lee's "less is more" (2019, ABS) is a position paper.
- What speaks for few: Shute's guidelines (2007, FT): "Present elaborated feedback in manageable units", and a study
  she reports in which feedback "that was too complex did not promote learning compared to simpler feedback"; she
  also calls the findings on complexity "inconclusive" **[M]**. Buszard and colleagues (2017, ABS): children of 8
  to 10 given five instructions at once, and those with less working memory got worse; there was no group with one
  instruction. Bonneton-Botté and colleagues (2020, FT, 22 kindergarten classes, a handwriting app): weaker pupils
  "may not be able to handle composite feedback", as the authors' guess. Coaching doctrine says one error at a time
  **[C]**.
- So: one correction at a time is custom with indirect support, not a finding. It is also the only choice that fits
  two lines on a phone. Nothing found argues for two.

### 1.2 In what order

- **No experiment compares orders of correction [none].**
- Language teaching puts first what blocks understanding **[C]**: Walz (1982, FT) reporting Burt and Kiparsky and
  Hendrickson (SEC): "Global errors are those that block communication"; a sentence becomes "much more
  comprehensible when the teacher corrects one global error rather than several local ones"; then errors that
  stigmatise, then frequent ones.
- Movement teaching allows several orders **[C]**: Young (1998, FT, a thesis) reporting Knudson and Morrison (SEC):
  the fault that causes the others first, "to maximize skill improvement", but instructors "can just as easily"
  take the easiest first, or the order in which they saw them.
- What hurts legibility most, by script:
  - Latin, children: poor writers had "more letters with added strokes", smaller letters and more uneven spacing
    and alignment, and did not differ in the average line or spacing (Graham, Struck, Santoro and Berninger 2006,
    ABS) **[M]**.
  - Arabic, foreign learners: of 1143 illegibilities, 50.9 % were misformed letters, "415 of which is caused by
    asmin and dots", the teeth and the dots (Alfi, Abdul Aziz and Gad 1992, ABS). One study, so a hint and not a
    result; it is the only number found for any script here, and it says dots first.
  - Chinese: components misused first, then strokes left out or misplaced (Deng and Hu 2022, ABS).
  - Hebrew, Devanagari, Hangul: nothing found **[none]**.

### 1.3 How specific

- **Say what is wrong and what to do [S].** Van der Kleij, Feskens and Eggen (2015, ABS, 40 studies of feedback in
  computer-based learning): explanation 0.49, the right answer 0.32, right or wrong only 0.05. "This is not right
  yet" is the third kind.
- Beginners need it plain (Shute, FT): for novices "hints may not be as helpful as more explicit, directive
  feedback". And she warns against long diagnoses, which "are rarely complete and not always accurate": one cause,
  and only a sure one.
- Marking the place works, after the attempt **[M]**: Connan, Jover, Saint-Cast and Danna (2023, FT, 24 adults
  learning new letters): red dots laid on the finished trace where the movement had faltered, in turn with a changed
  live trace, gave faster and more fluent writing "without spatial accuracy reduction". Adults, short term.

### 1.4 When to praise

- Praise must follow from what was done, name it and be meant (Brophy 1979, FT); teachers "were specific in only 5 %
  of their praise statements". Whether specific praise is better was rarely tested: "more empirical work is needed"
  (Jenkins, Floress and Reinke 2015, FT) **[M]**. Shute: "Use praise sparingly, if at all."
- No ratio of praise to correction holds: in 151 classrooms "no PRR threshold (e.g., 3:1, 4:1) was found"
  (Caldarella and colleagues 2020, FT), and the famous 2.9 to 1 is "entirely unfounded" (Brown, Sokal and Friedman
  2013, ABS) **[S]**.
- Feedback after good attempts: the learning gain is "small, uncertain, and potentially null" once publication bias
  is corrected (McKay and colleagues 2023, ABS); learners feel that they learned more without having done so
  (Carter, Smith and Ste-Marie 2016, TLDR) **[M]**.
- Errors as such do no harm when they are corrected (Metcalfe 2017, FT, on learning of facts, not of movement).
- So: green for a step that is done, named; nothing for the person; no quota of praise to keep up.

### 1.5 Repeated failure

- **No source tests what to do at the second, fifth or tenth failure [none].**
- Failing long predicts failing for good: "wheel-spinning" is ten practice opportunities without mastery, about a
  third of all student and skill pairs in two tutoring systems; it goes with missing prerequisites (Wan and Beck
  2015, FT, reporting Beck and Gong 2013). There is "little work in developing interventions"; what is proposed is
  to step back to what comes before (Mu 2020, FT) **[M]**.
- Practising without a correction repeats the error: "a child might have practiced the same error 10 or 15 times
  before being corrected" (Hirsch and Niedermeyer 1972, FT, about fifty kindergartners). In the same study copying
  from a model taught more than tracing that fades. Tracing is a crutch for one attempt, not a method.
- Hints: more help for the less able (Razzaq, Heffernan and Lindeman 2007, TLDR); a hint that gives the answer can
  work as a worked example (Shih, Koedinger and Scheines, ABS); but "Avoid using progressive hints that always
  terminate with the correct answer" (Shute, FT), because learners then wait for it **[M]**.
- So: change the help in steps, give the model once and go back to copying, and after about ten let go and return
  later. The steps are reasoned; only the ten has a number behind it, and that number is a definition, not an
  optimum.

### 1.6 Feedback while writing

- Feedback during the movement helps while it is there and harms what is kept: it "generally interfered with the
  learning of an accurate motor program" (Schmidt and Wulf 1997, ABS); in rowing "terminal visual feedback was most
  effective" and live feedback "fostered the correction of task-irrelevant errors" (Sigrist and colleagues 2013,
  ABS) **[S]** for simple movements, **[M]** for complex ones.
- In handwriting: gains under a changed live trace "disappeared in the post-tests" (Connan 2023, FT); an app that
  gave its feedback "on completion of each letter, so as not to interrupt the child's activity" helped middling
  pupils, and one that "interrupted the child's writing activity as soon as a mistake occurred" showed no benefit
  (Bonneton-Botté 2020, FT, the second SEC) **[M]**.
- Children need feedback for longer than adults before it is thinned out (Sullivan, Kantak and Burtner 2008, ABS).
- **Nothing was found on when to show feedback after a part was rewritten, or on what constant updating costs
  [none].** Section 4 is design.

### 1.7 Not opened

Sigrist's review of augmented feedback (2013) and Danna and Velay (2015) beyond abstracts; Koedinger and Aleven's
"assistance dilemma"; VanLehn (2006) beyond its abstract; Ellis (2008) and Sheen (2007, 2009); Magill, Coker,
Knudson and Morrison, Burt and Kiparsky and Hendrickson in the original; the studies of LetterSchool and TEGAMI.
Where these are cited above it is through another text, and marked SEC.

### 1.8 Sources

Full text: Shute 2007, Focus on Formative Feedback, ETS RR-07-11
([text](https://archive.org/download/ERIC_EJ1111586/ERIC_EJ1111586_djvu.txt)); Bonneton-Botté et al. 2020
([pdf](https://hal.science/hal-02480182v1/file/LAMPA_CE_2020_fleury.pdf)); Connan et al. 2023
([pdf](https://hal.science/hal-03900076/document)); Wang and Jiang 2015
([ERIC](https://archive.org/details/ERIC_EJ1075180)); Kassim and Ng 2014
([ERIC](https://archive.org/details/ERIC_EJ1075698)); Walz 1982 ([ERIC](https://archive.org/details/ERIC_ED217704));
Hirsch and Niedermeyer 1972 ([ERIC](https://archive.org/details/ERIC_ED106864)); Wan and Beck 2015
([ERIC](https://archive.org/details/ERIC_ED560558)); Mu 2020 ([ERIC](https://archive.org/details/ERIC_ED608061));
Caldarella et al. 2020 ([ERIC](https://archive.org/details/ERIC_ED606564)); Jenkins, Floress and Reinke 2015
([ERIC](https://archive.org/details/ERIC_ED603902)); Brophy 1979 ([ERIC](https://archive.org/details/ERIC_ED181013));
Metcalfe 2017 ([ERIC](https://archive.org/details/ERIC_ED574569)); Young 1998
([thesis](https://archive.org/details/micro_IA41159522_0456)).

Abstracts: Van der Kleij, Feskens and Eggen 2015 ([record](https://api.openalex.org/works/W2110661236)); Van
Beuningen, De Jong and Kuiken ([record](https://api.openalex.org/works/W1912990323)); Lee 2019
([record](https://api.openalex.org/works/W2965477437)); Graham, Struck, Santoro and Berninger 2006
([record](https://api.openalex.org/works/W2115084382)); Alfi, Abdul Aziz and Gad 1992
([record](https://api.openalex.org/works/W4301123456)); Deng and Hu 2022
([record](https://www.semanticscholar.org/paper/a69e64291f2c3032554ba77cdda98107cbac6fc3)); Buszard et al. 2017
([record](https://www.semanticscholar.org/paper/dc9ca68ec78facaa10fc449bda5b760df61b0728)); Schmidt and Wulf 1997
([record](https://api.openalex.org/works/W2066461332)); Sigrist et al. 2013, rowing
([record](https://api.openalex.org/works/W2171689108)); McKay et al. 2023
([record](https://www.semanticscholar.org/paper/a8eff184e2060877f7975c924d96d8f2b686ff4c)); Brown, Sokal and Friedman
2013 (arXiv 1307.7006); Sullivan, Kantak and Burtner 2008 and Shih, Koedinger and Scheines (found by title search,
record links not kept).

One-line summaries only: Carter, Smith and Ste-Marie 2016
([record](https://www.semanticscholar.org/paper/1a1c082b5accfa4f97e8fe56c22ae8b834d84aa5)); Razzaq, Heffernan and
Lindeman 2007 ([record](https://www.semanticscholar.org/paper/6940b16ffff3e97b19b7869373b3b59ad214a16a)).

For the remarks of section 6, the pages named there were opened for this report.

## 2. In the code: what the grader knows and does not tell

### 2.1 The ب, to its root

What was tried, with a right ب of the model font written by simulated hands:

| Tried | Result |
|---|---|
| The whole letter moved up or down by up to half its size, 2112 attempts of rough hands (narrow, wide, leaning, dot nearer or further) | never refused for it. It passes with the yellow "It is too high. Bring it down to the yellow line." |
| Only the dot moved up, nearer to the body, by 0.05 of the letter's size | 6 of 6 pass |
| by 0.10 | 3 of 6 pass; match 0.59, extra ink 0.45, key `scribble`; note: "This is not right yet. Compare it with the green model." |
| by 0.15 and more | 0 of 6 pass; from 0.20 the key is `confusable` (ي, then ت), the note the same |
| Only the dot moved down by up to 0.20 | 6 of 6 pass |
| by 0.30 | 0 of 6 pass |

So ب allows its dot 0.05 of the letter upwards and 0.20 downwards. It is the most touchy of the fifteen dotted Arabic
letters: over all of them, a dot 0.10 too high or too low refuses 6 % of right letters, 0.15 refuses 18 %, 0.30
refuses 58 %.

Why:
- `Stage0Verifier._compare` (`lib/grading/stage0.dart:338-395`) fits the attempt by `AxisFit.of(aBounds, box, ...)`:
  the bounds of **all** the ink onto the bounds of the model's skeleton, centre on centre. Nothing is fitted part by
  part. The dot is one percent of the ink and one edge of the box.
- The word grader does not have this fault: `WordReference` keeps the "centreline of the letters without their dots"
  and matches the dots apart (`lib/grading/word_shape.dart:122-127`). Only single letters are fitted dots and all.
- The note cannot say it. `detail.dots` is filled only when the **number** of dots is wrong (`stage0.dart:256`,
  `_dotDetail` returns null when `have == target.dots`). `Form.of` (`teacher_note.dart:566`) calls ink "too high"
  only when its top and its bottom moved the same way, so one moved edge counts as nothing. `readsAs` needs a lead of
  0.25 that a displaced dot never gives. What is left is `different`.
- The praise can. `QualityFeature.baseline` is `(a.maxY - r.maxY) / sizeR` (`quality.dart:49`): the lowest ink
  against the model's lowest point. For ب both are the dot. At 0.95 it earns the line light and the praise
  "sits right on the line" (`rewards.dart:195`, `assets/content/praise.json`). Quality is computed only for attempts
  that passed (`pipeline.dart:86-90`), so on a refusal the same number does not exist.

What this is not: it could not be replayed on the owner's own ink, which is not in the repository. It is what the
grader does with simulated ink that has this one fault, and it fits every detail of the report: refused again and
again, nothing about height, passed when lower, praised for the line.

Two things follow. The refusal needs a cause (this change). And the refusal itself is wrong: a ب whose dot is a
tenth too high is read by anybody. That is the grader's, and a decision for the owner (7).

### 2.2 Refusals whose cause is known and not told

| # | What the grader has | Where | What the learner is told |
|---|---|---|---|
| 1 | The model's dot places on the learner's ink (`target.dotComponents` through `place`) and the learner's own small strokes | `stage0.dart:262-287` | only when the number is wrong. A dot in the wrong place: nothing |
| 2 | Size, drop under the line, position and proportion of every attempt (`measures['size']`, `['drop']`, `scores.position`, `scores.proportion`, `detail.home`, `detail.footY`) | `stage0.dart:426-449`, `:228` | the keys `baseline`, `writeLarger` and so on are added `if (legible)` only (`:211`); `tooHigh`, `larger` are yellow notes only. On a refusal: nothing |
| 3 | That a look-alike won because of **where** the ink sits: `placed(r, match) = match + 0.15 * placementSimilarity` | `stage0.dart:134`, `:167-183` | `confusable`; the look-alike is named only with a lead of 0.25, which a win by place never has. Nothing |
| 4 | What is missing in writing that looks unfinished: `CompletionEstimate.missing` holds `dots`, `headline`, `strokes`, `coverage`, `extent` | `completion.dart:165-184` | "It looks unfinished. Write the rest of it." Only `CommitAction.unfinished`, a yes or no, is carried on (`practice_controller.dart:2113`) |
| 5 | Which strokes were left out because they lie outside the box | `reading_margin.dart:26`, `practice_controller.dart:2125` | the strokes are drawn faint. No sentence |
| 6 | The shear that fitted best, and how far each axis was bent to fit | `ShapeComparison.shear`, `AxisFit.sx`, `.sy` | nothing; lean and width are measured again later, on passes only |
| 7 | For a word judged letter by letter: each letter's own keys for place and line | `word_grader.dart:307-309`, `:514-516` | dropped on purpose (`_placement`): "spacing nobody asked them to match" |
| 8 | For a word judged as a line: how far the ink drifts up and down along the word (`WordWindow.dy`), its size and drop | `word_shape.dart:216-224`, `:330-334` | size on a pass only. "The word climbs" was proposed in round two (H) and never built |
| 9 | How often this item was refused in a row | `CompletionDetector.retry`, `undos`, `reopens` | nothing. `NoteMemory` keeps one last note and no count |

Measured, how much 2 and 3 matter: a right letter moved off its line by 0.3 of its size is refused in 3 to 5 % of
cases in Arabic and 6 to 10 % in Hebrew (ן for ו, ך for ר: there the place is the letter). ن is refused in 50 of 328
attempts when moved up by 0.45, ت in 21 of 357 at 0.2. In every one of these the note was `different`, and in every
Arabic one `Form.of` had the height and its direction right.

### 2.3 Every signal, and who uses it

R: a refusal's note or marks. P: a pass (yellow note, praise, effect). V: the verdict only. None: computed, unused.

| Signal | Computed in | Used by |
|---|---|---|
| `match`, `shape`, `coverage`, `extraInk` | stage 0 | V; R through `missingParts`, `extraInk`, `scribble`; P through the reward level |
| number of dots equal | stage 0 (`dotsMatch`) | V in Arabic and kana; R (`dotMissing`, `dotExtra`) |
| place of the dots against the body | not computed for letters; for words in `word_shape.dart` | R in words (`dotsMisplaced`); letters: does not exist |
| best look-alike and its match | stage 0 | V; R only with the margins of `NoteLimits.lookLead` |
| that place decided against a look-alike | stage 0 | V; None |
| size ratio, drop, position, proportion | stage 0 | P; None on a refusal |
| `highlight.extra`, `.missing`, `.model` | `highlight.dart` | R (marks); P: the model only |
| near miss (within 0.10 under the limit) | stage 0 | "known, untidy" only |
| stroke count, order, direction, late stroke, per stroke `lengthOk`, `startEndOk`, `shapeOk` | `stroke_order.dart` | R for count in cells; direction and order R only in a letter that matches, else P; `strokeShort` silent |
| headline coverage | `pipeline.dart:110` | R silent (82 to 86 % true), P (`headlineShort`) |
| quality: size, aspect, baseline, slant, fluency, smoothness, width | `quality.dart`, passes only | P |
| signed lean | `pipeline.dart:127`, passes only | P |
| Latin judge: distance, nearest letter, how much nearer | `latin_judge.dart` | V; R (`readsAs`) |
| other hand | `handwriting_grader.dart` | V; P |
| word: size, aspect, offset, extent | `word_shape.dart` | V; P for size; completion |
| word: per stretch match, coverage, drift | `word_shape.dart` | V; R (`stretch`) in Arabic only |
| word: dots missing, extra, on the wrong letter | `word_shape.dart:411` | R; silenced for words with a hamza or ة |
| word: each letter's assessment and ink | `word_grader.dart` | R (`letterUnclear`, `letterMissing`, a letter's own note) |
| word: the boxes of the letters, so the gaps between them | `word_letters.dart` (`LetterSplit.frames`) | splitting only; None |
| neural reader's misread spans | `word_grader.dart:758` | R (marks) |
| completion: what is missing, next stroke, strokes missed in a row | `completion.dart` | the wait, the stroke hint; None for the note |
| ink not read | `reading_margin.dart` | drawn faint; None for the note |
| second look (`readable`) | `reading.dart`, `word_reading.dart` | V on Scribbles |
| retries, undos, reopens | `CompletionDetector`, planner | learning; None for the note |
| last note of the item | `NoteMemory` | P (green "fixed"), and patience with mild faults |

### 2.4 Naming a cause: what is true often enough

Measured on refused letters, one planted fault each. "Right" means the planted fault was the one named, with its
direction.

| Way of naming | Arabic | Hebrew | Cyrillic | Devanagari |
|---|---|---|---|---|
| Dot place: measured against the body (limit 0.10) **and** the copy with the dot moved back passes | 79 of 88, 90 % (all 79 planted ones found) | no dots | 9 of 9 | 2 of 2 |
| Dot place: the copy passes for some shift of the small strokes, nothing measured | 65 of 95, 68 % | 3 of 3 | 7 of 8 | |
| Dot place: measured, but the copy does not pass | 0 of 56 right | | 0 of 4 | 0 of 1 |
| Too narrow: outline measured (limit 0.25) and the stretched copy passes | 15 of 35, 43 % | 26 of 27, 96 % | 36 of 38, 95 % | 6 of 9 |
| Too wide: the same | 14 of 30, 47 % | 10 of 27, 37 % | 8 of 19, 42 % | 5 of 8 |
| Lean: some shear makes the copy pass, nothing measured | 22 of 53, 42 % | 14 of 35, 40 % | 43 of 71, 61 % | 38 of 85, 45 % |
| Height: some shift of all the ink makes the copy pass, nothing measured | 1 of 25 | 4 of 12 | 0 of 5 | 0 of 15 |
| The nearest look-alike named without any margin | 12 of 117, 10 % | 18 of 95, 19 % | 8 of 15 | 76 of 127, 60 % |

What it shows:
- Measurement and repair together are the only row over the bar. Each alone is not.
- In Arabic the width fails because it was measured on the whole outline, which a moved dot changes. It must be
  measured on the body. "Too wide" fails everywhere: a lean, a stray line and a wrong letter all widen the outline.
- Trying repairs without a measurement invents causes. A repair proves a cause only for a deviation that was
  measured first, and only by undoing exactly that much.
- Naming the nearest look-alike without a margin is wrong far more often than right. The margins of round two stay.

### 2.5 What the note says today

Refused letters with one planted fault, and the note shown.

| Script | Refused | "Not right yet" | Named a cause |
|---|---|---|---|
| Arabic | 512 | 355, 69 % | dots 94, scribble 39, missing part 13, reads as 11 |
| Hebrew | 342 | 278, 81 % | scribble 41, missing part 22, reads as 1 |
| Cyrillic | 477 | 415, 87 % | scribble 42, missing part 20 |
| Devanagari | 529 | 487, 92 % | scribble 28, missing part 14 |

By fault, in Arabic: a displaced dot 74 of 79 "not right yet" (and 4 told it reads as another letter); another
letter 126 of 183; a lean 22 of 22; a width 29 of 29; a stroke cut short 26 of 32; a line too many 18 of 18.

The silence is by design of round two: a note under its bar is not shown. It is the right rule. But it leaves the
learner where the owner was.

## 3. Which fault matters most

### 3.1 The order

No study ranks handwriting faults by what they cost a reader in the way needed here (1.2). The order below is
reasoned from three things: what language teaching calls global and local errors (an error that changes the message
before one that only mars it), what motor teaching calls critical features (the fault that causes the others
first), and what the grader's own look-alike lists say a script tells its letters apart by.

| Rank | The fault | Why here |
|---|---|---|
| 0 | Nothing to judge: a tap, a scribble over it, ink outside the box, not finished | any other note would be about ink that is not the answer |
| 1 | It is another letter or word: a letter missing, a look-alike, the number or side of the dots, one stroke more in a short character, a place or size that makes another letter | a reader reads something else |
| 2 | Something is missing or too many: a part, a stray line, the top line | a reader hesitates, or reads something else in another hand |
| 3 | A part is out of place: the dot too near or too far, a part beside its place | a reader still reads it; the grader does not, and in a word the dot would sit on the wrong letter |
| 4 | The shape as a whole: too narrow, leaning, a letter unclear with no part to name | legible to a patient reader |
| 5 | The movement: direction, order | invisible on paper; it matters for speed, for joined writing and for the look |
| 6 | Cannot tell | honest, and last |

On a pass the order of round two stays (strokes, size, line, width, lean, movement), all yellow.

### 3.2 Where the scripts differ

The order of the ranks is the same everywhere. What differs is which faults fall into rank 1, because each script
tells its letters apart by different things.

| Script | Rank 1 there, beyond a wrong or missing letter |
|---|---|
| Arabic | the number of dots and their side (ب ن, ج خ, ر ز); in a word, the tooth the dots sit on; a letter on the line or dipping under it (د and ر) |
| Hebrew | a corner or a round (ד ר), a gap (ה ח), a length against the line (י ו ן, ר ך, so height and size are rank 1 for these); a final form inside a word |
| Cyrillic | the small mark (й и, ё е) and tail (ш щ, ц и); in the joined hand the number of humps |
| Greek | the accent (in spelling, not in shape); ν with a point or υ with a round |
| Latin | the tall and the tailed against the small (n h, a d, q g, o p); an open or closed ring (a u, o c); the marks of a language (ñ, é è, ç, ü) |
| Devanagari | a gap in the top line (घ ध, म भ); the vowel sign, its side and number; the dot |
| Han | the number of strokes in a short character (二 三); which line is longer (土 士, 未 末); one dot (大 太 犬) |
| Kana | the two ticks and the ring; a small kana against a full one (っ つ: size is rank 1); direction of the dashes (シ ツ, ソ ン) |
| Hangul | the side of the short line (ㅏ ㅓ), one line more (ㄱ ㅋ, ㅈ ㅊ), a letter missing from the block |

Size, height and lean are rank 1 only for the letters a script tells apart by them, and the grader already has that
list: they are the letters for which a look-alike wins by its place.

### 3.3 The rule for the next one

1. Gather what can be said: the red notes of round two that have their evidence, and the causes that are proven.
2. **Stay.** If the fault named last time is still among them, say it again (in its second wording), unless a fault
   of an earlier rank has appeared. A learner who is working on the dots is not sent to the lean because the lean
   grew.
3. Else take the earliest rank. Within a rank, the fault whose repair raises the match most.
4. When the fault named last time is gone and the attempt still fails, say so first, in green and short, then the
   next one. Without this the learner cannot tell a step done from a step ignored.
5. Never two red sentences. The other places may be marked, fainter, as today.

## 4. Regrading while a part is rewritten

Today: after a verdict, a pen-down within the grace window, an undo or an erase sets the feedback to null
(`practice_controller.dart:1975-1989`, and the same in `scribble_controller.dart`). The sentence, the marks and the
model vanish. The detector then waits (at least 1.2 s after an erase, 0.3 to 0.9 s after a pen-up that looks
complete, 3 to 8 s when it looks unfinished) and commits a whole new check. So the grade does already follow a
rewrite. What is wrong is the time between: the learner rubs out one letter and the note that told them which letter
is gone.

How it should behave:

| Question | Answer |
|---|---|
| When does it run? | Never during a stroke. After the pen lifts, by the detector's own waits. At once on the check tick. Nothing new |
| What stays on screen? | The sentence, fainter. The marks on ink that is still there. Dashed parts still to be written. The model on the ink |
| What goes at once? | The tick or cross, the praise, the pace and the reward: they were about the attempt that is open again. Marks on ink that was rubbed out |
| What never flickers? | The sentence and a mark that are the same after the new check keep their place and only regain strength. The note changes once for each check, when the check and its search for a cause are both done, never in two steps |
| While the pen is down or hovers? | Nothing changes. A check that ends meanwhile is thrown away, as the second look of `lib/scribbles/reading.dart` already is (`Look`, given up when the pen comes down) |
| How does it not nag? | Writing that looks unfinished gets no new red sentence from the automatic check; the old one stays, fainter. Only what looks finished, or the learner's own tap, brings a new verdict. A refusal during a rewrite counts for the ladder of section 5 only if the ink looked finished |
| What does it say of the part that was rewritten? | If it is right now: the green lead, with a green line under that part. If not: the same note, second wording |
| What is recorded? | What is recorded today. A retry stays a retry |

The research on live feedback points the same way (1.6): feedback during the movement guides the hand while it is
there and is missed when it is gone; feedback after it, on what is finished, teaches.

What a live grade must not become: a meter that moves with every stroke. The owner asked for the grade to change
with the rewriting, and it does, once for each finished rewriting.

## 5. The second, the fifth and the tenth refusal

The principle, from tutoring systems and motor teaching (1.5): when the same hint has failed, repeating it louder
does not help. Give more help, in steps, and in the end give the answer and move on. No source gives the numbers two,
five and ten for handwriting. They are a design choice, to be changed by what the owner sees.

| Refusal | What the learner needs | What the app does | Words |
|---|---|---|---|
| 1 | to know what is off | the note, its marks | the note |
| 2 | to see it, since the words were not enough | another wording; the model laid on the ink without a tap; the arrow from the ink to its place | "The dot is still too high. Follow the arrow." |
| 3, 4 | to know why it matters | the remark of the script that belongs to the cause, in blue under the note | "The dot of ب hangs under the line, clear of the body." |
| 3, no cause ever named | honesty | say so, and offer the model to write over | "I cannot tell what is off. Write over the model once." |
| 5 | to succeed once | the model appears in the box; the stroke demo plays once; a pass this way counts as helped, as tracing does today | "Let us do this one together. Write over the model once." |
| 6 to 9 | quiet | the model stays; the note in its second wording; nothing new | |
| 10 | to go on | the card lets go: "next" is offered at once, no further refusal is shown for the item in this visit, and the planner brings it back as it does any refused item | "Enough of this one for now. It will come back." |

Rules:
- The count is of one item, in a row, in one visit of its card. A pass ends it, and so does leaving the card.
- When the cause changes, the count of that cause starts again; the count of refusals does not. A learner who fixes
  three things in nine tries still gets the model at five.
- Never "try again" alone, never "almost", never the learner's fault. The tenth line is the app's patience running
  out with itself, and it is said that way.
- A hundred refusals cannot happen: after the tenth there is nothing left to refuse.

The owner's case run through it: first refusal "The dot sits too high. Put it lower, clear of the letter." with the
dot ringed, its place dashed and an arrow. If that had not been enough: the model on the ink and "The dot is still
too high. Follow the arrow."; then the remark; then writing over the model.

## 6. The special remarks

What makes "the dots are the letter" good: it is about the script and not about this attempt; it says in a few
words what a reader of another script would never guess; it is true every time; and it turns a rule into a picture.
A remark is not a correction. It has no tone of red, yellow or green, and it is written in blue ballpoint with a
small drawing at its head.

When: the first time the learner meets what it is about; and again under the note when a refusal is about that very
thing for the third time. One on a card at most, never the same on two cards running.

Truth: a remark is either true of the script or it is not, so it is not counted but checked once against a source.
"Source" below: **opened** means the page was opened for this report and says it; **code** means the app's own table
of look-alike pairs (`lib/app/letter_differences.dart`), checked in round two against the model fonts; **check**
means it is common teaching that was not opened here: it must be checked by someone who reads the script before it
is shown.

### Arabic

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `arab.dots` | first dotted letter; refusals about dots | The dots are the letter: ب ت ث differ only in them. | three dots | opened: [Arabic alphabet](https://en.wikipedia.org/wiki/Arabic_alphabet), "These dots are an integral part of a letter" |
| `arab.tooth` | first word with two of ب ت ث ن ي inside; dots on the wrong letter | Inside a word ب ت ث ن ي are one small tooth. The dots say which. | a tooth with a dot | `docs/research/arabic-stroke-order/cursive-bridge.md` |
| `arab.bodyFirst` | first traced word with dots | Write the whole word first. Then go back and dot it. | loop back | the same |
| `arab.lift` | first of ا د ذ ر ز و in a word | ا د ذ ر ز و never hold on to the next letter. | pen lifting | opened: the same page, six letters "can only be linked to their preceding letter" |
| `arab.dotUnder` | ب, ي; a dot too high on them | The dot of ب hangs under the line, clear of the body. | dot under a line | the app's model font (2.1) |
| `arab.dip` | first of ر ز و; too high or low with them | ر ز و dip under the line. د ذ stay on it. | tail under a line | check |
| `arab.tail` | first word ending in a tailed letter | Only the last letter of a word keeps its tail. | tail | `cursive-bridge.md` |
| `arab.taMarbuta` | ة | ة is ه with the two dots of ت. It only ends a word. | ring with two dots | opened: [Tāʾ marbūṭa](https://en.wikipedia.org/wiki/T%C4%81%CA%BE_marb%C5%AB%E1%B9%ADa) |
| `arab.rtl` | first Arabic card | Arabic runs from right to left. So does your pen. | arrow left | opened: Arabic alphabet |

### Hebrew

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `hebr.finals` | first final form | Five letters change at the end of a word: ך ם ן ף ץ. | tail | opened: [Hebrew alphabet](https://en.wikipedia.org/wiki/Hebrew_alphabet) |
| `hebr.noPoints` | first word with points | Grown-ups leave the vowel points out. You may too. | fading dots | opened: the same, "In everyday writing of modern Hebrew, niqqud are absent"; the grader accepts both |
| `hebr.corner` | ד, ר; one read as the other | ד has a corner, ר is round. The corner is the difference. | corner | code |
| `hebr.gap` | ה, ח | ה has a gap at the top left. Close it and it reads as ח. | gap | code |
| `hebr.length` | י, ו, ן | Length tells them apart: י short, ו to the line, ן below it. | ruler | code |
| `hebr.hang` | first Hebrew card | Hebrew letters hang from the top line, like washing. | washing line | check |
| `hebr.below` | ק or a final form | Only ק ך ן ף ץ go below the line. Only ל rises above. | tail under a line | check |
| `hebr.rtl` | first Hebrew word | Hebrew runs from right to left, one letter at a time. | arrow left | check |

### Cyrillic

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `cyrl.friends` | first of в н р с | Old faces, new sounds: в is v, н is n, р is r, с is s. | mask | check |
| `cyrl.hat` | й | The small hat makes й. Without it, it is и. | hat | code |
| `cyrl.yo` | ё | ё keeps its two dots here, though print often drops them. | two dots | check |
| `cyrl.tail` | щ | One small tail turns ш into щ. | tail | code |
| `cyrl.soft` | ь | ь has no sound of its own. It softens the letter before it. | feather | check |
| `cyrl.m` | т in the joined hand | In handwriting т is written like a Latin m. | mask | opened: [Russian cursive](https://en.wikipedia.org/wiki/Russian_cursive) |
| `cyrl.humps` | a joined word with two of и ш л м | и ш л м look alike in handwriting. Count the humps. | humps | opened: the same |

### Greek

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `grek.accent` | first word of two syllables | A word of two syllables or more carries one accent mark. | tick | opened: [Greek orthography](https://en.wikipedia.org/wiki/Greek_orthography) |
| `grek.sigma` | first word ending in ς | σ becomes ς at the end of a word. | tail | opened: the same |
| `grek.question` | first question in a scribble | The Greek question mark looks like a semicolon. | hook | opened: the same |
| `grek.friends` | first of ρ ν η | Old faces, new sounds: ρ is r, ν is n, η is i. | mask | check |
| `grek.nu` | ν | ν has a pointed foot. With a round one it reads as υ. | corner | check |

### Latin, and the marks of each language

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `latn.heights` | first Latin letters, for a learner of another script | Letters come in three kinds: small a, tall d, tailed g. | ruler | check |
| `latn.dotLast` | first word with i or j | i and j get their dot last, when the word is written. | dot | check |
| `es.ene` | ñ | The wave makes ñ a letter of its own, after n. | wave | check |
| `es.accent` | first á é í ó ú | The accent shows the stressed syllable: papá is not papa. | tick | check |
| `es.open` | ¿ or ¡ | Spanish opens a question too: ¿ comes first, upside down. | hook | check |
| `fr.accents` | é or è | é and è are two sounds. The lean of the accent says which. | two ticks | check |
| `fr.cedilla` | ç | The small hook keeps c soft before a, o and u: ça. | hook | check |
| `de.umlaut` | ä ö ü | Two dots change the sound: schon is not schön. | two dots | check |
| `de.eszett` | ß | ß is a sharp s. It never starts a word. | ring | check |

The owner reads English, Spanish and French: the `es` and `fr` rows are the owner's to check.

### Devanagari

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `deva.line` | first letter | The line on top runs along every letter of a word. | top line | opened: [Devanagari](https://en.wikipedia.org/wiki/Devanagari) |
| `deva.hang` | first word | The letters hang from the top line, not on a line below. | washing line | check |
| `deva.gap` | ध or भ | A gap in the top line makes another letter: घ ध, म भ. | gap | code |
| `deva.a` | first consonant | Each consonant carries a short a unless a sign changes it. | ring | opened: [Inherent vowel](https://en.wikipedia.org/wiki/Inherent_vowel) |
| `deva.before` | ि | The sign ि is written before its letter and spoken after it. | loop back | check |
| `deva.dot` | ं | The dot on top is a soft n or m, through the nose. | dot | check |

### Chinese characters

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `hani.order` | first character of two strokes | Top before bottom, left before right. | two arrows | opened: [Stroke order](https://en.wikipedia.org/wiki/Stroke_order) |
| `hani.door` | first closed box (日, 国) | Fill the box first. Then close the door at the bottom. | box | opened: the same |
| `hani.count` | 二 or 三 | One stroke more is another character: 二 two, 三 three. | stack | the characters; `word_grader.dart:329` |
| `hani.length` | 土 or 士 | Which line is longer decides: 土 earth, 士 scholar. | ruler | code |
| `hani.dot` | 太 or 犬 | One dot changes it: 大 big, 太 too much, 犬 dog. | dot | code |
| `hani.square` | first character | Every character fills the same square, few strokes or many. | square | check |

### Kana

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `kana.ticks` | first kana with two ticks | Two small ticks make the sound voiced: か ka, が ga. | two ticks | opened: [Dakuten and handakuten](https://en.wikipedia.org/wiki/Dakuten_and_handakuten) |
| `kana.ring` | first kana with the ring | A small ring turns は ha into ぱ pa. | ring | opened: the same |
| `kana.small` | っ | Small っ is not つ. It doubles the sound that follows. | big and small | opened: [Sokuon](https://en.wikipedia.org/wiki/Sokuon) |
| `kana.shiTsu` | シ or ツ | シ: dashes one below the other. ツ: side by side. | stack | code |
| `kana.soN` | ソ or ン | ソ comes down from the top. ン rises from the bottom. | two arrows | check |
| `kana.endings` | first kanji | Stop, hook or sweep: how a stroke ends is style, not spelling. | tail | check: the 2016 guideline was read only through news |

### Hangul

| Id | When first | Text | Drawing | Source |
|---|---|---|---|---|
| `hang.block` | first syllable | Letters stack into one square for each syllable. | square | opened: [Hangul](https://en.wikipedia.org/wiki/Hangul) |
| `hang.ieung` | ㅇ | ㅇ is silent at the start of a block and ng at the bottom. | ring | opened: the same |
| `hang.side` | ㅏ or ㅓ | The side of the short line is the vowel: ㅏ a, ㅓ eo. | ruler | code |
| `hang.puff` | ㅋ, ㅌ, ㅊ or ㅍ | One line more adds a puff of air: ㄱ g, ㅋ k. | puff | opened: the same, lines are added for the harsher sounds |
| `hang.double` | a doubled letter | Doubled letters are said tense: ㄲ ㄸ ㅃ ㅆ ㅉ. | stack | opened: the same (its table) |
| `hang.king` | first Hangul card | Hangul was made on purpose in the 1440s, to be easy to learn. | bulb | opened: the same, 1443 and 1446 |

62 remarks: 38 with a source (a page opened for this report, the app's own checked table of pairs, or the repository's research), 24 to check.

The drawings: 33 small ballpoint drawings on a square of 40, as the icons of the card kinds are (`kind_icons.dart`):
three dots, a tooth with a dot, loop back, pen lifting, dot under a line, tail under a line, tail, ring with two
dots, arrow left, fading dots, corner, gap, ruler, washing line, mask, hat, two dots, feather, humps, tick, hook,
wave, two ticks, ring, top line, two arrows, box, stack, square, big and small, puff, bulb, dot. Several remarks
share one.

## 7. What is uncertain

- **The owner's ink was not replayed.** The cause of the ب case is what the grader does with simulated ink. It
  fits the report in every detail, and it is still an inference.
- **All measurements are simulated**: hands made from the model fonts, one planted fault at a time. Real learners
  make several faults at once, and nobody knows how often each. The 90 % for a displaced dot is on 88 cases in one
  script. Before a note is switched on it must be replayed on real refused ink (design D10, task 17).
- **Greek** letters did not load in the probe; Japanese, Chinese and Hangul were not run (their letters are too many
  for a quick run). The notes of section 2.4 are unmeasured there.
- **Lean and height as causes** were tried only without a measurement, and failed. With a measurement they are
  untested. They may stay silent.
- **The ranks** of section 3 are reasoned. No study was found that ranks handwriting faults by their cost to a
  reader for any of these scripts.
- **The ladder** of section 5: the principle has support, the numbers have none. Shute warns against hints that
  always end in the answer, because learners wait for it. Here the model comes from refusals and not from asking,
  and a pass over the model earns only the credit of tracing; whether learners still wait for the fifth is not known.
- **The literature** was read through a network that blocks most publishers. Fourteen texts were read in full,
  the rest as abstracts, and several central works not at all (1.7). The quotations were copied by a research agent
  and not compared with the originals a second time.
- **Green beside red** is against the advice of round two and for the advice on shaping. The owner should watch
  whether it reads as praise for a failed attempt.
- **24 remarks** are unchecked, and the owner cannot check the scripts they do not read.

## 8. Decisions that are the owner's

1. Whether the near dot should be refused at all. Recommended: no. Fit the body of a letter apart from its marks,
   as words already are. That changes verdicts and belongs to `r4-marks` or a change after it.
2. Ten refusals, then let go: the number, and whether the item then counts as refused or as "readable, not pretty".
3. Writing over the model at the fifth refusal by itself, or only offered.
4. A green line before a red sentence when one step is done.
5. Who checks the remarks for Arabic, Hebrew, Cyrillic, Greek, Devanagari, Chinese, Japanese and Korean.
6. Whether the owner's refused Arabic ink may be kept by the pen bench and used to test the notes.
