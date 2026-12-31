# feedback-notes

## ADDED Requirements

### Requirement: One sentence that says what to do
After a check the app SHALL show at most one note. The note SHALL say what was seen and what to do, in at most 72 characters and two lines at every size.

#### Scenario: A part is missing
- **WHEN** an attempt fails and a part of the model has no ink
- **THEN** one red sentence says so and tells the learner to add the dashed part, and that part is drawn dashed on the ink

#### Scenario: No cause is sure
- **WHEN** an attempt fails and no specific note has the evidence it needs
- **THEN** the note says that it does not look right yet and to compare it with the model, and the model is shown on the ink with no other mark

### Requirement: Colour on the ink
Every mark SHALL have the colour of its note: red pen for errors, yellow highlighter for something to improve, green highlighter for progress. A passed attempt SHALL have no red.

#### Scenario: A long word with two small errors
- **WHEN** two letters of a ten letter word fail
- **THEN** both places are marked in red, the one the sentence is about more strongly

#### Scenario: Joined writing
- **WHEN** a stretch of a joined word fails
- **THEN** the stretch is marked and the sentence says "the marked part", never a letter

### Requirement: Earned praise
Green SHALL be shown for progress the grader can show, and never beside a red note.

#### Scenario: The fault of the last note is gone
- **WHEN** the next attempt at the same item passes and the fault named last time is clearly gone
- **THEN** a green sentence says what is right now and the place is marked in green

### Requirement: Silence under the bar
A note SHALL be shown only if, measured on the harness, it is true often enough when it fires: 90 % for red, 80 % for yellow, 95 % for a named look-alike.

#### Scenario: A note under its bar
- **WHEN** a kind of note was measured below its bar
- **THEN** it is never shown and the next candidate or the catch-all takes its place

### Requirement: The verdict is unchanged
Feedback SHALL NOT change whether an attempt passes.

#### Scenario: Before and after
- **WHEN** the harness is graded before and after this change
- **THEN** every verdict and match score is the same

### Requirement: The same notes on both pages
The practice page and the page of Scribbles SHALL show the same note and marks for the same assessment.

#### Scenario: A word failed on a scribble
- **WHEN** the word in a scribble's gap fails
- **THEN** the sentence and marks are those the practice card would show
