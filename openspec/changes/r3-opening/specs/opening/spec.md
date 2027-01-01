# Spec Delta: Opening

## MODIFIED Requirements

### Requirement: The engraving is drawn while the app loads
While the app loads, the axolotl and the pen pressed into the cover SHALL appear along the strokes of the drawing, the outline ending at the nib, by a clock of their own: no work of the app SHALL slow, stop or jump the drawing. When the app is ready the pen SHALL hurry along the rest of its way, in order, within 320 ms.

#### Scenario: The page's thread is busy
- **WHEN** loading keeps the page's main thread busy for a second while the ink is drawn
- **THEN** the ink goes on evenly

#### Scenario: Ready halfway through the drawing
- **WHEN** the app becomes ready while the outline is half drawn
- **THEN** the pen finishes the drawing in its order within 320 ms and the cover opens

### Requirement: A closed or opened notebook is still
After the cover has turned, and in the app's own closed cover once it is drawn, the app SHALL schedule no frames. The web page's closed cover MAY, until it goes and for at most 90 seconds, let a light pass over the engraving that only the browser's compositor draws.

#### Scenario: After the turn
- **WHEN** the cover has turned and the learner does nothing
- **THEN** no frame is scheduled

## ADDED Requirements

### Requirement: The cover turns smoothly
What the turn needs SHALL be made before it starts. On the web the browser's compositor SHALL turn the cover, so that no work of the app holds it up. Where the app turns it, it SHALL start only when frames come evenly or 700 ms have passed, and a late frame SHALL delay the turn, which SHALL NOT jump over the part that was not shown.

#### Scenario: Something heavy during the turn, on the web
- **WHEN** the page's main thread is busy while the cover turns
- **THEN** the cover turns on evenly

#### Scenario: Something heavy during the turn, in the iPad app
- **WHEN** a frame of the turn comes 300 ms late
- **THEN** the cover goes on from where it was last seen
