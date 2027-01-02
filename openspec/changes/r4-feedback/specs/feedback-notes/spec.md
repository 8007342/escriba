# feedback-notes

## ADDED Requirements

### Requirement: A refusal names its cause
When an attempt is refused and one measured fault explains the refusal, the note SHALL name that fault and say what to do. A fault explains the refusal only when the same ink with that one fault undone passes the same check.

#### Scenario: The dot of ب is too near its body
- **WHEN** ب is written with its dot a tenth of the letter's size too high and is refused
- **THEN** the note says that the dot sits too high and to put it lower, and never only that it is not right yet

#### Scenario: A letter is too high for what it is
- **WHEN** a letter is refused only because, so high, a look-alike fits its place better
- **THEN** the note says which letter it reads as up there and to bring it down to the line

#### Scenario: Undoing the fault does not help
- **WHEN** a fault is measured but the ink without it is still refused
- **THEN** that fault is not named as the cause

### Requirement: The cause is marked on the ink
A note that names a cause SHALL mark it on the ink: what is off, where it belongs, and the way between the two.

#### Scenario: A dot out of place
- **WHEN** the note says that a dot sits too high
- **THEN** the dot is ringed in red, its place is drawn as a dashed ring, and a short arrow leads from the dot to its place

#### Scenario: The place cannot be shown
- **WHEN** the place where something belongs would lie outside the box
- **THEN** the arrow ends at the edge of the box and the sentence stands alone

### Requirement: The most important fault first
With several faults the note SHALL be about one, chosen in this order: nothing to judge; another letter or word; something missing or too many; a part out of place; the shape as a whole; the place in the word; the movement. Faults of a later rank SHALL NOT be spoken of while one of an earlier rank stands, except a proven cause: with it undone the attempt passes, so nothing else refuses it.

#### Scenario: A wrong dot and a lean
- **WHEN** a refused Arabic letter has a dot too many and leans
- **THEN** the note is about the dot

#### Scenario: Two faults of one rank
- **WHEN** two faults of the same rank are proven
- **THEN** the note is about the one whose repair helps more

### Requirement: One step until it is done
The note SHALL stay with the fault it named until that fault is gone, unless a fault of an earlier rank appears. When the named fault is gone and the attempt is still refused, a short green line SHALL say what is right now, before the next red sentence.

#### Scenario: The dots are fixed, the word still fails
- **WHEN** the note was about missing dots, the dots are there in the next attempt, and one letter is still unclear
- **THEN** a green line says that the dots are right now, and the red sentence is about that letter

#### Scenario: The same fault again
- **WHEN** the fault named last time is still there and another fault of the same rank is now larger
- **THEN** the note is still about the fault named last time

### Requirement: The note lives through a rewrite
After a part of a checked attempt is rubbed out or written again, the sentence SHALL stay, fainter, until the next check is done, and SHALL change at most once for each check. Marks on ink that is gone SHALL go with it; other marks SHALL stay. Nothing in the note or its marks SHALL change while the pen is down or hovers over the box.

#### Scenario: One letter of a word is rubbed out
- **WHEN** the note marks two letters and the learner rubs out one of them
- **THEN** that letter's mark goes with its ink, the other mark and the sentence stay, and the tick or cross of the old verdict is gone

#### Scenario: The pen comes down during the check
- **WHEN** a new check is running and the pen touches the box
- **THEN** the check is given up and what was on screen stays as it was

#### Scenario: The same note again
- **WHEN** the new check gives the same note about the same place
- **THEN** the sentence and its mark do not move, fade or blink; only their strength returns

#### Scenario: Still writing
- **WHEN** the rewritten attempt looks unfinished
- **THEN** no new red sentence is shown for it until it looks finished, the wait for unfinished writing is over, or the learner taps the check

### Requirement: Repeated refusals change the help
The app SHALL count the refusals of one item in a row and SHALL change what it offers with the count, never only repeat the sentence.

#### Scenario: The second refusal for the same cause
- **WHEN** an item is refused a second time for the cause named before
- **THEN** the sentence is worded another way and the model is laid on the ink

#### Scenario: The fifth refusal
- **WHEN** an item is refused a fifth time in a row
- **THEN** the note proposes to write over the model once, a button puts it in the box, and it never appears there unasked

#### Scenario: The tenth refusal
- **WHEN** an item is refused a tenth time in a row
- **THEN** the note says that it will come back later, the card can be left with one tap, and no further refusal is shown for this item in this visit

#### Scenario: No cause was ever found
- **WHEN** an item is refused three times in a row and no note named a cause
- **THEN** the note says that it cannot tell what is off and offers the model to write over

#### Scenario: Always short of the same dot
- **WHEN** writing that looks unfinished is refused and what it lacks is known
- **THEN** it counts as a refusal like any other

### Requirement: The learner can disagree
On a refusal the app SHALL offer a quiet "but I wrote it right!". It SHALL keep that writing on this device only, at most twenty pieces, SHALL let the learner see and delete them, and SHALL never send them. It SHALL NOT change the verdict or the level.

#### Scenario: The learner disagrees
- **WHEN** the learner taps the button
- **THEN** the page says that it is kept only on this device, and verdict and level stay as they were

#### Scenario: Everything is erased
- **WHEN** the learner erases all data
- **THEN** these pieces are gone too

### Requirement: A finely written word can shine
A whole word SHALL be able to earn more than a tick when its size, proportions and place are fine, and SHALL be a woah only where the gap since the last effect has passed.

#### Scenario: Two fine words in a row
- **WHEN** a word has just been a woah and the next is as fine
- **THEN** the next is good, and no effect is shown

#### Scenario: A dot astray
- **WHEN** a word is read although a dot stands far from its letter
- **THEN** it is right, and no more

### Requirement: What is missing and what was not read
When a check runs on writing that looks unfinished, the note SHALL say what is missing where the check knows it. When ink was left out of the check because it lies outside the box, the note SHALL say so.

#### Scenario: The dot is not written yet
- **WHEN** a dotted letter is checked before its dot is written
- **THEN** the note says that it looks unfinished and to add the dot

#### Scenario: Ink outside the box
- **WHEN** strokes were left out of the check and the attempt is refused
- **THEN** the note says that the faint ink is outside the box and to write inside it

### Requirement: Every new note is measured before it speaks
Each new note SHALL be shown only when, on the harness, it names the planted fault in at least 90 % of the cases in which it fires, for each script by itself, and fires on right ink in at most 1 % of attempts. A note under its bar for a script SHALL be silent for that script.

#### Scenario: A note under its bar in one script
- **WHEN** the note about the width is right in 93 % of its cases in Arabic and 71 % in Cyrillic
- **THEN** it is shown in Arabic and never in Cyrillic

### Requirement: Causes leave the verdict alone
Looking for a cause SHALL NOT change whether an attempt passes, its scores or what is recorded.

#### Scenario: Before and after
- **WHEN** the harness is graded before and after this change
- **THEN** every verdict and every match score is the same
