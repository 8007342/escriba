## ADDED Requirements

### Requirement: One wrong letter in a Hebrew word
The grader SHALL refuse a Hebrew word or letter in block letters, on a card and in Scribbles, when one letter clearly is another one. Ink that could be either SHALL pass.

#### Scenario: A corner for a bend
- **WHEN** שחור is asked and שחוד is written
- **THEN** it is refused, in the second look too

#### Scenario: Length
- **WHEN** a ו is somewhat long, and no clear ן
- **THEN** it passes as ו

### Requirement: Right letters in other shapes
The grader SHALL pass a Hebrew word whose letters are all written well and fit no other letter better, though its outline differs from the font's.

#### Scenario: Ugly but right
- **WHEN** letters wander in size, lean, or run together without lifting the pen, and can still be told apart
- **THEN** Scribbles reads the word
