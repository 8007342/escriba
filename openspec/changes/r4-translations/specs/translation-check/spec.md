# translation-check

## ADDED Requirements

### Requirement: A meaning fits the word that is taught
Every shipped meaning SHALL be a right translation of its word in the sense of its card, and SHALL name the sense in brackets when the same word is taught with another one.

#### Scenario: Two waves
- **WHEN** a learner meets the wave of physics and the wave of the sea
- **THEN** the cards say "wave (physics)" and "wave (sea)"

### Requirement: Corrections keep progress
A corrected meaning SHALL NOT change the id of any item or word.

#### Scenario: A note is added
- **WHEN** "pièce" becomes "pièce (de monnaie)"
- **THEN** the word to write is still "pièce" and its progress is still there

### Requirement: New content can be checked
The tool SHALL print the pairs a judge accuses, and SHALL NOT ask again about pairs in the reviewed list.

#### Scenario: A new topic arrives
- **WHEN** the check runs after new words were added
- **THEN** only the new pairs are asked about

### Requirement: No model in the app
The app and its tests SHALL NOT need a model.

#### Scenario: No model is running
- **WHEN** the tests run without a model
- **THEN** they pass
