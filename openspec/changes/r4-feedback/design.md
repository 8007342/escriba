# Design

The findings and every number are in `docs/research/feedback-after-grading.md` (sections in brackets). Built after `r4-marks`: that change owns the reading of dots in `lib/grading/`, and may change which attempts are refused. Run task 1 on its result before anything else.

## D1 The verdict is out of reach

As in `r2-feedback` D1. `Assessment.legible`, `readable`, `scores`, `feedbackKeys` and what is recorded keep their values. `tool/feedback/verdicts_test.dart` writes every verdict of the harness before and after; the two files must be the same.

## D2 A cause is proven by repair [2.3, 2.4]

The grader cannot say why a fit is bad: it fits the whole ink into the model's outline and measures what is left over. A dot that is too high makes the outline shorter, the body lands beside the model, and the scores say "extra lines" or "a part is missing", which is false. So a cause is never read off the scores. It is proven:

1. **Measure** one deviation of the ink from the model, with a limit under which it is not worth a word.
2. **Undo** exactly that deviation on a copy of the ink.
3. **Grade the copy** with the same masks, look-alikes and rivals.
4. The deviation is the cause when the copy passes.

Step 1 alone finds things that are off but are not why it failed. Steps 2 to 4 alone accept any change that happens to help: tried without a measurement, "too high" was right in 1 of 7 cases in Hebrew and a lean in under 60 %. Both together named a displaced dot rightly in 79 of 88 cases in Arabic (90 %) and 9 of 9 in Cyrillic, and found all 79 of the Arabic refusals that had one.

New file `lib/grading/cause.dart`, pure Dart:

```dart
enum CauseId { marksHigh, marksLow, narrow, wide, leansRight, leansLeft, tooHigh, tooLow }

class Cause {
  final CauseId id;
  final double by;          // the measured deviation, in letter sizes
  final double gain;        // match of the repaired copy minus the match as written
  final String? rival;      // tooHigh, tooLow: the look-alike that won up or down there
  final List<List<P2>> ink; // the strokes it is about (the marks; else all)
  final List<List<P2>> goal;// the same strokes where they belong
}

/// Every cause of [a] that is proven, the most important first. [grade] runs
/// the same check on other ink. Gives up when [look] is over.
Future<List<Cause>> findCauses(Assessment a, NoteContext c, Assessment Function(List<List<P2>>) grade, {Look? look});
```

| Cause | Measured from | Limit to start with | Repair |
|---|---|---|---|
| marks high, marks low | the centre of the learner's small strokes against the middle of the body, in body sizes, less the same of the model (`ReferenceMask.dotComponents`, placed as `_dotDetail` does) | 0.10 | move the small strokes back by that much |
| narrow, wide | height over width of the **body**, against the model's body, as a logarithm | 0.25 | stretch across the body's middle |
| leans right, left | `leanAgainst` (already in `quality.dart`) | `NoteLimits.lean` | shear back about the foot |
| too high, too low | `Form.of`: both edges moved the same way; only when the target's own fit passes and a look-alike won by its place (`Stage0Verifier` keeps the best rival's glyph and whether the target led without `placementWeight`: one additive field) | `Form.lineOff >= 1` | move by `-Form.down` |

Rules:
- Only on a refusal that is not "too little ink", not judged by eye, and not a word judged as a line (D8).
- The number of marks must be right. A wrong number is `dotMissing` or `dotExtra`, which exist.
- The body is every stroke that is not a mark by `CompletionEstimator.isDotStroke` with the target's own limit. Measuring the width on the whole ink, marks included, was right in under half of its cases in Arabic: a displaced dot changes the outline. Hence "of the body".
- At most eight copies are graded for one attempt. One took under 10 ms on the desk machine with some thirty rivals (26 000 grades of four scripts in four minutes, fonts and rendering included). Measure it on the iPad (task 7).
- The search starts after the verdict is on screen and runs under the `Look` of `r3-reading`: given up when the pen comes down. Until it ends the note is the one `chooseNote` gives today; it is replaced once (D6).
- A cause whose repair does not reach a pass is not named, however large the deviation.
- `findCauses` stores nothing in the assessment that is saved.

What is not a cause here, and why: a missing part and a stroke too many keep their `r2-feedback` notes and margins. The nearest look-alike without its margin was the letter really written in 12 of 117 cases in Arabic and 18 of 95 in Hebrew: the margins of `NoteLimits.lookLead` stay as they are.

## D3 Which fault is spoken of [3]

