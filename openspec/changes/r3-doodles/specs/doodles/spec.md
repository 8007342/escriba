## ADDED Requirements

### Requirement: Small drawings fill free paper
A Scribble page SHALL carry small drawings on paper that is otherwise free, and none of them SHALL touch the sentence, the writing box with its band, the controls, a hint, or an area kept for the app.

#### Scenario: Hints come later
- **WHEN** a hint fades in
- **THEN** no drawing disappears or is covered

### Requirement: No drawing gives the answer away
Except the picture hint, no small drawing and no scene SHALL show what the sentence asks for.

#### Scenario: The word is "fish"
- **WHEN** the missing word is "fish"
- **THEN** no fish and nobody fishing is on the page

### Requirement: Drawings seldom repeat
A learner SHALL NOT meet the same small drawing again within 30 pages.

#### Scenario: Thirty pages in a row
- **WHEN** a learner does 30 Scribbles
- **THEN** no small drawing was on two of them

### Requirement: Figures play with drawings
Stick figures SHALL be able to hold, carry, push, sit on, hang from, lie under and draw on any drawing by anchors, without numbers written for a pair.

#### Scenario: A new drawing
- **WHEN** a drawing is added to the library
- **THEN** every scene whose kind it fits can use it without further data

### Requirement: An idle page rests
Drawings SHALL NOT move, and a page at rest SHALL draw no frames.

#### Scenario: Nothing is touched
- **WHEN** the page lies open
- **THEN** no frame is scheduled
