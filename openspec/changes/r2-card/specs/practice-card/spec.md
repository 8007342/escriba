## ADDED Requirements

### Requirement: Nothing on a card overlaps, overflows or is cut off
At every supported screen, text size, hand, writing size and stage, no two elements of a card SHALL overlap unless one is the ground of the other, and every element SHALL lie on the page with its text whole.

#### Scenario: Larger system text
- **WHEN** the system's text size is 1.3
- **THEN** the paper's rules and the text grow together up to the page's cap, and nothing overlaps

#### Scenario: Rotation
- **WHEN** the tablet is turned while a checked card is open
- **THEN** the card is laid out for the new page without overlap

### Requirement: Start again over the shape
The rail SHALL have an icon that clears the ink and the strokes shown and starts again with the grey model in the box.

#### Scenario: It counts as help
- **WHEN** the learner writes a memory card after pressing it
- **THEN** the attempt is recorded as a copy, as when the eye showed the whole model

#### Scenario: After the check
- **WHEN** it is pressed on a card whose attempt is recorded
- **THEN** the verdict goes and the next attempt is a retry that does not count