Ranks, the lower the earlier:

| Rank | What | Notes |
|---|---|---|
| 0 | nothing to judge | `tapOnly`, `scribble`, new `unreadInk`, unfinished with what is missing |
| 1 | another letter or word | `letterMissing`, `readsAs`, `dotMissing`, `dotExtra`, `dotsMisplaced`, `strokeCount` and `oneStrokeTooMany` in cells, `tooHigh` and `tooLow` with a rival |
| 2 | missing or too many | `missingPart`, `extraPart`, `headlineMissing` |
| 3 | a part out of place | `marksHigh`, `marksLow`, `outOfPlace` |
| 4 | the shape as a whole | `narrow`, `wide`, `leansRight`, `leansLeft`, `letterUnclear`, `stretch` |
| 5 | the movement | `strokeDirection`, `strokeOrder` |
| 6 | cannot tell | `different` |

What differs by script is which faults exist and in which rank they fall, not the order of the ranks (research 3.2). The one rule that moves a fault: where a script tells two letters apart by size or by place (ו ן, ר ך, つ っ, o and a degree sign), size and place are rank 1 for those letters, and rank 4 or no fault at all elsewhere. The grader already knows those pairs: they are the ones a rival wins by `placementWeight`.

Choosing, in `chooseNote`:
1. Candidates: the red notes of today that speak, and the proven causes.
2. **Stay**: if the last note of this item is among the candidates (same id, same letter), it is chosen, unless a candidate of a lower rank than it exists.
3. Else the lowest rank; within a rank the largest `gain`, and for the notes of today their present order.
4. A word: as today the letter with the most important kind of fault, and now by D3's ranks instead of the order of the enum.

## D4 Steps [1.2, 1.4]

`NoteMemory` keeps, for each item, beside the last note: how many refusals in a row (`refusals`), how many of them named the note it names now (`sameCause`), and whether any of them named a cause at all.

On a refusal whose last note's fault is gone (`_gone`, which today is asked only on a pass), the verdict carries a **lead**: the green sentence of `fixed.*` for that fault, and its green marks on the ink. Then the red sentence. `SentenceOnRules` already lays a lead before a sentence; the lead is at most 30 characters, and is dropped before the red sentence is shrunk.

This takes back one rule of `r2-feedback` ("green never beside a red note"). That rule was against consolation; this is progress on the thing just taught, which the learner must hear or the step was for nothing.

## D5 Repeated refusals [1.5, 5]

| Refusals in a row | What changes |
|---|---|
| 1 | the note and its marks |
| 2, same cause | the second wording of the note (`again.*`), the model laid on the ink without a tap, and the arrow drawn once from the ink to its place |
| 2, another cause | the first wording of the new note; with the green lead if the old fault is gone |
| 3 and 4 | as 2, and the remark of the script that belongs to the cause, if there is one (D9) |
| 3, and no note ever named a cause | `cannotTell`: "I cannot tell what is off. Write over the model once." and the model in the box |
| 5 | the model appears in the box to write over (the hint sequence at its full step), the stroke demo plays once, and the note is `traceOnce` |
| 6 to 9 | the note of the cause, in its second wording; the model stays in the box |
| 10 | `letGo`; the card's "next" is offered at once; no further refusal is shown for the item in this visit |

- The count is of refusals in a row of one item in one visit of its card. A pass, or leaving the card, ends it. Attempts that were only reopened within the grace window do not count, as today.
- Writing over the model is help like any other: the credit follows `creditFor` with the hint step reached, so a pass at the fifth is not a pass from memory. Nothing new is recorded.
- The model is a crutch for one attempt. Copying taught more than tracing in the one study that compared them (research 1.5), so after a pass over the model the item comes back as the planner brings back any helped item, to be copied.
- The ladder climbs by refusals and never because the learner asks or waits: hints that always end in the answer teach waiting (research 1.5).
- At ten the item is treated by the planner exactly as a refused attempt is today. No new rule of learning.
- On Scribbles the same ladder applies to the gap of the sentence; "next" is the scribble's own way on.

## D6 The note through a rewrite [1.6, 4]

Today a pen-down or an erase after a verdict sets `_feedback = null`: the sentence, the marks and the model are gone until the next check, and then all come back at once. New:

