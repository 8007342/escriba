# Design: The box breathes

Brief: `plan/notebook-flow.md`, "Hint timing". Numbers: `docs/research/flow-and-rewards/README.md` §2 (called R below); they are starting values to tune on the iPad and live in one class, `HintTimingConfig`. Mockups: `docs/ux/nf/practice-copy-ipad-landscape.svg` (the six steps along its lower edge).

## D1. The steps

Every card starts with a blank box, a brand-new letter too. What the card asks is in the spot (`nf-practice-page`); the box only ever adds help.

| # | `HintStep` | In the box | Eye icon |
|---|---|---|---|
| 1 | `blank` | guidelines only | closed eye |
| 2 | `flash` | the grey model appears and goes | closed eye |
| 3 | `blankAgain` | guidelines only | closed eye |
| 4 | `fadeIn` | the grey model appears along the writing direction | open eye |
| 5 | `full` | the whole grey model | open eye |
| 6 | `strokes` | stroke order in red pen over the grey model | pencil |

The grey model is the trace glyph of today: the model font at 20% black (`0x33000000`).

## D2. Waits

`P` is `HandReader.patience` (2.2 to 7 s; 3 s before anything is known). All in seconds; each result is clamped to its range.

```
S      new 0.45 · learning 0.8 · acquired 1.0 · mastered 1.2 · fluent 1.3
C      1 + 0.04·clamp(strokes − 2, 0, 10) + 0.12·min(5, characters − 1)
known  share of the last 5 unaided tries that were legible, averaged over the
       item's characters (0.5 for a character never tried)
K      0.8 + 0.4·known
n      the item's `fullShown` (D7), 0 to 3

1 blank       P·S·C·K                                        0.8 to 6
2 flash       0.35 + 0.03·strokes + 0.10·(characters − 1)    0.35 to 0.9
3 blankAgain  0.6 × step 1                                   0.6 to 4
4 fadeIn      0.25·characters + 0.05·strokes                 0.6 to 3
5 full        1.2·2^n   (new item: 0.8·2^n)                  0.8 to 6
```

`hintWaits(HintInputs)` is a pure function; R's table of six cases is its test (new letter with 1 stroke: 1.4, 0.4, 0.8, 0.6, 0.8; 8-letter word, acquired, n = 3: 6.0, 0.9, 3.6, 2.7, 6.0).

**Backoff of stroke order.** Step 5 is what stands between the model and the strokes. It doubles each time the item's full model had to be shown (`fullShown` + 1, at most 3) and halves each time the item is then missed (`fullShown` − 1): 1.2, 2.4, 4.8, 6.0 s. An item that keeps being shown waits longer for its strokes; one that is truly lost gets them sooner again.

## D3. Transitions

| Change | Duration, curve |
|---|---|
| flash: in, hold, out | 150 ms easeOut, the rest, 150 ms easeIn; opacity 0 → 0.20 → 0 |
| fadeIn | a soft edge sweeps the box in the writing direction over the step's length, linear. The edge is 0.35 em wide. Left to right for left-to-right scripts, right to left for Arabic and Hebrew. A single square-cell character: from its top left to its bottom right. A square-cell word: character by character in reading order, each from its top left |
| full → strokes | the red demo starts at once (`StrokeOrderDemo`, its own timing); numbers restart per character (`nf-strokes`) |
| writing complete | grey model and what is left of the red: opacity to 0 in 180 ms, easeOut |
| eye icon | 120 ms cross-fade (`nf-practice-page`) |

