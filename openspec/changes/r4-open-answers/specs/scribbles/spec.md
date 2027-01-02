# Spec Delta: Scribbles

## ADDED Requirements

### Requirement: Another word that fits is right
A Scribble SHALL accept the listed other words and spellings of its sentence as right, and SHALL say which word the sentence had.

#### Scenario: Another word of the list
- **WHEN** the sentence had "meal", "lunch" is listed, and the learner writes "lunch"
- **THEN** the answer is right, the page says that it fits too and names "meal"
- **AND** the finished sentence is shown and read with "lunch"

#### Scenario: A word that is not listed
- **WHEN** the learner writes a word that is not listed
- **THEN** it is not right

### Requirement: Exact unless listed
A sentence without a list, and every sentence when the list is missing or cannot be read, SHALL ask for its exact word.

#### Scenario: A sentence was corrected
- **WHEN** the missing word of a sentence is no longer the one its list was made for
- **THEN** that list is not used

### Requirement: Sayings keep their word
Sayings, proverbs, tongue twisters, puns, jokes and verses SHALL NOT have other words.

#### Scenario: A proverb in the list
- **WHEN** the list names a proverb
- **THEN** the build fails
