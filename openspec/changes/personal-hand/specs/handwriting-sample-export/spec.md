# Spec Delta

## Purpose

Lets a learner give handwriting samples to the project as a file they save and send themselves, so that the grader can be tested on real writing. Nothing is sent by the app.

## ADDED Requirements

### Requirement: Export only on request, to a file
Samples SHALL leave the app only when the learner opens the export page, agrees and saves a file. The app SHALL NOT upload samples, SHALL make no network request while exporting, and SHALL NOT remind the learner to share.

#### Scenario: Saving
- **WHEN** the learner completes the export
- **THEN** one file is saved on the device and no request carrying learner data is made

### Requirement: Plain consent before saving
Before saving, the page SHALL state in the learner's language: what the file contains and what it leaves out; that the app sends nothing and sharing is the learner's own act; that handwriting can be recognised by people who know it; that the samples are given to the public domain (CC0) and cannot be taken back once published; and that younger learners should ask a parent or guardian. The page SHALL NOT call the samples anonymous.

#### Scenario: Reading the page
- **WHEN** the learner opens the export page
- **THEN** all five statements are shown before any save control can be used

### Requirement: Explicit agreement
Saving SHALL be possible only after the learner ticks a box, unticked at the start, that gives the samples to the public domain (CC0).

#### Scenario: Box not ticked
- **WHEN** the learner has not ticked the CC0 box
- **THEN** the save button is disabled

### Requirement: Preview and removal
The page SHALL show how many samples per script will be saved and draw them, and SHALL let the learner remove single samples or a whole script before saving.

#### Scenario: Removing a script
- **WHEN** the learner removes Hebrew in the preview
- **THEN** the saved file has no Hebrew samples

### Requirement: What the file contains
The file SHALL start with a header naming the format and its version, the licence, the app and grader versions, the consent text shown, the pointer kind, and a random writer id that is new for each export. Each attempt SHALL carry the script, target, style, matched form, assistance level, the frame, the strokes in the lesson frame, the verdict with its scores, and the learner's own mark on the verdict when given.

#### Scenario: Header
- **WHEN** a file is saved
- **THEN** its first line names the format version, CC0, the grader version and a writer id not used before

### Requirement: Rejected attempts and optional timing
Rejected and disputed attempts SHALL be included in the file. Timing within an attempt SHALL be included only while the page's timing switch is on.

#### Scenario: A disputed rejection
- **GIVEN** the learner marked a rejected т as "was right"
- **WHEN** they export
- **THEN** the file holds that attempt with its failed verdict and the mark

#### Scenario: Timing off
- **WHEN** the learner turns off "include how fast I wrote"
- **THEN** the strokes carry no time values and the header says so

### Requirement: What the file never contains
The file SHALL NOT contain names, account or device identifiers, the user agent, the locale, dates or clock times, the profile, progress, free writing, or any text the learner typed. Two exports from the same device SHALL NOT share a writer id unless the learner asks for that.

#### Scenario: Two exports
- **WHEN** the learner exports twice
- **THEN** the two files carry different writer ids and nothing else that links them

#### Scenario: Free writing
- **WHEN** the learner has attempts from free-writing cards
- **THEN** none of them is in the file
