# Spec Delta: Either hand

## Purpose

Lets a learner who already writes cursive use it from the first card, and a learner who prints go on printing.

## ADDED Requirements

### Requirement: Either hand from the first card
For a script with a print and a cursive hand, an answer legible in either hand SHALL be right on any card from the first one, for adult and child profiles, for letters and for words. No number of letters, share of cards or earlier progress SHALL be needed before the other hand is accepted, and no retry SHALL be asked because of the hand.

#### Scenario: Cursive on the first card
- **WHEN** a new learner of Russian writes the first letter asked in cursive
- **THEN** the answer is right

#### Scenario: A child
- **WHEN** a child profile writes a Hebrew letter in cursive on a card that showed the block form
- **THEN** the answer is right

### Requirement: The hand written gets the credit
An answer SHALL be recorded for the hand it was written in. Wherever the app asks whether a letter is known, the letter SHALL count by the better of its hands.

#### Scenario: Words open
- **WHEN** three letters are acquired, two in print and one in cursive
- **THEN** words made of those three letters are offered

### Requirement: The model follows the learner's hand
By default the model shown SHALL be in the hand the learner writes: after two answers in a row in the other hand, the following cards of that script SHALL show that hand. A tag on the card SHALL name the hand of the model from the first card, and a tap on it SHALL switch the hand and keep that choice.

#### Scenario: Two cursive answers
- **WHEN** a learner answers two print cards of Russian in cursive
- **THEN** the next Russian card shows its model in cursive

### Requirement: Latin has a cursive hand
Latin tracks SHALL have a cursive hand with an openly licensed joined school hand as its model, loaded only when a Latin track is learned.

#### Scenario: Spanish
- **WHEN** a learner of Spanish switches the tag to cursive
- **THEN** the spot and the box show the word in a joined school hand

### Requirement: A doubtful joined word counts for nothing
A Latin word written joined up SHALL be right when every stretch of it clearly fits the model. When a stretch is doubtful, the app SHALL give no verdict: it asks the learner to compare the ink with the model, counts and stores nothing, and does not ask the word again in that session unless the learner writes it again on the same card.

#### Scenario: A doubtful stretch
- **WHEN** a joined word fits its model but one stretch only loosely
- **THEN** the learner is asked to compare it with the model, and no progress or schedule changes

#### Scenario: Clear joined writing
- **WHEN** a joined word follows its model all along
- **THEN** it is right and counts like any other

### Requirement: The hand never changes the verdict
Which hand was written SHALL choose the model shown and where progress is recorded. It SHALL NOT make an answer right that is not legible, and it SHALL NOT make a legible answer wrong.

#### Scenario: A look-alike in the other hand
- **WHEN** the ink fits another letter of the script at least as well as the target in either hand
- **THEN** the answer is not legible
