# Spec Delta

## Purpose

Presents Escriba as an open spiral notebook on a wooden desk. The learner uses the app the way they use a notebook: they turn pages with sticky tabs, tick hand-drawn boxes, cross things out and read handwritten notes. There are no conventional buttons, switches or dialogs.

## ADDED Requirements

### Requirement: Notebook on a desk
The app SHALL render a warm wooden desk with an open notebook on it: a dark navy cover peeking out around white pages, thin light-blue ruled lines, a thin red margin line near the left of each page, and the page-stack thickness on the outer edge. Everything SHALL be painted procedurally, with no copyrighted images.

#### Scenario: App opens
- **WHEN** the app is launched on any supported screen
- **THEN** the desk, the cover, the ruled pages with their red margin lines and the metal spiral binding are visible

### Requirement: Landscape spread with a centre spiral
In landscape the notebook SHALL lie open on a two-page spread, with the metal spiral (silver wire coils through punched holes) running down the middle between the pages.

#### Scenario: Tablet landscape
- **WHEN** the app runs at 1366×1024
- **THEN** two pages are shown side by side and the spiral is centred on the line where they meet

### Requirement: Portrait single page with a left spiral
In portrait the notebook SHALL show one page, with the spiral running down its left edge.

#### Scenario: Phone portrait
- **WHEN** the app runs at 360×640
- **THEN** exactly one page is shown and the spiral sits on its left edge

### Requirement: Sticky-tab navigation with page flips
Each top-level section (Practice, Alphabets, Languages, Progress, Settings) SHALL have a pastel sticky tab with a handwritten label on the page edge, partly tucked under the page. The current section's tab SHALL stick out further and look brighter. Choosing a tab or a dog-eared corner SHALL turn the page with a page-flip animation, which is skipped when the platform asks for reduced motion.

#### Scenario: Turning to a section
- **WHEN** the learner taps the "Alphabets" tab
- **THEN** a page turns over and the notebook lands on the Alphabets page, whose tab is shown as active

#### Scenario: Reduced motion
- **WHEN** reduce motion is on and the learner taps the "Progress" tab
- **THEN** the Progress page appears without a page-flip animation

### Requirement: Handwritten text on the rules
Interface text SHALL be set in a bundled handwriting font (SIL OFL, subsetted, licence shipped) with a legible fallback, and SHALL sit on the ruled lines: baselines on rules, wrapped lines on the following rules. Native-script text SHALL use a configurable font for its script.

#### Scenario: Labels on the lines
- **WHEN** a page lists several labels one under the other
- **THEN** each label's baseline lies on a ruled line and consecutive labels are one or more whole lines apart

### Requirement: Selection by handwritten ticks and circles
Choices SHALL be made by ticking a hand-drawn box, by tapping it or by drawing a mark in it with a pen or finger; scribbling over a ticked box or tapping it SHALL untick it. A single choice among several MAY be made by circling it. No conventional checkbox, switch or radio button SHALL be used.

#### Scenario: Ticking with the pen
- **WHEN** the learner draws a ✓ inside the empty box next to "Deutsch"
- **THEN** the box shows a handwritten tick and Deutsch is selected

#### Scenario: Scribbling out a tick
- **WHEN** the learner scribbles back and forth over a ticked box
- **THEN** the tick is removed and the option is deselected

### Requirement: Removal by crossing out
Items SHALL be removed or deselected by drawing a line through them, shown as an animated hand-drawn strike-through that can be undone. Gesture marks SHALL be recognised only inside their own control, so they never interfere with the writing area.

#### Scenario: Crossing out an item
- **WHEN** the learner draws a horizontal line through a list item
- **THEN** the item is struck through by hand and treated as removed

### Requirement: Destructive actions need a cross-out and a tick
A destructive action, such as erasing all local data, SHALL require two notebook gestures and no dialog: the learner crosses the item out, and then ticks a "yes, really" box that appears only after the cross-out. Crossing out alone SHALL NOT perform the action.

#### Scenario: Erasing data
- **WHEN** the learner crosses out "Erase all my data" and then ticks "yes, really"
- **THEN** all local data is erased and a red-pen note confirms it

#### Scenario: Cross-out alone
- **WHEN** the learner only crosses out "Erase all my data"
- **THEN** nothing is erased and the "yes, really" box is shown

### Requirement: Orientation-aware layout without overflow
No page SHALL overflow at 1024×600, 1366×1024, 360×640 or 800×360, or at any width of 360 logical pixels or more. Long pages SHALL scroll with their rules; the practice writing page SHALL NOT scroll.

#### Scenario: Small landscape phone
- **WHEN** the app runs at 800×360 and every section is opened
- **THEN** no layout overflow occurs

### Requirement: Installable offline PWA
The web build SHALL be an installable Progressive Web App that works offline once loaded, with standalone display mode.

#### Scenario: Offline relaunch
- **GIVEN** the app was loaded once and installed
- **WHEN** it is relaunched with no network
- **THEN** it opens, and previously stored progress is available
