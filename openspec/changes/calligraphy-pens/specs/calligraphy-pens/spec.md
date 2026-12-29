# Spec Delta: Calligraphy pens

## Purpose

The pen the learner writes with: its tip, hand and ink, the same for every script.

## ADDED Requirements

### Requirement: The reed writes every script
Every script SHALL be written with a broad nib unless the learner picks another tip. The nib SHALL have a fixed angle on the page for each model hand, and its width SHALL follow the size of the letters. This replaces the per-script brush kinds and the 55% width for fine pointers.

#### Scenario: A Latin letter
- **WHEN** a learner writes a Latin letter with the pen they start with
- **THEN** its stems are thick and its crossbars thin

#### Scenario: A small box
- **WHEN** the letters are smaller
- **THEN** the pen is finer in the same proportion

### Requirement: The learner's pen
A page behind a "calligraphy" note SHALL offer the writing hand, pressure, tilt, tip, tip size, ink colour and shimmer, and a place to try them. A choice SHALL apply at once to every writing slot and SHALL be kept with the profile.

#### Scenario: Another ink
- **WHEN** the learner picks sepia with gold and goes back to the card
- **THEN** the card is written in sepia with gold in it, and still is after a restart

#### Scenario: Pressure off
- **WHEN** pressure is off
- **THEN** pressing harder does not change the width of the line

### Requirement: Left hand
For a left hand the erasers SHALL be at the right of the slot and the actions at its right end, clear of the hand. The nib angle SHALL stay the same, because it belongs to the letters.

#### Scenario: Left-handed learner
- **WHEN** the learner picks the left hand
- **THEN** the erasers are right of the writing box

### Requirement: The pen never changes a grade
Tip, ink, shimmer, pressure and tilt SHALL change only what is drawn. The samples stored and graded SHALL stay raw.

#### Scenario: Same strokes, other pen
- **WHEN** the same samples are drawn with two pens
- **THEN** the stored strokes are the same

### Requirement: Shimmer is still
The sparkles of a finished part of a stroke SHALL keep their places while the stroke goes on and SHALL stay inside the ink. An idle page SHALL schedule no frames.

#### Scenario: A long stroke
- **WHEN** more samples are added to a stroke
- **THEN** the sparkles already shown do not move

### Requirement: Beta marks
A small red "beta" SHALL stand by a language no native writer has checked where it is practised or chosen, and by a stroke demo whose order rests on thin or divided evidence.

#### Scenario: A Telugu card
- **WHEN** a Telugu letter is asked for
- **THEN** "beta" stands in red after the line that asks for it
