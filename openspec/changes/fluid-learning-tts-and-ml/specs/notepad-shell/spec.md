# Spec Delta: Notepad Shell — physical writing size

## ADDED Requirements

### Requirement: Physical writing size by input
The lesson box SHALL have a physical size in millimetres (at 96 logical px per inch) chosen by input class and the learner's writing size (`auto`, `small`, `medium`, `large`), instead of growing with the page. Manual fine pointer (stylus, mouse) sizes SHALL remain 22 / 30 / 42 mm. Finger sizes SHALL remain 30 / 42 mm / fills the slot. `auto` (default) SHALL be 37.5 mm for a fine pointer and `large` for a finger.

#### Scenario: Laptop with a stylus
- **WHEN** a learner practises at 1280×720 or 1440×900 with a stylus or mouse and the default writing size
- **THEN** the lesson box is 37.5 mm (≈142 logical px) tall

#### Scenario: Phone with a finger
- **WHEN** a learner practises at 390×844 or 844×390 with a finger and the default writing size
- **THEN** the lesson box fills the slot exactly as before

#### Scenario: Tablet portrait
- **WHEN** a learner practises at 800×1280 with a fine pointer
- **THEN** the lesson box is 37.5 mm tall with the default writing size

### Requirement: Fine pointer brush width
Fine pointer pen brushes SHALL use 55% of their nominal width. Coarse pointer brush widths SHALL remain unchanged, and manual writing size options SHALL retain their existing dimensions.

#### Scenario: Fine pointer pen stroke
- **WHEN** a learner writes with a stylus or mouse
- **THEN** the pen brush uses 55% of its nominal width

#### Scenario: Finger stroke
- **WHEN** a learner writes with a finger
- **THEN** the brush width remains unchanged

### Requirement: Input class detection
The input class SHALL be what the learner last wrote with (touch is coarse; pen and mouse are fine), else the platform's primary pointer (`pointer: coarse` media query), else a screen whose shortest side is under 600 logical px counts as a finger.

#### Scenario: Pointer media query
- **WHEN** nothing has been written yet and the browser reports `pointer: coarse`
- **THEN** the finger sizes apply

### Requirement: The pen tip fits the letters

The pen tip SHALL follow the size of the letters being written, so that small boxes and long words get a finer tip. Arabic SHALL be written with a broad nib whose edge angle and proportions match the model font, and a tap with it SHALL leave a square dot. The nib angle is fixed on the page and SHALL NOT depend on the writing hand.

#### Scenario: A smaller box
- **WHEN** the learner chooses a smaller writing size, or a word is long enough to shrink its letters
- **THEN** the tip is finer in the same measure or stays at its usual fine size

#### Scenario: Arabic strokes
- **WHEN** the learner writes a line along the baseline and then an alif
- **THEN** the line is about twice as thick as the alif, for either hand

### Requirement: The writing box stays put

The writing box SHALL keep its place and size on screen for the whole card: when the model is hidden at pen-down, when a hint, translation or verdict appears, and when the ink is reset. From card to card its top-left corner SHALL stay the same for the same page size, and letters SHALL share one box size for the same input and size setting. In portrait the prompt SHALL have a reserved area above the box whose height depends only on the page's size, with room for longer words, examples and pictures.

#### Scenario: Covering a deep letter
- **WHEN** the learner puts the pen down on a cover-write-compare card for ج and the model is hidden
- **THEN** the box does not move and the ink lands under the pen

#### Scenario: Verdict on a recall card
- **WHEN** the learner writes م from memory and the model reappears with the verdict
- **THEN** the box, the ink and the marks on it stay where they were

### Requirement: Slots on the rules around the cell
A writing slot SHALL take whole ruled lines around the cell (rounded up, at least two) so rows below stay on the rules; spare lines stay ruled.

#### Scenario: Smaller cell, fewer lines
- **WHEN** the cell is 30 mm on a laptop
- **THEN** the slot is a few ruled lines tall and the page's other rows keep their rules

### Requirement: Writing size in Quick Settings
Quick Settings SHALL offer the writing size (`auto`, `small`, `medium`, `large`), stored in the learner's settings.

#### Scenario: Choosing a size
- **WHEN** a learner circles "small" under writing size in Quick Settings
- **THEN** the next empty lesson box is 22 mm (stylus) or 30 mm (finger) tall

### Requirement: Grading independent of the cell size
Grading SHALL give the same verdict for the same attempt at any cell size: reference glyphs are laid out at one canonical size and compared on the normalised 64×64 grid.

#### Scenario: Same verdict at any size
- **WHEN** the variant harness grades the same attempts in a 200 px and a 113 px cell
- **THEN** every verdict is the same
