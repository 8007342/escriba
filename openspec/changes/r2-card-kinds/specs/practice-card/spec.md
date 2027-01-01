## ADDED Requirements

### Requirement: A card says what it asks
Every card SHALL say in one sentence what to write, naming the script and what the clue is, and SHALL show the icon and the form of the clue that belong to its kind alone.

#### Scenario: A sound that is a letter elsewhere
- **WHEN** Greek ο is asked by its sound
- **THEN** “o” stands in a speech bubble and the sentence says that a Greek letter with this sound is wanted

#### Scenario: A sound that is an English word
- **WHEN** the word сон is asked by its meaning
- **THEN** "sleep" is shown as a meaning, and "son" is not shown

#### Scenario: Without colour
- **WHEN** the card is seen in greys
- **THEN** no two kinds share icon or sentence

### Requirement: Look-alikes are named while in sight
A copy card of a letter that looks like a Latin letter and is read otherwise SHALL say so. A card that hides its model SHALL NOT.

#### Scenario: Cyrillic р
- **WHEN** р is copied
- **THEN** the card says that it is not a Latin p

### Requirement: A picture gives nothing away
A drawing SHALL appear only where the meaning is part of the question or the word is in sight, and always with the meaning in words.

#### Scenario: By ear
- **WHEN** a word is asked by ear
- **THEN** no drawing of it is shown before the check
