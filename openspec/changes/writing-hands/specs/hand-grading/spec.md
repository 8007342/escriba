# Spec Delta: Hand grading

## Purpose

Grades each attempt against the hand that was asked, recognises a correct letter written in another hand without failing it, and judges words by whether the hand joins. Adding a hand must not let more wrong letters pass.

## ADDED Requirements

### Requirement: The reference follows the hand asked
The model, the trace guide, the completion estimate and the grader's reference SHALL use the model of the hand the card asks for, for letters and for words. Quality notes SHALL use that model's style profile.

#### Scenario: Cursive card
- **WHEN** a card asks for cursive ש
- **THEN** the grey model, the trace guide and the reference are drawn in the cursive model

#### Scenario: Slant in cursive
- **WHEN** a legible cursive letter leans 15°
- **THEN** no note asks the learner to write upright

### Requirement: Look-alikes per hand
Each form of a letter SHALL list its own look-alikes, with a source. The competitors of an attempt SHALL be the other letters' forms in the hand asked.

#### Scenario: Cursive т
- **WHEN** the target is cursive т
- **THEN** cursive ш is among its look-alikes and print г is not

#### Scenario: Block and cursive differ
- **WHEN** the look-alikes of ס are read
- **THEN** block lists ם and cursive lists its own set

### Requirement: The assessment names the hand
The assessment SHALL name the hand of the form the attempt matched. The result SHALL NOT depend on the learner's earlier attempts or personal profile.

#### Scenario: Matched hand
- **WHEN** a clear cursive т is graded
- **THEN** the assessment names cursive, with an empty personal profile and with a full one

### Requirement: Right, other hand or not legible
An attempt SHALL be right when it matches the target's form in the hand asked. Otherwise it SHALL be not legible when another letter's form in the hand asked fits it at least as well as any form of the target in another hand. Otherwise it SHALL be "other hand" when it matches a form of the target in another hand above the legibility threshold by 0.05, with a lead of 0.05 over the best look-alike. Otherwise it SHALL be not legible.

#### Scenario: Clear cursive, print asked
- **WHEN** print т is asked and a clear cursive т is written
- **THEN** the result is "other hand" and names cursive

#### Scenario: A wrong letter wins
- **WHEN** print т is asked and the ink fits print м at least as well as cursive т
- **THEN** the result is not legible and names м

#### Scenario: Same shape in both hands
- **WHEN** a letter's class is same and it is written legibly
- **THEN** the result is right, whichever hand was asked

### Requirement: A hand does not weaken the gate
A pass SHALL use only the forms of the hand asked. A hand SHALL ship for a script only when the variant harness shows that wrong letters passed has not risen for that script, and that at most 2% of wrong letters are reported as "other hand". Above 2%, "other hand" SHALL be switched off for that script and such attempts SHALL be shown as not legible with the model.

#### Scenario: Harness before release
- **WHEN** Russian cursive is added
- **THEN** the harness report shows wrong letters passed for Russian print unchanged, and the share of wrong letters called "other hand"

#### Scenario: Over the limit
- **WHEN** 5% of wrong letters are called "other hand" for a script
- **THEN** that script reports such attempts as not legible

### Requirement: Words follow the hand
Whether a word is judged letter by letter SHALL depend on whether the hand asked joins, not on the script. In a hand that does not join, a word SHALL pass when each letter passes against its form in that hand. This replaces "Words of separate letters are judged letter by letter" of `practice-session` where it names scripts.

#### Scenario: Hebrew cursive word
- **WHEN** שלום is written in cursive with well-formed letters and uneven gaps
- **THEN** the word is legible

#### Scenario: Russian print word
- **WHEN** дом is asked in print
- **THEN** it is judged letter by letter, as before

### Requirement: Words in a joined hand
In a hand that joins, a word SHALL be judged against the whole word drawn in the model, after the letter-by-letter method was tried. A pen lift anywhere SHALL NOT be a fault. Marks above a letter MAY be written at any time.

#### Scenario: Russian cursive, joined
- **WHEN** дом is written in cursive in one stroke
- **THEN** it is judged against the joined word and can pass

#### Scenario: Russian cursive, lifted
- **WHEN** дом is written in cursive with a lift after each letter
- **THEN** the lifts are not a fault

### Requirement: Joined words ship only when measured
Written words in a joined hand SHALL be offered only when the word harness, with correct words drawn from the model, rejects at most 15% of them and passes no more wrong words than the script's first hand. Until then the hand SHALL offer letters and reading only.

#### Scenario: Bar not met
- **WHEN** the harness rejects 30% of correct Russian cursive words
- **THEN** no Russian word is asked in cursive, and cursive letters and reading cards are still offered

### Requirement: Order is shown, never judged, in a second hand
Stroke order and direction in a second hand SHALL be shown where a named source gives them and SHALL never fail an attempt.

#### Scenario: Hebrew cursive א
- **WHEN** cursive א is written legibly with its strokes in the other order
- **THEN** the attempt passes

### Requirement: Shape class is measured with the grader
The shape class of a letter in a second hand SHALL be computed by giving each hand's model glyph to the grader as an attempt against the other hand's reference: same when both pass clearly, new when both fail, near otherwise. The class SHALL be stored in the content. The content MAY overrule the computed class with a stated reason. A test SHALL fail when a stored class without a stated reason differs from the computed one.

#### Scenario: Computed and stored agree
- **WHEN** the class test runs for Russian
- **THEN** every stored class equals the computed class or carries a reason

#### Scenario: A new model font
- **WHEN** the model of a hand is replaced
- **THEN** the class test fails for every letter whose class changed

### Requirement: Hand content is sourced
Every hand SHALL name the source and licence of its model font, and every form SHALL name the source of its look-alikes. A font whose licence reserves its name SHALL be bundled unchanged. A hand without a recorded licence check SHALL NOT ship.

#### Scenario: Marck Script
- **WHEN** the font files are checked
- **THEN** Marck Script is byte-identical to its source file and its licence text is bundled

#### Scenario: Missing source
- **WHEN** a form lists look-alikes with no source
- **THEN** the content tool fails and names the letter
