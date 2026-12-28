# Spec Delta

## Purpose

Shows learners how printed Latin, printed Russian and Devanagari letters are written: where the pen starts, which way it runs and in what order the parts come, without ever judging it.

## ADDED Requirements

### Requirement: Only letters with two agreeing sources
A Latin, Russian or Devanagari letter SHALL have a stroke-order demo only when the research marks it ready, with at least two sources that agree on order and direction, and its path fits the model font. A ready letter that is held back SHALL be listed with its reason. Every other letter SHALL behave as before: model, trace and shape grading, and no demo button.

#### Scenario: Ready letter
- **WHEN** a trace card shows क in the print hand
- **THEN** "show me" draws the left loop, the upright, the right hook and last the headline

#### Scenario: Letter without agreeing sources
- **WHEN** a card shows ж
- **THEN** there is no demo and no "show me" button

### Requirement: Borrowed evidence is recorded
The reference file of a Russian letter whose evidence was taken from a Latin letter or digit of the same shape SHALL name that letter or digit.

#### Scenario: Reading where в comes from
- **WHEN** the reference file of в is read
- **THEN** it says that its order is borrowed from Latin B

### Requirement: Print strokes are never judged
The strokes of these letters SHALL NOT reach the grader, the automatic check, the next-stroke hint or any verdict. Another order, direction or number of strokes SHALL NOT change the result of an attempt.

#### Scenario: Checking a letter with a demo
- **WHEN** the learner writes в and it is checked
- **THEN** the check and the grade are made without reference strokes

### Requirement: The demo fits the hand shown
A demo SHALL be offered only while the card's model is drawn in the font the strokes were fitted to. Starting a demo SHALL NOT move or resize the writing box.

#### Scenario: Another hand
- **WHEN** the learner has chosen the handwritten model for Russian
- **THEN** в has no demo

#### Scenario: Starting the demo
- **WHEN** the learner taps "show me"
- **THEN** the strokes are drawn on the grey model and the writing box stays where it was
