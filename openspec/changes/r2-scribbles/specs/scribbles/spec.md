# Spec Delta: Scribbles

## ADDED Requirements

### Requirement: A marker follows the voice
While a sentence is read aloud, the page SHALL mark the word being spoken where it stands, the gap included. A place that is only estimated SHALL be marked softly, SHALL NOT jump back, and SHALL stop at the last word. The page SHALL mark nothing when no place is given, and SHALL draw no frames once speech ends.

#### Scenario: A line break inside the sentence
- **WHEN** the spoken word stands on the second line
- **THEN** it is marked there

#### Scenario: No place
- **WHEN** the voice gives no place, or a place in another text
- **THEN** nothing is marked

### Requirement: One estimate for Mix and Scribbles
What a scribble asks for SHALL follow from the estimate that drives the Mix, and answers on scribbles SHALL change that estimate. A learner likely to write words SHALL no longer be asked for single letters.

#### Scenario: A quick learner
- **WHEN** a learner writes the first letters from memory
- **THEN** whole words follow within a few scribbles

### Requirement: The seeded answer
Only the word seeded in the sentence SHALL be right. A readable other word SHALL be told which word was meant and SHALL NOT be called bad writing.

#### Scenario: Another word
- **WHEN** the learner clearly writes "gato" where "perro" is missing
- **THEN** one line says that it reads "gato" and that "perro" was meant

### Requirement: A letter has its own box
A missing letter SHALL be asked in a box that is narrower than a word's, close to its neighbours, with a dashed outline.

#### Scenario: Inside a word
- **WHEN** a letter is missing inside a word
- **THEN** its box is narrower than high and dashed, and a word's box is solid

### Requirement: Notes around the page
Hints SHALL be small notes at different angles and sizes on free paper, in the same places when the page is opened again. They SHALL NOT cover the sentence, the box, the art or the controls. Some SHALL show a believable mistake struck out beside the right word. No note SHALL show the answer.

#### Scenario: Off
- **WHEN** hints are off
- **THEN** there are no notes

### Requirement: The least a scribble asks for
A setting SHALL fix the least a scribble asks for: a letter, a word, several words or a small sentence. Above it the level SHALL decide. Where a language has nothing for a step, the nearest step SHALL be taken, never an empty page.

#### Scenario: No sentences in a language
- **WHEN** small sentences are chosen and the language has none that can be judged
- **THEN** several words are asked instead

#### Scenario: Sentences by level
- **WHEN** sentences were not chosen and the learner's writing was not yet read several times in that language
- **THEN** no whole sentence is asked

#### Scenario: A refused sentence
- **WHEN** a whole sentence is refused
- **THEN** the estimate does not fall

### Requirement: A picture of the missing word
With hints on, the page SHALL show a drawing of the missing word where one exists and finds a place, and only beside another drawing.

#### Scenario: No other drawing
- **WHEN** no other drawing stands on the page
- **THEN** there is no picture of the word
