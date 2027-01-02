# Spec Delta: Scribbles

## ADDED Requirements

### Requirement: Scribbles start by nearness
An adult who understands a language written in the same alphabet SHALL be asked for words from the first scribble, also when Practice was never opened. For other scripts single characters SHALL come first, the fewer the nearer the script.

#### Scenario: Spanish for who reads English
- **WHEN** the first scribble in Spanish opens
- **THEN** it asks for a word

#### Scenario: Words do not go well
- **WHEN** the learner writes the same alphabet and keeps missing words
- **THEN** shorter words come, not single letters
