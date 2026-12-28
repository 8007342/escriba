# Spec Delta

## Purpose

Learns, on the device, how a learner writes: which published form of each letter they use and their usual slant, size and proportions. Uses it to guide them toward a steadier version of their own hand. A mistake is never learned as style.

## ADDED Requirements

### Requirement: Evidence only from clear passes
The personal model SHALL learn only from attempts that passed the legibility gate with a clear margin, were not traced, and were not marked wrong by the learner. Failed attempts, narrow passes and traced letters SHALL NOT change it.

#### Scenario: A failed attempt teaches nothing
- **WHEN** an attempt fails the legibility gate
- **THEN** no count, centre or mean shape of the personal model changes

#### Scenario: Tracing teaches nothing
- **WHEN** the learner traces a letter over the model
- **THEN** the personal model does not change

### Requirement: Forms in use
For each letter the app SHALL keep how often the learner's evidence matched each published form, and SHALL treat a form as in use only after at least 5 evidence attempts with a clear majority. Recent attempts SHALL weigh more than old ones. The app SHALL name an inferred form to the learner once and ask whether to keep it. The learner's answer SHALL override the inference.

#### Scenario: Five clear attempts
- **GIVEN** the style teaches print т
- **WHEN** the learner writes т in the cursive form in five evidence attempts in a row
- **THEN** the cursive form is in use for т and the app asks "You write т like this. Keep it?"

#### Scenario: Mixed attempts
- **WHEN** four of five evidence attempts match the cursive form and one the print form
- **THEN** no form is in use yet and the guide is unchanged

#### Scenario: The learner says no
- **WHEN** the learner answers No to "Keep it?"
- **THEN** the guide returns to the style's form and the app stops inferring a form for that letter

### Requirement: Personal centres with their counts
For each script the app SHALL keep the learner's usual slant, size, aspect and baseline offset and how much each varies, from recent evidence. Each value SHALL carry the number of attempts behind it and SHALL be unavailable below a stated minimum. No default SHALL stand in for a missing value.

#### Scenario: Too little evidence
- **WHEN** a learner has ten evidence attempts in a script
- **THEN** no personal slant exists for that script, and features that need it say so

### Requirement: Personal guide from published forms
The model shown to the learner SHALL be built from published forms: the form in use for each letter, drawn at the learner's slant, size and aspect within the style's band. It MAY be pulled toward the learner's own mean shape of the same form by at most half. Shapes SHALL NOT be interpolated between different forms or unrelated fonts. A guide that does not itself pass the legibility gate clearly SHALL NOT be shown; the published reference is shown.

#### Scenario: Their form, their slant
- **GIVEN** the cursive form is in use for т and the learner's usual slant is 12°
- **WHEN** a copy card for т appears
- **THEN** the grey model is the cursive form at about 12°

#### Scenario: A blend that would not pass
- **WHEN** the blend of the reference and the learner's mean shape does not pass the gate clearly
- **THEN** the published reference is shown

### Requirement: The mean shape may not approach another letter
When the learner's mean shape of a form comes closer to a confusable than the published reference allows, the app SHALL stop updating that mean shape and SHALL tell the learner which two letters are growing alike.

#### Scenario: и and ш
- **WHEN** the learner's и drifts toward ш over many attempts
- **THEN** the mean shape of и is kept at its last good value and a note names и and ш

### Requirement: Derived, local and resettable
The personal model SHALL be stored only on the device, SHALL be rebuilt from stored attempts when the grader version changes, and SHALL be erased with "Erase all my data". The learner SHALL be able to reset the personal hand of one script without losing progress, and to switch learning off.

#### Scenario: Reset one script
- **WHEN** the learner resets their personal hand for Cyrillic
- **THEN** forms in use, centres and mean shapes for Cyrillic are gone, the guide shows the style's forms, and mastery is unchanged

#### Scenario: Learning switched off
- **WHEN** "learn my hand" is off
- **THEN** no personal model is updated or used, and every published form is still accepted
