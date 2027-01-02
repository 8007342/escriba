# Letter case

## ADDED Requirements

### Requirement: Case never refuses a word that can be read
On word cards and in Scribbles, in every alphabet with two cases, a word SHALL be judged as read when its letters are right in either case. A word that is right as asked SHALL be judged as it was before. A wrong word SHALL NOT pass more often than before by more than one in a hundred.

#### Scenario: A country written small
- **WHEN** "Hungary" is asked and "hungary" is written
- **THEN** it passes, and the note says that Hungary is a country and starts with a big H

#### Scenario: All in capitals
- **WHEN** "uncle" is asked and "UNCLE" is written
- **THEN** it passes, and the note shows "uncle"

### Requirement: Only what is certain is said
A letter SHALL be said to be in the wrong case only when its two forms differ in more than size and the ink is clearly nearer the other one.

#### Scenario: A small s
- **WHEN** "Spain" is asked and its first letter may be a small s
- **THEN** it passes and nothing is said of the case

### Requirement: The reason is true
The note SHALL say why: a country, a name, a day, a month or a language in English, the beginning of a sentence, "I"; or that the word is written small, with the language where days, months and languages are small there. What is not known to be a country SHALL NOT be called one.

#### Scenario: A day in Spanish
- **WHEN** "lunes" is asked and "Lunes" is written
- **THEN** it passes, and the note says that days start small in Spanish

### Requirement: Letter cards say which form they teach
A letter card of an alphabet with two cases SHALL ask for the small letter in words when its model is not shown. The big letter SHALL NOT pass where its shape is another, and the note SHALL name it as the big one.

#### Scenario: A big A
- **WHEN** a card asks for the small a and A is written
- **THEN** the note says that this is the big A, and not that it is another letter

### Requirement: A capital that is expected is announced
A word card whose word begins with a capital SHALL say so before anything is written, when its model is not shown.

#### Scenario: Sunday
- **WHEN** a card asks for the English word for "domingo"
- **THEN** it says that the word begins with a capital