- `AttemptFeedbackView` gets `kept`: the feedback of the check before, shown while the attempt is open again. A kept view has no tick or cross, no praise, no pace and no reward; its sentence and marks are drawn at half strength.
- Marks on strokes that are no longer there are dropped at once: every mark knows the strokes it lies on (`NoteMark.strokes`, indices into the ink that was graded; a ghost and the model lie on none). A ghost stays: it is what is still to be written.
- The next check replaces the kept view once. If the new note has the same id, letter and place (its main mark within a quarter of a letter), the widgets keep their keys and only their strength changes. Nothing fades out and in again.
- While the pen is down or hovers (`CompletionDetector.held`), nothing of the note changes. A cause found meanwhile waits for the pen to lift, or is thrown away with its attempt.
- While the rewritten ink looks unfinished (`Completeness.incomplete`), a commit that comes from the stall shows no new red note: the kept view stays. The check tick always shows a verdict.
- The waits are the detector's own (at least 1.2 s after an erase). No new timer.
- Both controllers do the same, so the keeping and the dropping of marks live in `lib/app/teacher_feedback.dart` and each controller calls it from its `ReopenAction` and `RetryAction`.

What is rubbed out and how is `r4-ink`'s. This change only needs to know which strokes are gone.

## D7 Words of the notes

In `lib/app/note_texts.dart`, every text at most 72 characters, no em dash. `{n}` picks "dot" or "dots", `{other}` the look-alike.

| Key | Text |
|---|---|
| `marksHigh.below` | The {n} sit too high. Put them lower, clear of the letter. |
| `marksHigh.below.one` | The dot sits too high. Put it lower, clear of the letter. |
| `marksLow.below.one` | The dot sits too low. Bring it up, closer to the letter. |
| `marksHigh.above.one` | The dot sits too high. Bring it down, closer to the letter. |
| `marksLow.above.one` | The dot sits too low. Lift it clear of the letter. |
| `marksHigh`, `marksLow` (other marks) | The small mark sits too high. Move it to the dashed ring. / too low |
| `tooHigh.red` | Up here it reads as {other}. Bring it down to the line. |
| `tooLow.red` | Down here it reads as {other}. Lift it up to the line. |
| `narrow.red` | It is too narrow to read. Make it as wide as the model. |
| `wide.red` | It is too wide to read. Make it as narrow as the model. |
| `leansRight.red` | It leans too far to the right. Stand it up. |
| `leansLeft.red` | It leans too far to the left. Stand it up. |
| `unfinished.dots` | It looks unfinished. Add the {n}. |
| `unfinished.headline` | It looks unfinished. Add the line on top. |
| `unfinished.strokes` | It looks unfinished. One stroke is still to come. |
| `unreadInk` | The faint ink is outside the box. Write inside it. |
| `cannotTell` | I cannot tell what is off. Write over the model once. |
| `traceOnce` | Let us do this one together. Write over the model once. |
| `letGo` | Enough of this one for now. It will come back. |
| `again.dotMissing` | Still a dot short. It goes in the red ring. |
| `again.dotExtra` | Still a dot too many. Leave out the ringed one. |
| `again.marksHigh` | The {n} are still too high. Follow the arrow. |
| `again.marksLow` | The {n} are still too low. Follow the arrow. |
| `again.readsAs` | It still reads as {other}. Look at the green model. |
| `again.tooHigh` | Still too high: it reads as {other}. Down to the line. |
| `again.tooLow` | Still too low: it reads as {other}. Up to the line. |
| `again.missingPart` | The dashed part is still missing. Add it. |
| `again.extraPart` | The ringed line is still there. Leave it out. |
| `again.narrow`, `again.wide` | Still too narrow. Match the width of the green model. / too wide |
| `again.letterUnclear` | The {letter} is still not clear. Write it over the model. |
| `again.different` | Still not right. Look where your ink leaves the green model. |
| `fixed.marks` | The dot is in its place now. |

A note without an `again.*` text keeps its first wording.

## D8 Words

