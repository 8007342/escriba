# A personal hand: several accepted shapes, the learner's own model, consistency

Design note, 2026-12-28. Companion to [open-models.md](open-models.md). It informs the OpenSpec change
`openspec/changes/personal-hand/`.

Goal: stop grading everyone against one font. Accept the shapes that real writers use, notice which ones this
learner uses, build a model of *their* hand from published shapes, guide them toward a steadier version of it, and
rate how consistent they are. Legibility stays a separate gate that personal data cannot move, so a mistake is
never learned as style.

What this rests on: the code in `lib/grading/` as read on 2026-12-28, the variant harness numbers in
`error-highlighting.md`, and a small amount of literature (marked where it was only found by search or recalled).
The sample counts in §4 are arithmetic under stated assumptions. **None of them has been measured on Escriba
attempts yet**; task group 0 of the change measures them first.

## 1. Where the app is today

- **One model per letter.** Stage 0 compares the attempt with the style font's glyph. It already takes
  `alternates` ("other valid shapes of the target … the best fitting one is graded", `stage0.dart`), used today
  only for a glyph's reference strokes.
- **Other hands are rejected.** The variant harness reports that correct letters written in another hand are
  rejected 78% of the time for Cyrillic, 31% for Devanagari and 23% for Latin (`error-highlighting.md` §3.5,
  "other hands rejected"). A Russian who writes т as the cursive three-legged form is told it is wrong.
- **Quality means likeness.** `QualityScorer` scores size, aspect, baseline and slant by their distance from the
  reference glyph. `StyleProfile.forStyle` widens the slant tolerance for cursive styles; it is still a fixed
  target per style.
- **Preference is a vote.** `PreferenceModel` re-weights the seven quality features from thumbs and counts votes
  per style. It never touches legibility. That rule is sound and stays.
- **"Local adaptation" does little, and what it does is risky.** See `open-models.md` §5: prototypes are lost on
  reload, unused on the web worker path, and in the Dart fallback they can raise the score that turns a failed
  verdict into a pass for cursive styles. The export keeps only accepted attempts, without time, size or position.

## 2. Five layers, one direction of influence

```
 published forms ──►  1. LEGIBILITY GATE  ──► legible? ──► 2. which form was it ──► 3. personal model
 (content, fixed)        (no personal input)      │                                    │
                                                  └──────────► 4. consistency  ◄───────┤
                                                                                       ▼
                                                                                 5. personal guide
```

Information flows left to right and down. Nothing learned about the learner flows back into layer 1.

| Layer | Reads | Writes | May be personal |
|---|---|---|---|
| 1. Legibility | Attempt, published forms, confusables, competitors | Verdict, matched form, margins | **No** |
| 2. Form use | Verdicts with a clear margin | Counts per letter and form | Yes |
| 3. Personal model | Clear legible attempts | Centres and spreads of size, slant, aspect, baseline; a mean shape per form | Yes |
| 4. Consistency | Layer 3 and the attempt | Scores and notes | Yes |
| 5. Guide | Layers 2 and 3, published forms | The grey model, the demo, the hint | Yes |

**Rule L1 (the invariant).** The legibility verdict of an attempt is a function of the attempt, the target, the
frame, the content and the grader version. Loading, changing or erasing a personal profile does not change it.
This is testable: run the variant harness with an empty profile and with adversarial profiles and require
identical verdicts.

What L1 removes from today's code path: personal prototypes may not raise a recognition score that decides
legibility. If a recogniser is ever allowed to overturn a stage-0 fail, it must be the bundled model alone, and
only for scripts where that model was measured (not the four with random prototypes).

## 3. Several accepted shapes per letter

### 3.1 What a form is

A **form** is one published way to write a letter: Cyrillic т as print т or as the school-cursive three-legged
shape; д with a tail below or as the looped ∂-like shape; Latin a with one storey or two, 7 and z with or without a
bar; Hebrew block and cursive letters; Devanagari अ, झ and ण in their Bombay and Calcutta-style variants.

Each form in the content pack carries:

- `id` (`cyrl:т/print`, `cyrl:т/cursive`), a short label for the learner, and the **hand** it belongs to (`print`,
  `school-cursive`, …);
- a **reference**: a glyph of a bundled OFL font, or authored reference strokes (as `assets/refs/`);
- its **source**: where this shape is published as a way to write the letter. Rule taken from
  `arabic-stroke-order`: a form without a named source does not ship;
- its **own confusables**. This is the part that makes forms safe. Cursive т looks like Latin m and sits one
  stroke away from cursive ш; print т does not. Confusables belong to the form, not to the letter.