`HintSequence` drives one `Timer` at a time for the waits (and one for the pen's rest) and exposes `model`, `sweep` and `red` (0 to 1), read from the clock. It schedules no frame: a layer asks for frames while `moving`. It runs only while a `BreathLayer` is mounted (`attach`, `detach`), so a page that is not there leaves no timer. After the last step nothing is scheduled. `BreathLayer` and `WipeLayer` take a sequence and a `SlotGeometry`, not the view model, so another page (Scribbles) can use its own sequence, under a rotation too.

## D4. The pen, the tap and the race

- **Pen down stops the clock** in the waiting steps (1, 2, 3, 5). A flash in progress goes out at once (150 ms). If the pen then rests for longer than step 1's wait with the item unfinished (`penRest()`, from the completion detector's idle time), the sequence goes on from where it stopped.
- **The sweep of step 4 does not stop.** Once begun it runs to its end while the learner writes: that is the race.
- **A tap on the eye** shows the next thing at once: from a closed eye to `fadeIn` (the flash is only a teaser and is skipped), from an open eye to `strokes`, on the pencil the strokes play again. Without stroke data the open eye is the last state and is drawn disabled.
- **Nobody is judged while waiting for help.** While the estimate says "incomplete" and a rest will bring help by itself, the automatic check does not run out. When that help appears (the first step after the rest, or a tap on the eye), the check's own wait starts again from its beginning. It starts again once for each rest, not for the steps after it, so wrong writing left alone is judged after at most: the rest (step 1's wait) + the check's wait. From step 4 the help is the whole model, at the end of the sweep if that is later. With reduced motion the time of steps 2 and 3 comes on top. Unchanged: "complete" and "plausible" estimates, a tap on the check, cards that show nothing by themselves (`byItself` false), the automatic check switched off, and a box with nothing more to show (`HintSequence.penRest()` false, `CompletionDetector.awaitHelp()`, `helpShown()`).
- Ink over a recorded verdict leaves the verdict standing and brings no help back.
- A finished item whose check is pending is not resting: no help comes over it.
- **Writing on after the check** brings the grey model back (180 ms) and not the strokes, which come after a rest or a tap.
- After the check the eye belongs to "compare with the model" (`nf-practice-page`).
- Leaving the card (`setCardShown(false)`) pauses the sequence; coming back restarts the step it was in.

## D5. Credit by help used

What counts is `reached`: the most help that was on the page **before the pen needed it**.

- It is judged when the pen comes down: help shown after the last pen-down was not used. `flash`, `full` and `strokes` count when the pen comes down while, or after, they show. After the eraser everything seen so far counts.
- A model that became whole while the learner was racing it counts as `fadeIn` at most, until the pen has rested for a whole step 1.
- `fadeIn` counts only when the sweep's edge has passed a place before the pen first comes down there: at each pen-down the sequence compares `sweep` with the pen's position along the writing direction (0 to 1 across the box). A learner who stays ahead of the edge for every stroke has not been helped by it, and `reached` stays at `flash` or `blank`.

```dart
// lib/app/help_credit.dart
class HelpCredit { final Assistance level; final bool hinted; final bool strains; final bool scheduled; }
HelpCredit creditFor(Assistance cardLevel, HintStep reached, {required bool known});
```

| `reached` | Implied level | `hinted` | Evidence weight (existing per level, R §2) | Review schedule (`scheduled`) |
|---|---|---|---|---|
| `blank` | recall | no | 1.0 | as today |
| `flash` | recall | yes | 0.8 | as today, rated at most Hard |
| `fadeIn` | cover-write-compare | – | 0.5 | none; the planner asks again after 4 cards |
| `full` | copy | – | 0.25 | none; again after 4 cards |
| `strokes` | trace | – | 0.1 | none; again after 4 cards |

- The credited level is the lower of the card's own level and the implied one (order: demo, trace, copy, cover-write-compare, recall). So a copy card is never credited above copy, and a recall card written after the full model is a copy.
- `strains` is true only when `reached` is `full` or `strokes` on an item that is acquired or better (`known`). Only then does the controller call `planner.noteHint()`; a new letter that needed its model does not tell the Director that the learner struggles.
- The learner sees all five as correct. No text names the level of help.
- What the planner does with `hinted` and `scheduled` is `nf-pace-and-hands` ("Helped answers").

## D6. Wiping

**Red strokes, while writing.** Once the pen is down on a box that shows red strokes, the red layer is erased around the pen and stays erased:

