# Spec Delta: Ink colours

## Purpose

Gives the learner more inks to choose from without changing how ink flows.

## ADDED Requirements

### Requirement: Sixteen inks shown as squiggly lines
The calligraphy page SHALL offer sixteen inks, each shown as a squiggly line written in that ink with the learner's own tip, close together and ordered from the darkest to the lightest. The chosen ink SHALL be marked with the hand-drawn circle. No ink SHALL be red, green or amber, and every ink SHALL be readable on the paper.

#### Scenario: Choosing an ink
- **WHEN** the learner taps the lilac line
- **THEN** the lilac line is circled and the next stroke is lilac

#### Scenario: A stored ink
- **WHEN** a learner who chose "teal" before this change opens the app
- **THEN** teal is still the chosen ink

### Requirement: Drops show the chosen ink with each accent
Below the inks, "a drop of:" SHALL show one drop for every accent (none, gold, silver, rose). Every drop SHALL be of the chosen ink with that accent in it, and the accents SHALL be easy to tell apart. The chosen accent SHALL be circled.

#### Scenario: Another ink
- **WHEN** the learner chooses the mint line
- **THEN** all the drops turn mint: plain, with gold, with silver and with rose

#### Scenario: Another accent
- **WHEN** the learner taps the drop with gold
- **THEN** it is circled and the next stroke is the chosen ink with gold in it

### Requirement: The strokes are left alone
Adding inks SHALL NOT change how any pen draws a stroke.

#### Scenario: The wide pen
- **WHEN** a stroke is drawn with the reed in blue-black
- **THEN** it is drawn exactly as before
