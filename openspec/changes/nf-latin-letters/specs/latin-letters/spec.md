# Spec Delta: Latin letters

## Purpose

Judges a single Latin letter the way a reader would: by whether it is that letter in some real hand, not by whether it copies one font.

## ADDED Requirements

### Requirement: Latin grading is measured on real ink
The test harness SHALL hold handwritten Latin letters by real people, with part of the writers held out, and every change to how Latin letters are judged SHALL report its share of right letters rejected and wrong letters accepted on the held-out writers. The harness SHALL test all 26 letters.

#### Scenario: The letters i and l
- **WHEN** the harness runs
- **THEN** i and l are among the letters tested

### Requirement: Latin letters are judged against real hands
A single letter of a Latin track SHALL be right when it is nearly the nearest letter among real people's letters and near enough in absolute terms. On the held-out writers this judge SHALL reject at most 6% of right letters and accept at most 1% of wrong ones; if it does not, it SHALL stay switched off and the earlier rule SHALL apply.

#### Scenario: A single-storey a
- **WHEN** a learner writes "a" with one storey, unlike the print model
- **THEN** the answer is right

#### Scenario: Another letter
- **WHEN** a learner writes "o" where "a" was asked
- **THEN** the answer is not legible

#### Scenario: Strokes in another order
- **WHEN** a learner writes a letter of up to three strokes in an unusual order or direction, and it is nearest to the letter asked
- **THEN** the answer is right

#### Scenario: A copy of the model
- **WHEN** a learner copies the model shown closely, in any strokes
- **THEN** the answer is right

#### Scenario: A mark left out
- **WHEN** a learner writes "e" where "é" was asked, or "é" where "e" was asked in French
- **THEN** the answer is not legible

### Requirement: Other scripts keep their judge
The verdicts, scores and marks of every other script SHALL NOT change, and the letters' data SHALL NOT be loaded for them.

#### Scenario: Cyrillic
- **WHEN** a learner writes a Cyrillic letter that looks like a Latin one
- **THEN** it is judged against its model, as before

### Requirement: The judge runs on the device
The judge SHALL run on the device without a network, and its data SHALL be loaded only when a Latin track is practised and SHALL be kept for offline use. The data's source and licence SHALL be credited.

#### Scenario: Offline
- **WHEN** a learner practises Spanish without a network after a first visit
- **THEN** letters are judged as usual

### Requirement: No correction against a model the letter does not follow
When a letter is right but does not fit any model form, the card SHALL show no error marks and SHALL NOT lay a model over the ink unless the learner asks.

#### Scenario: Own shape
- **WHEN** a right letter fits neither the print nor the cursive model
- **THEN** the tick is shown without error marks

### Requirement: Quality of a letter of one's own shape
Quality SHALL be scored against the accepted model form that fits the ink best. When none fits, only the features that need no model SHALL be scored: place on the line, size, smoothness, fluency and stroke width. A feature that was not measured SHALL NOT be praised, corrected or counted.

#### Scenario: Cursive against cursive
- **WHEN** a letter written in cursive fits the cursive model
- **THEN** its shape is scored against the cursive model

#### Scenario: Own shape
- **WHEN** a right letter fits no model form
- **THEN** its quality is the mean of the model-free features and it has no shape-match score
