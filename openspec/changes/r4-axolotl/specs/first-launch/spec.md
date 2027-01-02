## ADDED Requirements

### Requirement: The axolotl comes first
At a launch without any history the notebook SHALL open onto a page that teaches by drawing: the figure, its strokes in red, the learner's drawing, the check, and going on by itself. No text SHALL be needed to understand it.

#### Scenario: A new learner
- **WHEN** the app starts with an empty store
- **THEN** the cover opens onto the axolotl without a jump, the strokes play, and no tabs or questions are shown

#### Scenario: A learner with history
- **WHEN** there are answers, a stored profile or practice days
- **THEN** the cover opens onto the exercise last used

#### Scenario: History from another device
- **WHEN** progress arrives while the page is untouched
- **THEN** it turns to the card

#### Scenario: Erase everything
- **WHEN** everything is erased
- **THEN** the axolotl comes again

### Requirement: Any honest try passes
A drawing with a head, something of a face and gills on both sides SHALL pass whatever its size, place, order and direction. A scribble or a dot SHALL NOT. Nothing SHALL be marked wrong.

#### Scenario: Something is missing
- **WHEN** the pen rests and parts are missing
- **THEN** the strokes of those parts are shown in red

#### Scenario: A scribble
- **WHEN** there is much ink and no figure
- **THEN** the ink fades and all strokes show again

#### Scenario: Not today
- **WHEN** the small arrow is tapped
- **THEN** the page turns to the first card and the axolotl does not come again

### Requirement: What the drawing tells is only a start
Settings taken from the drawing SHALL be applied only where the signs agree, only when the learner has not set them, and SHALL stay on the device.

### Requirement: A sample for the settings
`AxolotlSample` SHALL draw the axolotl with the given stroke speed, box size, pen and auto-advance, and SHALL draw no frames at rest.
