# Arabic dots

## ADDED Requirements

### Requirement: Dots are read as people write them
The graders SHALL accept the two dots of a letter as two taps, two small circles or one dash, v or bent stroke, and three as dots, a caret, a small triangle or a dash with a dot, in any order and a little beside their letter.

#### Scenario: A round ة
- **WHEN** the learner writes a ring with two dots over it for ة
- **THEN** it passes, by itself and at the end of a word

#### Scenario: A short dash
- **WHEN** the two dots of a letter in a word are one short dash
- **THEN** the word passes

### Requirement: Another letter does not pass
A letter with another number of dots, or with its dots on the other side, SHALL NOT pass.

#### Scenario: One tap for two
- **WHEN** ت is asked and its body carries one dot
- **THEN** it does not pass

### Requirement: No tap is lost
A tap of one sample SHALL reach the grader as a stroke of its own.

#### Scenario: Two quick taps
- **WHEN** the pen touches twice and quickly over the letter
- **THEN** the grader gets two more strokes

### Requirement: A trace of the guide passes
Ink that follows the guide SHALL pass the check, and the page SHALL NOT hold it as unfinished, for every letter and every word.

#### Scenario: Stacked letters
- **WHEN** ريح is traced with the two dots of ي in the belly of the ح, or written with its letters side by side
- **THEN** it passes

### Requirement: A mark a little off is the letter's own
In every script whose marks stand apart, a letter SHALL pass with its mark up to 0.15 of the letter size higher or lower, and the assessment SHALL say how far it is off.

#### Scenario: The dot of ب too near
- **WHEN** the dot of ب is 0.15 too high and still below the letter
- **THEN** it passes, and the distance is kept