### 3.2 How the gate uses them

1. Compare the attempt with every form of the target (`alternates`), each in its own shape frame. Keep the best.
2. Compare with the confusables of *that* form and with the script's competitors, as now.
3. A form of another letter is a competitor like any other. If the attempt fits a form of a different letter at
   least as well, it is not legible. More forms means more competitors, so the false-accept rate must be measured
   again for every script that gains forms (the harness already has the columns).

Accepting a form does not depend on the learner having used it before, on the active style, or on anything in the
profile. A learner may write print т on Monday and cursive т on Tuesday and both pass.

### 3.3 What is not a form

Whatever the learner happens to write. Forms come from content, reviewed, with sources. The personal model in §5
can make the *guide* look more like the learner; it cannot add an accepted shape.

## 4. Learning which forms they use, and how many samples that takes

### 4.1 Evidence that counts

An attempt is **evidence** when all of these hold:

- it passed layer 1 **clearly**: the match is above the pass threshold by a margin, and the lead over the best
  confusable and competitor is above the tie margin (suggested: match ≥ threshold + 0.05, lead ≥ 0.05; tune on the
  harness);
- the learner was not tracing. Traced ink copies the model. Copy with the model visible counts at half weight;
  recall counts fully;
- the learner did not mark the check as wrong.

Everything else is ignored by layers 2 to 5. A failed attempt, a narrow pass and a traced letter teach the profile
nothing. This is the second guard against learning mistakes, after L1.

### 4.2 Form use

Per letter, keep a count for each form, with a prior of 1 on the form the active style teaches and 0.5 on the
others. The learner **uses** form f when its share of the posterior is at least 0.8 and it has at least 5
evidence attempts. Checks on that rule:

- two forms, five attempts all in the non-taught form: (5 + 0.5) / (5 + 1.5) = 0.85. Decided after five.
- four of five: (4 + 0.5) / 6.5 = 0.69. Not decided; the guide stays as it was.

Letters share a hand. A learner who writes cursive т, и and ш very likely writes cursive д. So keep one more
count per script and hand, and use it as the prior for letters with no evidence yet: once 3 letters are decided
for the same hand, an unseen letter of that hand starts at 0.6 for it. This is the only place where one letter
informs another, and it affects the guide only.

Counts decay: weight each attempt by 0.98 per later attempt of the same letter (half-life about 35), so a learner
who changes hand is followed within a few sessions.

### 4.3 How many samples

Rough needs, under assumptions that task group 0 must measure:

| What | Assumption | Samples | When reached |
|---|---|---|---|
| Form of one letter | forms are clearly distinct in the matcher | 5 evidence attempts of that letter | 1–2 sessions per letter |
| Hand of the script | 3 letters decided | ~15 | first session with a second hand |
| Slant, per script | within-writer spread ≈ 5°; want the mean within ±2° at 95% | (1.96 × 5 / 2)² ≈ **24 letters** | first session |
| Size, aspect, baseline offset, per script | spread ≈ 10% of the mean; want ±4% | ≈ **24 letters** | first session |
| Spread (the consistency itself) | sd within ±25% at 95% | ≈ **30–35 letters** | 1–2 sessions |
| Mean shape of one form | averaging several instances already looks better than most single ones (Zitnick 2013, found by search, not read) | **5 minimum, 8–12 kept** | 2–4 sessions per letter |
| Preference by pairs | one coefficient per feature, 7 features, prior-regularised | ~20–30 pairs to move a weight | weeks; optional |

The 5° and 10% spreads are placeholders. Adult native writers are steadier; a learner in week one is not. If the
measured spread is double, the counts are four times larger.

### 4.4 Cold start

With no profile:

- **Legibility** works fully from the first stroke: all published forms are accepted (§3.2). Nothing waits for
  data.
- **The guide** is the style the learner picked, as now.
- **Consistency** has two sources that need no history: (a) inside one word or line, the spread of letter height,
  slant and baseline, and the evenness of gaps; (b) for single letters, the script-level centres from the first
  ~24 letters. Until (b) exists the app says nothing about consistency of single letters. It does not fall back
  to "distance from the font" under the same name.
- **Each quantity carries its count.** A consumer asks "slant centre, and from how many?" and gets nothing below
  the minimum. No silent default that looks like knowledge.

## 5. The personal model and how shapes are blended

### 5.1 What it holds

Per script:

- centres and spreads (median and a robust spread from the last 50 evidence attempts) of slant, size relative to
  the writing line, aspect, baseline offset, and for words: letter gap and word slope;
