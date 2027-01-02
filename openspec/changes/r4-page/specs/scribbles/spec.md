## ADDED Requirements

### Requirement: The page says what is expected
The page SHALL show, until there is a verdict, how much is to be written and which kind of text it is.

#### Scenario: several words
- **WHEN** the gap of a pun holds three words
- **THEN** a coloured tag reads "3 words" and an icon is named "pun"

### Requirement: Every word has room
Several words SHALL be written in a box each, or in one box with as many guide lines as they need.

#### Scenario: the second line
- **WHEN** the second line of a box is written
- **THEN** it is read with the words that belong to it and its marks stay on it

#### Scenario: other line breaks
- **WHEN** the learner breaks the lines at another word
- **THEN** the answer is right all the same

### Requirement: The answer is not given away
Nothing shown or said before the answer is accepted SHALL contain the missing words, their transliteration or the translation of the text.

#### Scenario: reading aloud
- **WHEN** the mouth is tapped before the answer
- **THEN** the words before the gap and after it are read, with a pause between

### Requirement: Words explain themselves
A hint SHALL mark words that matter and write their meaning over them in a language the learner understands.

#### Scenario: no room
- **WHEN** a meaning does not fit over its word
- **THEN** word and meaning stand elsewhere on free paper

### Requirement: Nobody leaves with something wrong
After a pun, a joke, something untrue, a word misspelled on purpose or an idiom, the page SHALL explain it once the answer is accepted.

#### Scenario: a pun
- **WHEN** the answer of a pun with a note is accepted
- **THEN** the note shows by itself, with both spellings, clear of text and box, and the page does not turn before it can be read

### Requirement: Sharing holds the page
Every accepted answer SHALL offer the share icon; the page SHALL NOT turn while the sheet is open.

#### Scenario: pages go on by themselves
- **WHEN** the sheet is closed
- **THEN** the page turns by itself after its usual wait
