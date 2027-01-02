## ADDED Requirements

### Requirement: One wrong letter in a Hangul syllable
The grader SHALL refuse a syllable, on a card, in a word and in Scribbles, when one of its letters clearly is another one, whether or not the font has that other syllable. Ink that could be either SHALL pass.

#### Scenario: A stroke too many
- **WHEN** 기 is asked and 거 is written
- **THEN** it is refused, in the second look too

#### Scenario: Doubt
- **WHEN** the letter asked and another one fit about equally well
- **THEN** it passes

### Requirement: Right letters in other shapes
The grader SHALL pass a Hangul syllable whose letters are all there and fit no other letter better, though its outline differs from the font's.

#### Scenario: The guide
- **WHEN** the strokes of the guide are followed
- **THEN** no other syllable is read

### Requirement: Hebrew vowel points
A card that asks for a letter with a vowel point SHALL refuse the letter with clearly another point.

#### Scenario: Three dots for two
- **WHEN** אֵ is asked and אֶ is written
- **THEN** it is refused
