# Spec Delta

## Purpose

Presents Escriba as a spiral-bound ruled notepad lying on a wooden desk, with colourful sticky notes as the navigation menu, on tablets and phones.

## ADDED Requirements

### Requirement: Notepad on a desk
The app SHALL render a wooden desk background with a notepad on top: white paper, thin light-blue horizontal ruled lines, one red vertical margin line near the left edge, and a metal spiral binding along the left edge.

#### Scenario: App opens
- **WHEN** the app is launched on any supported screen
- **THEN** the desk, the notepad paper, the ruled lines, the red margin line and the spiral binding are visible

### Requirement: Sticky-note navigation
The app SHALL show one colourful, slightly rotated sticky note per top-level section (Practice, Alphabets, Languages, Progress, Settings), and selecting a note SHALL show that section's page on the notepad.

#### Scenario: Switching sections
- **WHEN** the learner taps the "Progress" sticky note
- **THEN** the notepad shows the Progress page and the Progress note is shown as selected

### Requirement: Orientation-aware layout
In landscape the sticky notes SHALL sit along the right edge of the notepad. In portrait they SHALL move to a row above or below the notepad. No layout SHALL overflow at widths of 360 logical pixels or more.

#### Scenario: Portrait phone
- **WHEN** the app runs on a 360×640 portrait screen
- **THEN** the notes are arranged in a horizontal row and no overflow occurs

### Requirement: Installable offline PWA
The web build SHALL be an installable Progressive Web App that works offline once loaded, with standalone display mode.

#### Scenario: Offline relaunch
- **GIVEN** the app was loaded once and installed
- **WHEN** it is relaunched with no network
- **THEN** it opens, and previously stored progress is available
