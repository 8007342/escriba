# Spec Delta: Hint sequence

## Purpose

Lets every card start as a blank box and then offer just as much help as the learner turns out to need, and gives more credit the less help was used.

## ADDED Requirements

### Requirement: Every card starts blank
Every card SHALL start with an empty writing box, a brand-new letter included. Help SHALL then come in this order: a short glimpse of the grey model, an empty box again, the model appearing along the writing direction, the whole model, and stroke order where stroke data exists.

#### Scenario: A learner who waits
- **WHEN** a card is shown and the pen never comes down
- **THEN** the box shows, in order, nothing, a glimpse, nothing, the model appearing along the writing direction, the whole model, and the strokes

### Requirement: Waits fit the item and the learner
The wait of each step SHALL be computed from the learner's own usual start time, the item's mastery state, its number of strokes and characters, and how often its characters were lately written legibly without help. A new item SHALL use much shorter waits than a known one. No wait SHALL exceed 6 seconds.

#### Scenario: A new letter and a known word
- **WHEN** a new one-stroke letter and an acquired three-letter word are shown to the same learner
- **THEN** the letter reaches its strokes in about 4 seconds and the word after more than 10

### Requirement: Stroke order backs off
Each time an item's whole model had to be shown, the wait between the whole model and the stroke order SHALL double for that item, up to 6 seconds, and each miss of the item SHALL halve it again.

#### Scenario: Shown three times
- **WHEN** an item's whole model has been shown on three cards
- **THEN** on the next card the strokes come 6 seconds after the whole model, not 1.2

### Requirement: The pen stops the clock
The pen coming down SHALL stop the waiting. If the pen then rests longer than the first wait while the item is unfinished, the sequence SHALL continue from where it stopped. The model appearing along the writing direction SHALL continue while the learner writes.

#### Scenario: Writing at once
- **WHEN** the pen comes down during the first wait and the letter is finished without a pause
- **THEN** no model is ever shown

### Requirement: No verdict before awaited help
While the writing looks unfinished and more help will come by itself, the automatic check SHALL NOT run out before that help has appeared, and its wait SHALL then start again, once for each rest of the pen.

#### Scenario: Pausing midway
- **WHEN** a learner stops in the middle of a known word and waits
- **THEN** the next help appears before any verdict, and there is time to go on writing

#### Scenario: Wrong writing left alone
- **WHEN** writing that looks unfinished is left alone
- **THEN** it still gets a verdict, one check's wait after the first help appeared

### Requirement: The hint toggle shows and advances the step
One toggle SHALL show a closed eye until the model appears, an open eye while the model shows, and a pencil while strokes show. A tap SHALL show the next of these at once.

#### Scenario: Tap on the closed eye
- **WHEN** the learner taps the closed eye
- **THEN** the model starts to appear along the writing direction and the toggle shows an open eye

### Requirement: Credit by help used
An answer finished after any hint SHALL count as correct. The credit SHALL fall with the most help shown before the pen needed it: nothing, the glimpse, the appearing model, the whole model, the strokes. The appearing model SHALL count only where it had appeared before the pen first came down there. The card SHALL NOT tell the learner which level was credited.

#### Scenario: Racing the model
- **WHEN** the learner writes each stroke of a word before the appearing model reaches it
- **THEN** the answer is credited as written from memory after a glimpse

#### Scenario: After the whole model
- **WHEN** a word asked from memory is written after its whole model was shown
- **THEN** the verdict is "correct" and the answer is credited as a copy

### Requirement: Red strokes are wiped around the pen
While the learner writes over stroke-order ink, that ink SHALL be erased around the pen in a shape stretched along the writing direction, and SHALL stay erased. The learner's own ink SHALL NOT be changed.

#### Scenario: Writing over the demo
- **WHEN** the pen draws through a red stroke
- **THEN** the red ink near the pen's path is gone and the red ink far from it remains

### Requirement: Only the learner's ink at grading
When the writing is complete the grey model and any stroke-order ink left SHALL disappear, so that the verdict shows the learner's ink and the correction only.

#### Scenario: The check
- **WHEN** an attempt is checked
- **THEN** no grey model and no red stroke order is in the box

### Requirement: Ink a little outside the box is read
Ink up to 10% of the box's height outside the box SHALL be read as part of the answer. A stroke lying mostly beyond that SHALL NOT be read and SHALL be drawn faint after the check.

#### Scenario: A tail below the box
- **WHEN** a descender ends 8% below the box
- **THEN** it is graded with the rest of the word

### Requirement: The start time is learned from honest starts
The learner's usual start time SHALL be learned only from copy cards and from memory cards on which the pen came down before the glimpse.

#### Scenario: A start after the glimpse
- **WHEN** the pen comes down after the glimpse on a memory card
- **THEN** that delay does not change the learner's usual start time

### Requirement: The sequence is still when it ends
The sequence SHALL run on timers and finite fades and SHALL schedule no frame once its last step is shown. With reduced motion the glimpse SHALL be skipped and the model SHALL appear whole.

#### Scenario: Left alone
- **WHEN** the strokes have played and the learner does nothing
- **THEN** no frame is scheduled
