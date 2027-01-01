# Spec Delta: Scribbles

## ADDED Requirements

### Requirement: A Scribble opens simple
With hints set to start Off, which is the default, the page SHALL open without notes, with one or two hint icons on free paper. A tap on one SHALL bring the Low hints and another icon at another place, which SHALL bring the Full hints. Every icon SHALL have a touch area of at least 44 points and SHALL NOT lie over the sentence, the box, the controls or a main drawing.

#### Scenario: Two taps
- **WHEN** the learner taps the icon, and then the new one
- **THEN** first the Low notes fade in, then those of Full, and no icon is left

#### Scenario: Nothing moves
- **WHEN** hints come
- **THEN** the sentence, the box, the drawings and the notes already there stay where they are

### Requirement: Help comes late and in order
Untouched, the page SHALL show the Low hints after a long wait, flash the missing word once after a longer one, and only then show the model and last its strokes. Writing, a tap or a voice reading SHALL begin the present wait again. Full SHALL NOT come by itself.

#### Scenario: Somebody thinks with the pen
- **WHEN** the learner writes shortly before the notes would come
- **THEN** the whole wait begins again

#### Scenario: Help only on a tap
- **WHEN** the learner chose that hints come only on a tap
- **THEN** nothing appears by itself

### Requirement: The start of the hints
A setting SHALL choose whether a Scribble starts with hints Off, Low or Full. A choice made earlier SHALL be kept; without one the start SHALL be Off.

#### Scenario: Chosen before
- **WHEN** a learner had chosen "lots"
- **THEN** scribbles start with Full

### Requirement: Words after a few characters
After two single characters written from memory, or three with help, a language SHALL ask for words, short ones first for a new learner. Words asked ahead of the estimate SHALL NOT lower it.

#### Scenario: A new learner
- **WHEN** a new learner passed three single characters
- **THEN** the next scribble asks for a short word, and the Mix is as it was

### Requirement: Readable passes
An answer that can be read SHALL pass, with the reward of any pass, one kind line and the marks where it was ugly. An incomplete or wrong answer SHALL NOT pass.

#### Scenario: Ugly
- **WHEN** the grader finds the answer readable but not legible
- **THEN** the scribble is right, and the marks are on the ink

### Requirement: The voice may underline
On some pages, by the seed, the spoken word SHALL be underlined instead of highlighted.

#### Scenario: The same page again
- **WHEN** a page is opened again
- **THEN** it has the same look of marker
