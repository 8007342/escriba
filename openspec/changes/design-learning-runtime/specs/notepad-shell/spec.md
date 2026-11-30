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
In portrait the notebook SHALL be shown folded back on itself, not as a rotated or shrunk landscape spread: one page, with the spiral running down its left edge, and a hint of the folded-under back half (its last page and the cover edge) peeking out behind the page's right and bottom edges. The section tabs SHALL stay slim, with labels running along the page edge.

#### Scenario: Phone portrait
- **WHEN** the app runs at 360×640
- **THEN** exactly one page is shown and the spiral sits on its left edge

#### Scenario: Tablet portrait
- **WHEN** the app runs at 800×1280
- **THEN** one page fills the screen, the spiral wraps round its left edge, and the folded-under back half shows just beyond its right and bottom edges

### Requirement: The notebook fills the screen
The desk, notebook and tabs SHALL scale to fill the available viewport at any size and aspect ratio, with no fixed-size or letterboxed notebook. The desk SHALL show only as a thin margin, just wide enough for the sticky tabs and the cover edge. The ruling SHALL grow with the page (about 21 lines per page, 24–60 px apart, and never wider than about a tenth of the page width), and the text, tabs and dog-ears SHALL grow with it.

#### Scenario: Laptop landscape
- **WHEN** the app runs at 1280×720 or 1920×1080
- **THEN** the two-page spread reaches within a thin margin of the left, top and bottom screen edges, and on the right leaves only the room of the sticky tabs, all of which are fully on screen

#### Scenario: Ultra-wide screen
- **WHEN** the app runs at 2560×1080
- **THEN** the spread is as wide as the screen allows, with no desk bands left and right of a fixed-ratio notebook

### Requirement: Sticky-tab navigation with page flips
Each top-level section (Practice, Alphabets, Languages, Progress, Settings) SHALL have a pastel sticky tab with a handwritten label on the page edge, partly tucked under the page. The current section's tab SHALL stick out further and look brighter. Choosing a tab or a dog-eared corner SHALL turn the page with a page-flip animation, which is skipped when the platform asks for reduced motion.

#### Scenario: Turning to a section
- **WHEN** the learner taps the "Alphabets" tab
- **THEN** a page turns over and the notebook lands on the Alphabets page, whose tab is shown as active

#### Scenario: Reduced motion
- **WHEN** reduce motion is on and the learner taps the "Progress" tab
- **THEN** the Progress page appears without a page-flip animation

### Requirement: Practice bookmarks
While Practice is open, the sticky notes on the top and bottom edges SHALL navigate the practice run, each with a handwritten label: "start" (top edge) turns to the run's first page, "so far" (top edge) to the run overview, and "now" (bottom edge) back to the active card, each with a page flip (skipped for reduced motion). The note of the open page SHALL stick out further.

#### Scenario: Looking back at the run
- **WHEN** the learner, writing a card, taps the "start" note
- **THEN** a page turns to the run's first page, and tapping "now" turns to the same card with its ink as it was

### Requirement: Run page order
The run's pages SHALL lie in the order start, so far, now: turning to "start" flips backward and to "now" forward. The Practice section tab SHALL always land on "now".

#### Scenario: Practice tab
- **WHEN** the run overview is open and the learner taps the Practice tab
- **THEN** the notebook turns to the active card

### Requirement: Bookmarks outside Practice
Outside Practice the top and bottom sticky notes SHALL stay unlabelled decoration that does nothing when tapped.

#### Scenario: Other sections
- **WHEN** the Alphabets page is open
- **THEN** the top and bottom notes carry no labels

### Requirement: Bookmarks in portrait
In portrait the practice bookmarks SHALL stay on the top and bottom edges of the single page, fully on screen and not overlapping. Each SHALL be a semantic button identified as `tab-practice-start`, `tab-practice-sofar` or `tab-practice-now`.

#### Scenario: Phone portrait
- **WHEN** Practice is open at 390×844
- **THEN** "start", "so far" and "now" are on screen, apart, and every run page opens without overflow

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
No page SHALL overflow at 1024×600, 1366×1024, 1280×720, 1920×1080, 800×1280, 390×844, 360×640 or 800×360, or at any width of 360 logical pixels or more. Long pages SHALL scroll with their rules; the practice writing page SHALL NOT scroll.

#### Scenario: Small landscape phone
- **WHEN** the app runs at 800×360 and every section is opened
- **THEN** no layout overflow occurs

### Requirement: Installable offline PWA
The web build SHALL be an installable Progressive Web App that works offline once loaded, with standalone display mode.

#### Scenario: Offline relaunch
- **GIVEN** the app was loaded once and installed
- **WHEN** it is relaunched with no network
- **THEN** it opens, and previously stored progress is available
