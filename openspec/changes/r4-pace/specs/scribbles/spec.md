# Spec Delta: Scribbles

## ADDED Requirements

### Requirement: Scribbles start at words
No scribble SHALL ask for a single letter of a word. The least a scribble asks for SHALL be one word, for every learner and every script. A stored choice of the former letter step SHALL read as words, and nothing answered before SHALL be lost.

#### Scenario: Stored at the letter step
- **WHEN** a learner whose setting was "from letters" opens Scribbles
- **THEN** a word is asked for, and every sentence answered before counts as answered

### Requirement: A whole word is possible in a new alphabet
For a learner who does not write the alphabet, a word with a letter never met, and a new word while they begin, SHALL stand in grey in the writing box from the start. Written like that it SHALL be recorded as copied and SHALL NOT change the estimate of the level. Words written on the cards SHALL come first and start blank; then words of letters met, short ones first.

#### Scenario: The first scribble in Korean
- **WHEN** somebody who has met no Korean letter opens a scribble
- **THEN** a word of one or two blocks is asked for, and its model is in the box

#### Scenario: A word from the cards
- **WHEN** the word was written on a practice card before
- **THEN** the box is empty

### Requirement: Who writes the alphabet gets longer answers sooner
An adult who understands a language written in the same Latin alphabet SHALL get longer words from the first scribble, also when Practice was never opened, and several words after a few that could be read.

#### Scenario: Spanish for who reads English
- **WHEN** the first scribble in Spanish opens
- **THEN** it asks for a word, without its model