- The erased shape at each pen sample is an ellipse centred 0.08 em ahead of the nib in the writing direction: half-length 0.24 em along the writing direction, half-height 0.14 em across it, with a soft edge of 0.06 em. For square cells the ellipse is a circle of radius 0.14 em. (First drawn at 0.2, 0.9, 0.45 and 0.5 em: in pictures the first stroke then took all the red of a letter or a short word, and with it the order of every later stroke.)
- Samples are thinned to one per 0.05 em of travel. The union is kept as one path through the centres, squeezed along the writing direction and drawn with a round pen; the layer is painted as the red demo under a `dstOut` pass of that path in four rings, which give the soft edge without a blur. Once the demo has played it is kept as one picture. So a wipe costs the pen the same however much was wiped.
- The strokes asked for again (a tap on the pencil) are whole again.
- It repaints only when a pen sample arrives (a frame the ink already costs). No timer, no ticker.
- The numbers and arrowheads of the demo are part of the red layer and are wiped with it.
- The learner's ink is never touched. The stroke of the wide pen is drawn exactly as today.

**Grey model, when the writing is complete.** At the commit (the completion detector, the check icon, or moving on) the grey model and any red left fade out in 180 ms. The verdict then shows the learner's ink and the correction only: the error marks, and on a not-legible attempt the model placed on the ink in green as today. The eye can bring that model back on a legible attempt. `nf-ink-and-bling` starts its effect when this fade has ended (`HintSequence.finish()` completes a future).

## D7. Data

| What | Where | Shape |
|---|---|---|
| `fullShown` | the item's state (`ItemState`, stored per item and hand as today) | int 0 to 3, absent = 0. +1 when a card of the item reaches `full`; −1 when a card of the item is not legible |
| `help` | the attempt's `meta` | the name of `reached` ("blank" … "strokes") |
| numbers of D2, D3, D6 | `HintTimingConfig` (const, in `lib/learning/hint_timing.dart`) | not stored |

## D8. Box size and the reading margin

- A card with more than one character gets a box 10% larger (`k = 1.10` in `CardLayout`, `nf-practice-page` D1).
- Ink is read up to 10% of the box's height outside the box on every side (`CardLayout.reading`). `readInk(strokes, frame)` in `lib/app/reading_margin.dart` keeps a stroke when at least half of its length lies inside that area and drops it otherwise (all are kept when none lies inside: the grader then says where to write); the completion detector and the grader both get the kept strokes. A dropped stroke stays visible and is drawn at 35% opacity after the check, so the learner sees it was not read.
- The paper's rules are cleared over the same area (`nf-practice-page` D8), so "where the paper is clean, ink counts".
- The grading frame does not change ("Grading independent of the cell size" stands).

## D9. HandReader and the Director

1. **The usual start.** `HandReader` learned the learner's start time from cards with the model in sight; now no card starts that way. It is fed the time from the card's appearance to the first pen-down when (a) the card is a copy card (the spot shows the answer, so the start is not a search of memory), whatever the step; or (b) the card is a memory card and the pen came down during step 1. A start after the flash is never fed: it would teach the reader the hint clock instead of the hand. The floor of 2.2 s on `patience` stays, so short starts cannot shrink step 1 without end.
2. **Recall evidence.** `LetterEvidence.recalled` counts only cards with `reached` at `blank` or `flash`; `shown` counts `fadeIn` and beyond.
3. **Strain.** D5: `noteHint()` only when `strains`.

## D10. Files

**Also touched:** `lib/ink/ink_controller.dart` (`unread`) and `DryInkCache` in `lib/ink/render/ink_painters.dart` (faint strokes).

**Owned:** `lib/learning/hint_timing.dart`, `lib/app/hint_sequence.dart`, `lib/app/help_credit.dart`, `lib/app/reading_margin.dart`, `lib/notebook/pages/card/breath_layer.dart`, `lib/notebook/pages/card/wipe_layer.dart`, `test/learning/hint_timing_test.dart`, `test/app/hint_sequence_test.dart`, `test/app/ink_wipe_test.dart`.

