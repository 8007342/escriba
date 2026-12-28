# Spec Delta

## Purpose

Lets a letter be written in more than one published way, and keeps the legibility verdict independent of anything the app has learned about the learner.

## ADDED Requirements

### Requirement: Several accepted forms per letter
A letter MAY have several published forms, each with a named source, a reference and its own confusables. An attempt SHALL be legible when it matches any form of the target and no confusable of that form or other letter fits it at least as well. Which forms are accepted SHALL NOT depend on the active style, on the learner's earlier attempts or on the personal profile. A form without a named source SHALL NOT be accepted.

#### Scenario: Another hand passes at the first attempt
- **GIVEN** the style teaches print т and the content also publishes school-cursive т
- **WHEN** a new learner writes a clear school-cursive т
- **THEN** the verdict is legible and the assessment names the cursive form

#### Scenario: A form of another letter still fails
- **GIVEN** the target is cursive т
- **WHEN** the learner writes a clear cursive ш
- **THEN** the verdict is not legible

#### Scenario: Forms ship only when they do not weaken the gate
- **WHEN** forms are added to a script
- **THEN** the variant harness shows no rise in wrong letters accepted for that script before the forms are released

### Requirement: Legibility ignores the personal profile
The legibility verdict SHALL depend only on the attempt, the target, the frame, the content and the grader version. No personal data (forms in use, personal centres, mean shapes, earlier attempts, preference weights) SHALL raise or lower it. A recogniser SHALL NOT turn a failed verdict into a pass with a score that the learner's earlier attempts contributed to.

#### Scenario: Same verdict with and without a profile
- **WHEN** the same attempt is graded with an empty personal profile and with a full one
- **THEN** both verdicts and both matched forms are the same

#### Scenario: A repeated mistake stays a mistake
- **GIVEN** the learner has written the same wrong shape for a letter twenty times
- **WHEN** they write it again
- **THEN** the verdict is not legible, as it was the first time

### Requirement: Quality by consistency
For a legible attempt, the size, aspect, baseline and slant scores SHALL measure closeness to the learner's own usual value, limited to the style's acceptable band, with the style's fixed tolerance. They SHALL NOT measure distance from one font's glyph once a personal value exists. The tolerance SHALL NOT widen with the learner's own spread. Without enough evidence for a personal value, a single letter SHALL receive no consistency score for that feature.

#### Scenario: A steady slanted hand
- **GIVEN** a cursive style whose band allows slant from −5° to 30°, and a learner whose letters lean 15° steadily
- **WHEN** they write a legible letter at 15°
- **THEN** the slant score is high and no note asks them to write upright

#### Scenario: Steadily outside the band
- **GIVEN** a learner whose letters all sit well below the line
- **WHEN** they write a legible letter below the line
- **THEN** the baseline score is low and the note points to the line

### Requirement: Consistency inside a word
A legible word SHALL be scored for the consistency of its own letters (height, slant, baseline, gaps) and SHALL need no history.

#### Scenario: First word, no history
- **WHEN** a new learner writes a legible word whose letters vary widely in height
- **THEN** the feedback notes the uneven height, and nothing claims to know their usual size
