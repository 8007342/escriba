# Spec Delta: Ink Capture — touch alignment on every device

## ADDED Requirements

### Requirement: Ink lands under the pointer
Ink SHALL be recorded at the pointer's position relative to the writing surface (`localPosition`), so a stroke's first sample is drawn exactly where the pen or finger touched, with no learned, calibrated or per-device offset (a personal-hand adaptation never shifts ink, and never applies to touch input).

#### Scenario: Touch at a known global point
- **WHEN** a learner touches a known global point inside the lesson box, with or without a 47 px top safe-area inset
- **THEN** the ink sample maps back to that same global point

#### Scenario: Stylus on desktop is unaffected
- **WHEN** a learner writes with a stylus or mouse on a desktop browser
- **THEN** the ink is under the pen tip as before

### Requirement: The writing surface does not move under the pen
The writing slot SHALL NOT move or resize while a stroke is in progress or while ink is on the slot. State that changes on pen-down (Cover-Write-Compare covering the model, the input class used for the writing size) SHALL NOT change the slot's position or size until the slots are empty again.

#### Scenario: Cover-Write-Compare and the collapsed known slot
- **WHEN** the learner puts the pen down on a Cover-Write-Compare card, with the known slot collapsed or shown
- **THEN** the slot does not move and the ink is under the pen

#### Scenario: First touch on a laptop
- **WHEN** the first stroke on a laptop is written with a finger (the input class changes to coarse)
- **THEN** the lesson box keeps its size until the slot is empty

### Requirement: Web viewport keeps touches aligned
The web page SHALL keep `viewport-fit=cover`, `initial-scale=1`, `maximum-scale=1` and `user-scalable=no` in effect after the Flutter engine replaces the page's viewport tag at start-up, SHALL undo any window scroll or visual-viewport offset, and SHALL keep the notebook inside the safe area. Without this, an installed iOS app with a translucent status bar draws under the status bar while touches are reported below it, about 1 cm low.

#### Scenario: Finger on an iPhone home-screen app
- **WHEN** a learner touches the lesson box with a finger on an iPhone, in Safari or the installed app, portrait or landscape
- **THEN** the ink starts exactly under the finger, not below it

#### Scenario: The engine replaces the viewport tag
- **WHEN** the Flutter engine starts and writes `width=device-width, initial-scale=1.0, maximum-scale=5.0`
- **THEN** the page puts back `viewport-fit=cover`, `maximum-scale=1` and `user-scalable=no` on that tag
