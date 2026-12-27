# Spec Delta

## Purpose

Shows learners how Arabic letters and words are written: where the pen starts, which way it runs, what is one stroke and when the dots come, without making stroke order a reason to fail.

## ADDED Requirements

### Requirement: Reviewed references only
Every Arabic letter form's reference strokes SHALL carry the approval of a person who writes Arabic before the app shows them. A form or word without approved strokes SHALL behave as before: model, trace and shape grading, no demo.

#### Scenario: Form not reviewed yet
- **WHEN** a card asks for a letter whose strokes are not approved
- **THEN** no demo or stroke hint is offered and the card is graded by shape and dots

### Requirement: Stroke-order demo for Arabic letters
A letter card with approved strokes SHALL offer the demo and, at the trace level, the next-stroke hint, drawn on the grey model with numbered starts and direction.

#### Scenario: Watching ج
- **WHEN** the learner asks "show me" on ج
- **THEN** the body is drawn from its top left and the dot is drawn last

### Requirement: Words written piece by piece
A word's demo SHALL draw its connected pieces from right to left, each as one continuous stroke, and then the late strokes, dots and marks from right to left.

#### Scenario: Two pieces
- **WHEN** the demo of باب plays
- **THEN** با is drawn as one stroke, then ب, then the two dots

### Requirement: Order notes never fail an attempt
Stroke order and direction SHALL NOT change the legibility of an Arabic attempt. A legible attempt SHALL get at most one order note, and pen lifts within a connected piece and dots written after each piece or after the whole word SHALL NOT be noted.

#### Scenario: Letters lifted apart
- **WHEN** the learner writes the letters of بيت with a pen lift between each, then the dots
- **THEN** the attempt is legible and has no order note

#### Scenario: Backwards stroke
- **WHEN** the learner writes ا from the bottom up and it matches the model
- **THEN** the attempt is legible with the note that the stroke starts at the top