- **Letters that stand apart and cells**: each failing letter is a refused letter with its own ink and frame, so D2 runs on it as it is. The note names the letter, as today.
- **Joined writing** (Arabic, Devanagari, cursive hands): the word is compared with its dots apart from its letters already (`WordReference`), so a dot out of place does not spoil the body, and `dotsMisplaced` exists. No repair there in this change.
- **New, for a refused word only, and only if task 9 proves it**: the whole word too high or too low for the line when `WordComparison.offset.y` says so and the word passes when moved back. The words are those of `tooHigh` and `tooLow` in yellow, in red.
- **Not in this change**: the space between letters and between words ("leave some space"). Nothing measures it today (`LetterSplit` knows each letter's box, and throws the gaps away), and no fault of spacing is ever the reason for a refusal. It would be a yellow note on a pass. It is task 18, which may be left out.

## D9 Remarks [6]

`lib/app/remarks.dart`: one table.

```dart
class Remark {
  final String id;        // 'arab.dots'
  final String script;    // grading key, or a track for the marks of one language
  final String text;      // at most 72 characters
  final RemarkIcon icon;
  final String source;    // where it was checked; empty: never shown
  final bool Function(RemarkOn) first; // shown when first met
  final Set<Object> after;             // NoteId and CauseId it belongs to
}
```

- The catalogue of section 6 of the research is the content: 62 remarks for nine scripts, 24 of them still to check.
- Shown on the ask line where the movement hint of Arabic is now (`PromptCardView.movementHint` becomes one of them; `arabicMovementHint` keeps deciding the Arabic ones that depend on the word), and under the teacher's note from the third refusal for a cause it belongs to.
- Remembered in `Profile.settings['remarks']`: the ids seen, so that "first met" is once for a learner and not once for a session.
- Drawn by `remark_line.dart`: the icon at the head, 1.4 lines tall, the text in the hand font in `HintIconPainter.ink` blue, on the rules. No highlighter under it. The icons are ballpoint drawings on a square of 40 like `KindIconPainter`, in `remark_icons.dart`: the 33 listed at the end of section 6 of the research (`DrawnIcon.bulb` exists).
- The stars: three four-pointed stars drawn once around the icon in 600 ms the first time a remark is shown, then still. With reduced motion they are simply there. No frame is drawn after that.
- Never on a card that shows a woah, and never while a red note that the learner has not yet acted on is younger than its own line: the note first, the remark under it.

## D10 Measuring

Everything in `tool/feedback/measure_test.dart`, which plants one fault in ink that is otherwise right and asks whether the note names it. New planted faults:

- `marks moved` up and down by 0.12, 0.2, 0.3 and 0.45 of the letter, and sideways by 0.3 (as a control: no note may blame the height for it);
- `width` and `lean` exist; `height on the line` exists;
- a **second fault** beside each of them (a part left out, a line too many, another letter), to ask the question of rank: is the note about the one of the lower rank?
- right ink with nothing planted, to count how often a cause fires on it.

Bars, for each script by itself: a red note that names a cause 90 %; on right ink at most 1 % of attempts; the second wording has the bar of the first. A note under its bar for a script goes into `NoteLimits.silentIn[script]`. Tune on seeds 1 to 9, test on seed 10, as before.

What the harness cannot show is said in the research (7): almost all of it is simulated ink, one fault at a time. So before the notes of D2 are switched on for a script, **replay real ink**: the pen bench of `r3-reading` keeps refused attempts with their ink; run `findCauses` over every saved refusal, lay the note beside the picture of the ink, and look at each. The owner's Arabic ink is the first set. A note that looks wrong on five of fifty is silent for that script, whatever the harness says.

## Choices made here

- Two lines can show under a refused attempt (lead and sentence, or sentence and remark), never three: at the third refusal the lead is dropped for the remark.
- The model is laid on the ink without a tap from the second refusal. It is the strongest hint there is of where the ink leaves the model, and the learner who saw it once can still switch it off.
- `headlineMissing`, `strokeShort`, `outOfPlace` and `closeTo` stay silent: nothing here measures them better.
- Greek has remarks but no measurements of its own in the harness (its letters did not load there): every note of D2 is silent in Greek until it is measured.

## For the owner

1. **The refusal itself.** A ب with its dot a tenth too high can be read by anybody. This change explains the refusal; it does not take it back. Taking it back means fitting the body of a letter apart from its marks, as the word grader already does, and that changes verdicts: it belongs to `r4-marks` or a change after it. If it is done, `marksHigh` and `marksLow` become yellow notes on a pass, with the same words and marks, and the red ones stay for the cases that still fail. Recommended.
2. **Letting go at ten.** Is ten right, and should the card then count as refused (as designed) or as "readable, not pretty" when the second look can read it?
3. **Writing over the model at five** lowers the level of the card for that attempt. The alternative is to only offer it with a button.
4. **Green beside red** (D4) takes back a rule of round two.
5. **The remarks** about scripts that the owner does not read need a reader who does. Until then their `source` is the page they were checked against, and the ones marked "check" in the research stay off.
6. **Real ink.** The bars were met on simulated hands. Nothing tells how often real learners put a dot too near, and only the owner's saved ink can.