- the hand in use, and per letter the form in use (§4.2);
- per used form, up to 12 evidence attempts and their **mean shape** (§5.3).

It is derived data. Attempts with raw ink are already stored (`learner-profile`: "attempts (with raw ink)"). The
model can be rebuilt from them, so it carries the grader version and is rebuilt when the grader changes.

### 5.2 Blending: choose per letter, interpolate only inside a form

Two ways to make a model that is "a mix of fonts":

**Interpolating strokes between two fonts.** Resample matching strokes of font A and font B and move each point
part of the way. This works when both shapes have the same strokes in the same order and the same loops. Variable
fonts do exactly this, and their masters are drawn to be compatible. Between two *different forms* it fails: half
way from print т to cursive т is not a letter anybody writes, and nothing guarantees it is legible. Automatic
stroke correspondence between unrelated fonts is the part that goes wrong quietly.

**Choosing per letter.** For each letter take one published form, whole. Every shape shown is a real letter with
a source. The weakness is a mixed look: glyphs from different fonts differ in weight, width and x-height.

Recommendation, in three steps that each stay legible by construction:

1. **Choose the form per letter** from the published set (discrete, §4.2).
2. **Apply the personal global parameters** to whatever is shown: shear by the learner's slant, scale to their
   size, fit their aspect, all clamped to the style's legible band (§6). These are the same affine fits stage 0
   already tolerates (`AxisFit`, the slant shears), so the result stays inside what the gate accepts. Draw guides
   as centrelines with one pen width so that mixed fonts do not look mixed; the grader already extracts those
   skeletons.
3. **Inside one form only, blend toward the learner's mean shape**: `guide = (1 − λ) · reference + λ · mean`,
   point by point along matched strokes, with λ rising from 0 at 5 samples to at most 0.5 at 12. Then pass the
   blended guide through the legibility gate as if it were an attempt. If it does not pass clearly against its
   own form and confusables, show the reference. A guide that would fail the check is never shown.

So "blend of existing fonts" means: forms picked per letter from several fonts and reference sets, one slant and
size, and a bounded pull toward the learner's own average inside each form. It does not mean morphing between
unrelated shapes.

### 5.3 The mean shape

For a form with reference strokes or a skeleton:

1. Take evidence attempts whose stroke count can be mapped to the reference's strokes (merged strokes split at
   the matched point; attempts that cannot be mapped are left out).
2. Align each attempt to the reference frame with the same fit stage 0 used for it.
3. Resample each stroke to 32 points by arc length and average point by point. Use the median per coordinate
   when there are 8 or more, so one odd attempt does not bend the mean.
4. Keep the per-point spread. It is the map of where this learner is unsteady, and it feeds §6.

Forms without stroke data (most of Cyrillic, Hebrew, Devanagari today) get steps 1 and 2 of §5.2 only, until they
have reference strokes. That is still most of the benefit.

### 5.4 What the guide does with it

- The grey model on trace and copy cards shows the learner's form of the letter, at their slant.
- A note names what was learned, once, and asks: "You write т like this. Keep it?" Yes fixes the form; No
  returns to the style's form and stops the inference for that letter. A stated choice always beats an inferred
  one.
- Coaching compares the attempt with *their* centre: "this one leans more than your usual", and with the style
  band only when their centre has left it.
- The Alphabets page can show "my hand": each letter as they write it.

## 6. Consistency, not likeness

### 6.1 The scores

For each feature x (size, aspect, baseline, slant) the score of an attempt becomes

```
score = exp( −((x − c) / s)² )        c = clamp(personal centre, style band)
                                      s = the style's sigma (never the learner's own spread)
```

and, over the last 20 evidence attempts, **steadiness** = the learner's spread compared with the style's sigma,
shown as a trend ("your letter height is getting steadier"). For words the same four features are scored inside
the word, plus gap evenness, with no history needed. Shape consistency is the mean distance of the attempt from
the form's mean shape, weighted down where the reference itself is tolerant.

`fluency`, `smoothness` and `width` stay as they are: they already measure the movement, not likeness to a font.

### 6.2 Why the band and the fixed sigma

Consistency alone rewards being consistently wrong. Three limits prevent that:

- **The band.** Each style declares an acceptable interval per feature (slant −5° to +30° for a school cursive,
  ±8° for a print hand). The personal centre is clamped to it. A learner whose letters all sit below the line is
  coached toward the line, steadily, and not praised for sitting below it every time.