**Touched at a seam (lines put there in wave 0):** `lib/app/practice_controller.dart` — `_show` starts the sequence, pen events forward to it, `_commitAttempt` calls `creditFor` and `readInk`, the `HandReader` feed of D9; `lib/learning/item_state.dart` — the field `fullShown` (added in wave 0 next to `met` of `nf-pace-and-hands`); `lib/learning/hand_reader.dart` — no change of interface, only what is fed.

`_WritingPageState._startHints`, `_idle`, `_revealed`, `_autoplay`, `_autoDemoStarted`, `_traceOverride` and `hintAfter` are removed with wave 1 of `nf-practice-page`; this change supplies what replaces them.

## D11. Replaces

| Change, capability | Requirement | What happens |
|---|---|---|
| `reads-your-hand`, hand-reading | "The model fades in for who waits" | Replaced by "Every card starts blank" and "Waits fit the item and the learner". Its rule that such an answer is not a recall becomes the credit table |
| `reads-your-hand`, hand-reading | "A new script opens with a letter shown" | The letter is shown in the spot; the box starts blank with the short waits of a new item |
| `design-learning-runtime`, practice-session | "Assistance ladder" | The levels stay as what the planner asks and records. "trace: over a faint model" and "demo: animated stroke order" are no longer how a card starts; they are steps 5 and 6 |
| `fluid-learning-tts-and-ml`, fluid-practice-flow | "True Cover-Write-Compare cycle" | The cover is the slip over the spot (`nf-practice-page`); the box follows this sequence |
| `arabic-stroke-order`, arabic-stroke-order | "Stroke-order demo for Arabic letters", "New joined shapes are traced first" | The demo is step 6 and the eye; a new joined shape uses the new-item waits instead of starting as a trace |
| `print-stroke-order`, print-stroke-order | "The demo fits the hand shown" | Stands; the demo is reached through the sequence |
| `design-learning-runtime`, practice-session | "Immediate feedback" | "the model overlaid on the attempt" holds for a not-legible attempt and on request; the grey sample is gone at grading |
| `design-learning-runtime`, handwriting-assessment | "Completion estimate" | Stands; it reads the ink of the reading margin |

## D12. Reduced motion

The waits are the same. Step 2 and step 3 are skipped (their time is added to step 1). The model of step 4 appears whole at once, so there is no race and `fadeIn` counts from its start. Fades are cuts. The red strokes are shown whole (as `StrokeOrderDemo` does today) and are wiped as in D6, since wiping follows the pen and is not an animation.

## D13. Tests

1. `hint_timing_test.dart`: R's six cases to 0.1 s; every clamp; the backoff series 1.2, 2.4, 4.8, 6.0 and its halving on a miss.
2. `hint_sequence_test.dart`, with a fake clock: the steps come in order at the computed times; pen down in step 1 stops it; a rest longer than step 1 resumes it; a tap goes closed eye → fadeIn → strokes; the sweep goes on under the pen; without stroke data the sequence ends at `full`.
3. Race: pen-downs always ahead of the sweep leave `reached` at `flash`; one pen-down behind it sets `fadeIn`.
4. Credit: the table of D5 for a recall card and for a copy card; `strains` only for a known item at `full` or beyond; a first-try legible answer at every `reached` is shown as correct.
5. `fullShown` is stored with the item and survives a restart.
6. `ink_wipe_test.dart`: after a stroke across the box, red pixels along the pen's path are gone and red pixels half an em away remain; the learner's ink pixels are unchanged against a run without the wipe; right-to-left stretches the other way.
7. At the commit the grey model's opacity is 0 within 200 ms and the feedback is shown with no `traceGlyph`.
   Also, on a known word and on a new letter: a pause midway brings the next help with no verdict before it, and writing on goes without one; wrong writing left alone gets its verdict after the rest and one check's wait.
8. Reading margin: a stroke 8% outside the box is graded; one mostly outside the margin is not and is drawn faint.
9. `HandReader`: a memory card answered after the flash feeds no start; a copy card always does; after 50 blank-start cards `patience` is still at least 2.2 s.
10. Idle: with no pen, after the strokes have played, `expectIdle` passes; also in the middle of step 1 only a timer is pending and no frame is scheduled.
11. Reduced motion: D12.
