## ADDED Requirements

### Requirement: A quick zigzag rubs out
A quick, dense zigzag over ink SHALL remove every stroke it touches and itself, with pen, finger and mouse, on the practice page and on Scribbles.

#### Scenario: Part of a word
- **WHEN** the learner scribbles over the last letter of a word
- **THEN** that letter's strokes go and the rest stays

#### Scenario: Real writing
- **WHEN** letters with back and forth strokes, dots or joined words are written, also over older ink
- **THEN** no ink is removed

### Requirement: One tap brings it back
Until the next stroke, a tap SHALL restore what was rubbed out.

### Requirement: The record stays honest
Rubbing out after a verdict SHALL return the word to being written, count the shown verdict once, and count nothing written after it.

#### Scenario: Wrong, rubbed out, right
- **WHEN** a wrong word is rubbed out and written right
- **THEN** the schedule has one attempt, the wrong one

#### Scenario: No check in the middle
- **WHEN** the learner has just rubbed out ink
- **THEN** no automatic check runs sooner than after an undo
