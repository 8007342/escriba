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
