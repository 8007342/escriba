# Spec Delta: Latin words

## ADDED Requirements

### Requirement: Print words are judged on real letters
A word of a Latin track written in separate letters SHALL be judged by its letters against real people's letters and against the words one letter away, as a whole. It SHALL NOT need every letter to pass alone, a download, or a network.

#### Scenario: An ordinary print hand
- **WHEN** a learner writes the asked word in their own print letters, unlike the model font
- **THEN** the word is accepted

#### Scenario: One wrong letter
- **WHEN** one letter of the word is another letter, missing or doubled
- **THEN** the word is not accepted

### Requirement: In doubt the learner compares
When the ink is neither clearly the word nor clearly another, the verdict SHALL be the neutral one, which counts for nothing.

#### Scenario: A doubtful letter
- **WHEN** a letter could be the one asked or a look-alike
- **THEN** the learner is shown the model to compare, and nothing is recorded

### Requirement: Letters of a word can be told apart
The assessment of such a word SHALL say for each letter which strokes it has, whether it was read, and what it looks like instead.

#### Scenario: One letter wrong
- **WHEN** one letter of a word is refused
- **THEN** that letter and its ink are named, and the others are not

### Requirement: The limits are measured on others
The limits SHALL be chosen on writers and words other than those the test measures.

#### Scenario: The test
- **WHEN** the suite runs
- **THEN** it measures writers whose letters are neither templates nor used to choose limits
