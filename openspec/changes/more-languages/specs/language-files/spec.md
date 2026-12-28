# Spec Delta: Language files

## Purpose

Lets a language be added as one researched file, and marks what no native writer has checked.

## ADDED Requirements

### Requirement: A language is one file
A language in a known writing system SHALL be added by one source file and the build tool, without code changes. The tool SHALL refuse a file with a word that uses an unlisted letter, a missing meaning, name or source.

#### Scenario: A word with a letter that is not listed
- **WHEN** a file has a word with a letter missing from its letters
- **THEN** the build stops, names the word and writes nothing

### Requirement: Unchecked languages are marked and off
A language not yet read by a native writer SHALL stand apart under a red warning on the Languages page, SHALL be off for every learner until ticked, and SHALL NOT be ticked by "learn all".

#### Scenario: New learner
- **WHEN** a new learner opens the app
- **THEN** no beta language is practised

### Requirement: A letter shared by languages is learned once
Languages of one writing system SHALL share the progress of the letters they have in common, and letters the learner already writes SHALL come before new ones.

#### Scenario: Portuguese after French
- **WHEN** a learner who knows the letters of French starts Portuguese
- **THEN** a to z are known, and ã and õ are new

### Requirement: No wrong voice
A language without a voice of its own SHALL NOT be read aloud by a voice of another language and SHALL NOT be asked by ear.

#### Scenario: Nahuatl
- **WHEN** a Nahuatl word is practised
- **THEN** nothing is spoken and no card asks to write what is heard

### Requirement: Every letter can be played
Each letter of a language SHALL be in its model font and SHALL be accepted by the grader when written like its model.

#### Scenario: A letter missing from the font
- **WHEN** a language adds a letter the bundled font lacks
- **THEN** a test names the letter
