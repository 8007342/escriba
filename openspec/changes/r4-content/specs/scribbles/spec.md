# Spec Delta: Scribbles

## ADDED Requirements

### Requirement: Key words with their meaning
Every sentence SHALL have key words that stand in its text, each with a short meaning in a language the learner understands. A key word that tells the answer SHALL be marked as only for after it.

#### Scenario: A key word shares its meaning with the answer
- **WHEN** the meaning of a key word holds the meaning of the answer
- **THEN** it is not among the words shown while the gap is open

### Requirement: No joke teaches something wrong
Every sentence that plays with words, tells something false as a joke or misspells on purpose SHALL have a note that says so, with the words it is about, their spelling and their meaning.

#### Scenario: A pun without its note
- **WHEN** a sentence is of the kind pun and has no note
- **THEN** the help is not built

### Requirement: A translation only where it is true
A translation that would mislead SHALL NOT be offered. The translation of a whole sentence SHALL stay hidden until the answer has been accepted.

#### Scenario: The gap is open
- **WHEN** the answer has not been accepted yet
- **THEN** key words may show their meaning, except the word asked for, and the translation of the sentence may not

#### Scenario: A word play
- **WHEN** a word play is lost in the learner's language
- **THEN** it has a note and no translation

### Requirement: Only what is used is loaded
The help SHALL be one file for each pair of languages, and the app SHALL load only those of the languages practised and understood.

#### Scenario: Arabic for a reader of Spanish
- **WHEN** a learner of Arabic understands Spanish first
- **THEN** only the Arabic help in Spanish is loaded
