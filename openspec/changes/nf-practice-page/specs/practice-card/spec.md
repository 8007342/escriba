# Spec Delta: Practice card

## Purpose

Lays out a practice card so that what to write is always said in one place, and nothing to tap or read lies under the writing hand.

## ADDED Requirements

### Requirement: One spot says what to write
Every practice card SHALL show what to write in one highlighted spot directly above the writing box, sharing the box's edge, in the same position, size and style on every kind of card. On a copy card the spot SHALL show the exact letter or word in the model font of the hand asked. On a memory card it SHALL show the clue: the sound, the name, the meaning or a picture. No other element of the page SHALL use the spot's highlight. Tapping the spot SHALL speak it when speech is available.

#### Scenario: A copy card and a memory card
- **WHEN** a copy card for a word is followed by a memory card for a word of the same length
- **THEN** the spot's rectangle is the same on both, the first shows the word and the second shows its clue

#### Scenario: Hearing it
- **WHEN** the learner taps the spot on a card whose language has a voice
- **THEN** the letter or word is spoken and nothing else changes

### Requirement: Cards are grouped in themes
Every card SHALL belong to one theme by what it asks for: a letter, a word, by ear, by name, by meaning, by picture, first letter, or read it. The theme SHALL set the title of the card and the colour of the spot's highlight, and all themes SHALL use one sharpie title style, the same controls and the same fonts.

#### Scenario: A word asked by its picture
- **WHEN** a word is asked from memory and a picture exists for its meaning
- **THEN** the title reads "by picture" and the spot shows the picture

### Requirement: Controls beside the box
The check, the eraser and the hint toggle SHALL be small icons without text in a rail beside the writing box, on its right for a right hand. After the check the first icon SHALL be "next" and the third SHALL show or hide the model on the attempt. Each icon SHALL have a tap area of at least 44 by 44 px and a spoken label. No tap area of the rail SHALL reach lower than three quarters of the box's height.

#### Scenario: After the check
- **WHEN** an attempt has been checked
- **THEN** the first icon is "next", in the place where "check" was

### Requirement: Nothing under the palm
Below the writing box the page SHALL hold no control and no text except the lift hint. The verdict, its notes, the movement hint and the tally SHALL be above the box.

#### Scenario: A verdict arrives
- **WHEN** an attempt is checked while the hand rests under the box
- **THEN** the verdict and its notes appear above the spot and the box does not move

### Requirement: A hint found by lifting the hand
Under the box the card SHALL show one faint pencil line chosen by the theme: a name and romanization, a meaning, an emoji, a word that uses the letter, or the first letters of the word followed by one underscore per letter left. It SHALL be present from the first frame of the card and SHALL NOT count as help.

#### Scenario: A word asked by meaning
- **WHEN** a five-letter word is asked by its meaning
- **THEN** the line under the box shows its first two letters and three underscores

### Requirement: The page mirrors for a left hand
For a left hand the box SHALL sit at the right end of the text column with the rail at its left, and the spot and the lift hint SHALL share the box's right edge. The nib angle SHALL NOT change.

#### Scenario: Left hand
- **WHEN** the pen is set to the left hand
- **THEN** the rail is left of the box and no control lies right of or below the box

### Requirement: The card fits three screens
The card SHALL keep these rules on an iPad in landscape and in portrait and on a phone in portrait, without overlap and without scrolling.

#### Scenario: Phone
- **WHEN** a word card is shown at 390 by 844
- **THEN** title, notes strip, spot, box, rail and lift hint are all visible and none overlaps another
