# Spec Delta: Notebook tabs

## ADDED Requirements

### Requirement: Tabs on every page
The Scribbles label, the settings tabs and the practice modes SHALL stick out of the notebook's top edge on every page, in one order, each at least 44 points to touch on iPad and phone.

#### Scenario: From Alphabets
- **WHEN** a learner taps the Scribbles label on the Alphabets page
- **THEN** one page turns and a scribble is there

### Requirement: One turn
Going from any tab to any other SHALL be a single page turn, to the left or right by the pages' order. Tapping the open tab SHALL do nothing.

#### Scenario: Mix to letters
- **WHEN** "letters" is tapped on a card of the mix
- **THEN** the page turns once, forward, onto a letter

### Requirement: Nothing runs or is lost while a page turns
While a page turns no clock of a card or scribble SHALL run, and ink SHALL be kept. An open scribble or half-written card SHALL survive a visit to a settings tab.

#### Scenario: A scribble half written
- **WHEN** the learner writes on a scribble, opens the eye tab and goes back
- **THEN** the same scribble is there with its ink

### Requirement: Settings on single pages
Every choice of the former Quick Settings and calligraphy page SHALL be on a settings tab that fits one page at 1180x820, 820x1180, 656x944 and 390x844, written on the rules.

#### Scenario: On the iPad
- **WHEN** any settings tab is opened at one of these sizes
- **THEN** it has nothing to scroll

### Requirement: Left handed
A "left handed" tick SHALL move the side stickers to the left edge, turn the card's layout round, and be kept across restarts.

#### Scenario: Portrait
- **WHEN** it is ticked in portrait
- **THEN** the side stickers are on the left, the spiral on the right, and the top tabs where they were
