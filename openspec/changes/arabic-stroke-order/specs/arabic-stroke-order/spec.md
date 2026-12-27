# Spec Delta

## Purpose

Shows learners how Arabic letters and words are written: where the pen starts, which way it runs, what is one stroke and when the dots come, without making stroke order a reason to fail.

## ADDED Requirements

### Requirement: Sourced references only
Every Arabic letter form's reference strokes SHALL name the published sources for their order and direction, and the app SHALL show them only when at least two independent sources agree. Where schools differ, one version SHALL be taught and the others recorded. A form or word without such strokes SHALL behave as before: model, trace and shape grading, no demo.

#### Scenario: Form without agreeing sources
- **WHEN** a card asks for a letter whose strokes have fewer than two agreeing sources
- **THEN** no demo or stroke hint is offered and the card is graded by shape and dots

### Requirement: Stroke-order demo for Arabic letters
A letter card with sourced strokes SHALL offer the demo and, at the trace level, the next-stroke hint, drawn on the grey model with numbered starts and direction.

#### Scenario: Watching ج
- **WHEN** the learner asks "show me" on ج
- **THEN** the body is drawn from its top left and the dot is drawn last

### Requirement: Words written piece by piece
A word's demo SHALL draw its connected pieces from right to left, each as one continuous stroke, and then the late strokes, dots and marks from right to left.

#### Scenario: Two pieces
- **WHEN** the demo of باب plays
- **THEN** با is drawn as one stroke, then ب, then the two dots

### Requirement: Letters in the order that opens words
Arabic letters SHALL be introduced by shape family in this order: ا ب ت ن ي ث; د ر و ز ذ; ل م لا ء ك ه; then ج, س, ص, ط, ع and ف with their families; then ة ى. Joined forms SHALL be taught inside words, never as a table of four forms.

#### Scenario: First joined word
- **WHEN** a beginner has acquired the first three letters
- **THEN** a word with a join, such as باب, is offered within the first twenty cards

### Requirement: New joined shapes are traced first
A new Arabic word holding a letter form the learner has never written legibly in another word SHALL start at trace, then copy, then recall. A word whose forms are all known, and any word for a learner whose word level is above the first words, SHALL start at recall.

#### Scenario: A shape not met before
- **WHEN** ي has only been written alone and بيت is new
- **THEN** the first card of بيت is a trace

#### Scenario: Nothing new
- **WHEN** every joined form of a new word was already written in other words, or none of its letters join, as in ورد
- **THEN** its first card is a recall

### Requirement: Movement hints
At trace and copy an Arabic card SHALL show one hint of at most two lines about the movement, in the place the feedback takes after the check. Hints SHALL use habits every writer of Latin letters has (dotting an i, one joined line, the pen lifting) without requiring cursive, and SHALL NOT claim that the movements themselves are those of cursive.

#### Scenario: A word in two pieces
- **WHEN** باب is traced
- **THEN** the hint says there are two pieces, that the pen lifts after ا and that the dots come last

### Requirement: Pieces are visible in the model
The model of an Arabic word on the card and beside the slot SHALL draw its connected pieces in alternating inks. A fully joined word SHALL be in one ink.

#### Scenario: Reading the lifts
- **WHEN** the learner copies باب
- **THEN** با and ب are in different inks

### Requirement: Order notes never fail an attempt
Stroke order and direction SHALL NOT change the legibility of an Arabic attempt. A legible attempt SHALL get at most one order note, and pen lifts within a connected piece and dots written after each piece or after the whole word SHALL NOT be noted.

#### Scenario: Letters lifted apart
- **WHEN** the learner writes the letters of بيت with a pen lift between each, then the dots
- **THEN** the attempt is legible and has no order note

#### Scenario: Backwards stroke
- **WHEN** the learner writes ا from the bottom up and it matches the model
- **THEN** the attempt is legible with the note that the stroke starts at the top
