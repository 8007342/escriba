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

### Requirement: Words are asked for, not letters
Every gap SHALL be a whole word or several, never a letter of a word.

#### Scenario: A letter is missing
- **WHEN** a writer leaves out one letter of a word
- **THEN** the sentence is not built, and the report says why

### Requirement: A sentence asks for any of its good words
A sentence SHALL be stored once with a list of the words that may be missing. Each SHALL have its own id, number, level, taught word and drawings that are not shown. Its meaning and its transliteration SHALL stay hidden while it is the missing one.

#### Scenario: A word that stands in the title
- **WHEN** a further word also stands in the title
- **THEN** it cannot be asked for

#### Scenario: Two words of one sentence
- **WHEN** a sentence was just shown
- **THEN** other sentences come before it asks for another word

### Requirement: Progress keeps its meaning
A number that a release has shipped SHALL always mean the same gap, whatever is added and in whichever file.

#### Scenario: A new sentence in a file of its own
- **WHEN** sentences are added in a further file
- **THEN** every older sentence and gap keeps its number

### Requirement: A transliteration for each word
Every sentence in a script other than Latin SHALL have a transliteration for each of its written words, in their order, as it is said in that sentence and in the system of the word cards.

#### Scenario: The word asked for
- **WHEN** the gap is open
- **THEN** every word may show its transliteration but the missing one