- **Fixed tolerance.** The width of "close enough" is the style's sigma. A messy writer does not earn a wider
  tolerance, and a tidy one is not held to a tighter one.
- **Legible first.** Quality of any kind is computed only for legible attempts, as now.

### 6.3 Shape and the confusable margin

The mean shape of a form may differ from the reference. It may not move toward another letter. When the mean is
updated, compute its lead over each confusable of the form. If the lead falls below 80% of the reference's own
lead, the mean is frozen at its last good value and the learner is told which two letters are growing alike
("your и and ш are close: count the strokes"). This is the third guard.

## 7. Mistakes never become style: the guards together

| Guard | Stops |
|---|---|
| L1: verdicts ignore the profile | Any feedback loop through the gate. Removes today's prototype path |
| Evidence only from clear, untraced, undisputed passes | Narrow passes, copies of the model, wrongly accepted attempts |
| Forms come from content with sources | A habit becoming an accepted shape |
| Centre clamped to the style band, tolerance fixed | Consistent drift in size, slant, baseline |
| Confusable lead of the mean shape | Two letters merging |
| The blended guide must pass the gate | Showing the learner an illegible model |
| Named notes with Yes / No, reset per script | Silent wrong inference; no way back |
| Rebuild from stored attempts on a new grader version | Old mistakes of the grader living on in the profile |

One more case: an attempt the gate **wrongly accepted**. It can enter the evidence. The clear-margin rule makes
that rare, the median in the mean shape absorbs single ones, and a learner's "that was wrong" removes it. It
cannot widen the gate, because of L1.

## 8. Storage on the device

IndexedDB through the existing repository. `navigator.storage.persist()` is already recommended in
`stylus-and-grading.md`.

| Store | Key | Content | Size |
|---|---|---|---|
| `personalHand` | script | version, grader version, feature centres and spreads with counts, hand counts | < 2 KB |
| `personalForms` | script + letter | counts per form, stated choice, frozen flag | ~100 B per letter |
| `personalShapes` | form id | mean shape (strokes × 32 points, int16), per-point spread, ids of the attempts used | ~0.5 KB per form |
| attempts (exists) | attempt id | raw ink with time and pressure | ~5 KB per letter (`stylus-and-grading.md` §6) |

A script with 60 letters and two forms each stays under 100 KB of personal data. Evidence attempts are not copied;
the shapes store points at the attempts already kept. If old attempts are pruned, the 12 evidence attempts per
used form are pinned (60 letters × 12 × 5 KB ≈ 3.6 MB per script at most).

Changes to what exists: the `localHandBank` preference (a JSON list of 250 samples rewritten after every legible
attempt) is replaced by these stores, and migrated by dropping it: its samples have no time, no size and no
verdict, so nothing can be rebuilt from them.

"Erase all my data" removes all of it. A new control resets the personal hand of one script and keeps progress.

## 9. Opt-in export of handwriting samples to a file

Purpose: give the project real attempts to test and improve the grader. `open-models.md` shows there is no public
data to do that with.

### 9.1 What today's export lacks

`escriba-anonymous-strokes-cc0.ndjson` holds `script`, `targetGlyph` and strokes scaled to the unit square. For
improving a grader that is the wrong subset:

- **Only accepted attempts** are in it. The cases that matter most, correct letters the grader rejected, can
  never appear.
- No verdict, no scores, no grader version: nothing to compare a new grader with.
- No position in the box and no size: baseline and proportion cannot be studied.
- No time: fluency features cannot be recomputed.
- Called "anonymous" without saying what that means. Handwriting is recognisable to people who know the writer,
  and writer identification from pen data is an established field (memory). The honest word is "without your
  name".

### 9.2 Format (`escriba-samples` v2, NDJSON)

First line, a header:

```json
{"format":"escriba-samples","version":2,"licence":"CC0-1.0","app":"<version>","grader":"<version>",
 "consent":"<id of the consent text shown>","writer":"<random, new for each export>",
 "device":{"pointer":"pen","pressure":true,"sampleRateHz":120},"hand":"right","timing":true}
```

Then one line per attempt:

```json
{"script":"cyrl","target":"т","kind":"glyph","style":"cyrl-school","form":"cyrl:т/cursive",
 "assistance":"recall","frame":{"box":[0,0,1,1],"baseline":0.72,"unit":0.38},
 "strokes":[[[x,y,t,p],…],…],
 "verdict":{"legible":false,"match":0.61,"feedback":["grading.shape"]},
 "learner":"was-right"}
```

