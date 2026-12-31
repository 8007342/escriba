# Spec Delta: Ink colours

## Purpose

Gives the learner more inks to choose from without changing how ink flows.

## ADDED Requirements

### Requirement: Sixteen inks shown as drops
The calligraphy page SHALL offer sixteen inks, each drawn as a drop of that ink, close together and ordered from the darkest to the lightest. The chosen ink SHALL be marked with the hand-drawn circle. No ink SHALL be red, green or amber, and every ink SHALL be readable on the paper.

#### Scenario: Choosing an ink
- **WHEN** the learner taps the lilac drop
- **THEN** the lilac drop is circled and the next stroke is lilac

#### Scenario: A stored ink
- **WHEN** a learner who chose "teal" before this change opens the app
- **THEN** teal is still the chosen ink

### Requirement: The strokes are left alone
Adding inks SHALL NOT change how any pen draws a stroke.

#### Scenario: The wide pen
- **WHEN** a stroke is drawn with the reed in blue-black
- **THEN** it is drawn exactly as before
