# script-remarks

## ADDED Requirements

### Requirement: Remarks about the script
The app SHALL keep one catalogue of short remarks about each script: what a learner from another script would not guess. Each remark SHALL have a text of at most 72 characters, a small drawing of its own and the condition under which it is shown. Every remark SHALL be true of the script as it is taught in the app, and checked against a source before it ships.

#### Scenario: The first dotted Arabic letter
- **WHEN** a learner meets the first Arabic letter with dots
- **THEN** the remark that the dots are the letter is shown on the card

#### Scenario: A remark nobody checked
- **WHEN** a remark has no source noted in the catalogue
- **THEN** it is never shown

### Requirement: A style of its own
A remark SHALL be written in blue ballpoint with its drawing at its head, and SHALL NOT use the red, yellow or green of the teacher's notes. The first time a remark is shown, a few small stars SHALL be drawn around its drawing, once.

#### Scenario: Reduced motion
- **WHEN** the learner asked for reduced motion
- **THEN** the stars are there without moving

#### Scenario: A remark beside a red note
- **WHEN** a remark is shown after a refusal
- **THEN** it stands on a line of its own, in blue, and the red sentence is unchanged

### Requirement: Sprinkled, not poured
At most one remark SHALL be shown on a card. A remark SHALL be shown when the learner first meets what it is about, and again only when a refusal is about that very thing. The same remark SHALL NOT be shown on two cards in a row.

#### Scenario: A refusal about dots
- **WHEN** an Arabic attempt is refused for its dots for the third time
- **THEN** the remark about dots is shown under the note

#### Scenario: Nothing to remark on
- **WHEN** a card has no remark whose condition holds
- **THEN** no remark is shown and no room is kept for one

### Requirement: The same remarks on both pages
The practice page and the page of Scribbles SHALL show the same remark for the same item and note, and count it as seen for both. On the page of Scribbles a remark SHALL be shown only where it can be read on one rule, and before the answer is written only while the model lies in the box: it would tell a part of the answer.

#### Scenario: A letter on a scribble
- **WHEN** a scribble whose model is shown asks for a dotted Arabic letter for the first time, on an iPad
- **THEN** the remark is the one the practice card shows
