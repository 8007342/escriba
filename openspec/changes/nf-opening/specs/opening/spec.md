# Spec Delta: Opening

## Purpose

Starts the app as a closed leather notebook that opens onto the learner's last exercise, without a loading screen.

## ADDED Requirements

### Requirement: Closed notebook on the first paint
The first thing painted SHALL be the closed leather notebook on the desk, drawn by the page itself before the Flutter engine has loaded. No loading text, spinner or progress bar SHALL be shown on an ordinary start. Until the cover picture arrives, the cover's shape SHALL be shown in the cover's colour.

#### Scenario: A first visit on a slow connection
- **WHEN** the page has loaded and the engine has not
- **THEN** the closed notebook is on the desk and nothing says "loading"

### Requirement: The closed notebook lies where the open one will
The closed notebook SHALL have the position, height, coils and desk of its half of the open notebook, in landscape and portrait on an iPad and on a phone, so that when the cover turns the pages, the spiral and the desk do not move.

#### Scenario: The cover turns in landscape
- **WHEN** the cover has turned
- **THEN** the right page and the spiral are where the closed notebook and its spiral were

### Requirement: The engraving is drawn while the app loads
While the app loads, the axolotl and the pen pressed into the cover SHALL appear along the strokes of the drawing, ending at the nib. The drawing SHALL never delay the opening: when the app is ready, what is not yet drawn SHALL appear within 150 ms. On a start ready within 400 ms the whole engraving SHALL be shown at once.

#### Scenario: Ready halfway through the drawing
- **WHEN** the app becomes ready while the outline is half drawn
- **THEN** the rest of the engraving appears within 150 ms and the cover opens

### Requirement: The cover opens onto the last exercise
When the content is ready the cover SHALL turn over the spiral in one movement and show the exercise last used: the card of the stored mode, or a scribble. It SHALL NOT land on another section. Speech and automatic checking SHALL start only when the turn has ended.

#### Scenario: Scribbles were open last
- **WHEN** the learner closed the app on a scribble and starts it again
- **THEN** the cover opens onto a scribble

### Requirement: Slow and failed starts
After 8 seconds without being ready the closed notebook SHALL show one handwritten slip saying the pages are still being fetched. When the engine or the data cannot be loaded the slip SHALL say so and a tap SHALL try again. The cover SHALL stay closed until the content is ready.

#### Scenario: The data does not open
- **WHEN** opening the learner's data fails
- **THEN** the cover stays closed, a slip says the notebook did not open, and a tap tries again

### Requirement: The cover is there offline
After a first visit the cover pictures SHALL be shown from the device without waiting for the network.

#### Scenario: A second start without a network
- **WHEN** the installed app starts offline
- **THEN** the closed notebook with its picture is in the first frame and the notebook opens

### Requirement: Opening with reduced motion
With reduced motion the engraving SHALL be shown whole, nothing SHALL be drawn on or glint, and the open notebook SHALL replace the closed one in one frame.

#### Scenario: Reduced motion
- **WHEN** the system asks for reduced motion and the app is ready
- **THEN** the open notebook is shown without a turn

### Requirement: A closed or opened notebook is still
While the cover is closed and its drawing is finished, and after the cover has turned, the app SHALL schedule no frames.

#### Scenario: After the turn
- **WHEN** the cover has turned and the learner does nothing
- **THEN** no frame is scheduled
