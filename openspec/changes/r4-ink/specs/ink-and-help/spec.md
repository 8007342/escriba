# Spec Delta: Ink and help

## ADDED Requirements

### Requirement: Rubbing out works the first time
A scratch-out over ink SHALL be seen also when it is slow, small, short, round, over one dot, over a whole word, or made in several strokes that follow each other. Writing SHALL NOT be taken for it more often than before.

#### Scenario: Two goes
- **WHEN** the pen lifts for a moment between two zigzags over a letter
- **THEN** the letter and both zigzags are gone

#### Scenario: A letter that looks like it
- **WHEN** ш, m, س or the dash for two dots is written over or beside older ink
- **THEN** all ink stays

#### Scenario: A dot
- **WHEN** a dot of one sample is written, also right after other strokes
- **THEN** it is ink

### Requirement: Rubbed out is gone
Ink that was rubbed out SHALL NOT be painted in any later frame, also when a verdict was under way or shown, until the learner brings it back.

#### Scenario: Every frame
- **WHEN** ink is rubbed out
- **THEN** no frame after the pen lifts shows it

### Requirement: The strokes give way to the pen
The stroke demo SHALL come by itself only after the whole model stood for a while, and not any more once the pen was down, until the learner asks for it or starts the box again. A demo that is playing SHALL go when the pen comes down.

#### Scenario: Writing with rests
- **WHEN** the learner writes, rests and writes on
- **THEN** no strokes are played

### Requirement: Scribbles show the order of what they ask
Where stroke data exists for every letter of the answer, in the form it has there, a Scribble SHALL be able to show its strokes: single letters, letters inside an Arabic word, words and several words.

#### Scenario: A letter inside an Arabic word
- **WHEN** the gap asks for ب between two letters
- **THEN** the strokes are those of its joined form

### Requirement: A tap on a hint answers at once
A hint icon SHALL react when it is touched, and the first hint it brings SHALL be visible within 100 ms. Hints that come by themselves SHALL fade in calmly.

#### Scenario: The first tap
- **WHEN** the learner taps a hint icon
- **THEN** one tenth of a second later the first hint can be seen