- Coordinates are in the lesson frame, with the box as the unit, so size and baseline survive.
- `t` is milliseconds since the first pen-down of the attempt. `p` is present only where the device reports real
  pressure.
- `learner` is `was-right`, `was-wrong` or absent: the learner's own mark on the verdict. Disputed verdicts are
  the most valuable lines in the file.
- **Not in the file:** names, account or device identifiers, user agent, locale, dates and clock times, the
  profile, progress, free-writing cards and any card whose text the learner typed. Targets are always the app's
  own prompts, so the content of the writing says nothing about the writer.
- `writer` is random and new for each export, so files cannot be linked to each other or to the device. It lets
  a training split keep one writer's samples on one side. A learner who wants their exports linked can tick a
  box for a stable random id.
- `hand` (left or right) is asked on the export page, optional.
- Timing is a choice: movement over time makes a writer more recognisable and is also what fluency grading
  needs. The export page has a switch "include how fast I wrote", on by default, explained in one line. With it
  off, `t` is left out and the header says `"timing":false`.

### 9.3 Consent and the flow

1. Settings → "Share handwriting samples with the project". Nothing has been collected for export before this;
   the page builds the file from attempts already stored on the device.
2. The page says, in plain words and in the learner's language:
   - what goes into the file and what does not (the list above);
   - that the file is saved on this device and **the app sends nothing**: sharing means the learner attaches the
     file to an e-mail or an issue themselves;
   - that handwriting can be recognised by people who know it, so "without your name" does not mean
     "impossible to recognise";
   - that the samples are given under CC0, anyone may use them for any purpose, and once a file has been
     published it cannot be taken back;
   - that learners under the age of digital consent in their country should ask a parent or guardian.
3. A preview: the count per script, a sheet of the samples drawn small, and a way to remove any of them or a
   whole script. Rejected and disputed attempts are included by default and labelled.
4. A checkbox with the sentence "I give these samples to the public domain (CC0)", unticked. The save button is
   disabled until it is ticked.
5. The file is saved. The app records only that an export happened and which consent text was shown.

No endpoint, no background upload, no reminder to share. The requirement "No data leaves the device by default"
(`learner-profile`) is unchanged.

### 9.4 On the project's side

Receiving files makes the maintainers responsible for them. Before the first file is accepted the repository
needs: a short page saying where to send files and what happens to them; a check that rejects files with an
unknown format, header or consent id; deletion on request for files not yet published; and no publication of a
writer's samples together with the channel they arrived through (an e-mail address, a forge account). CC0
settles copyright. It does not settle data-protection duties, which depend on where the maintainers and the
writers are. This paragraph is an engineer's reading and needs a legal check before samples from other people are
published.

## 10. Open questions

- The real within-writer spreads of slant, size and baseline for learners (decides every number in §4.3).
- Which forms to publish first. Cyrillic school cursive has the largest measured gap (78% rejected) and
  `stylus-and-grading.md` found no OFL school-cursive font, so its forms need authored reference strokes.
- Whether pair comparisons ("which is better?") are worth a card. They fit the evidence (`open-models.md` §4)
  and cost the learner time.
- Whether a blended guide (§5.2 step 3) helps or only flatters. It should ship behind a switch and be compared
  with step 2 alone.

## Sources

- Code read in full: `lib/grading/style_profile.dart`, `preference.dart`, `quality.dart`,
  `local_hand_adapter.dart`, `neural_recognizer.dart`; in part: `stage0.dart` (class and method docs),
  `handwriting_grader.dart` (grade path), `neural_recognizer_web.dart`, `tool/ml/train_export_onnx.lua`
  (generator and script table), `lib/app/services.dart` and `practice_controller.dart` (personal-hand wiring).
  `word_grader.dart` was not read beyond its call into the recogniser.
- Documents read in full: `docs/research/stylus-and-grading.md`, `fluid-learning-ml-and-tts.md`; in part:
  `error-highlighting.md` (§3 tables and causes).
- C. L. Zitnick, "Handwriting Beautification Using Token Means", ACM Trans. Graph. 32(4), 2013: found by search;
  only the opening of the abstract was seen ("the average of multiple instances of the same written word or shape
  is better than most of the individual instances").
- S. D. Connell, A. K. Jain, "Writer adaptation for online handwriting recognition", IEEE TPAMI 24(3), 2002:
  found by search; abstract fragments only (writer-independent style models, "lexemes", used to identify the
  styles present in one writer's data). It supports the idea in §4.2 of finding a writer's styles among known
  ones; it gives no sample counts that I saw.
- HaLO dataset card (read): pairwise judgments agree better than absolute ratings.
