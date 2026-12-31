## ADDED Requirements

### Requirement: Offer to share an excellent scribble
After an excellent ("woah") answer on a Scribble the app SHALL show a share icon beside the lifted corner for at least 6 seconds before any automatic page turn. It SHALL NOT show it after any other answer.

#### Scenario: A woah with NextScribble on Slow
- **WHEN** the learner's answer on a Scribble is judged excellent
- **THEN** the share icon appears, and the page does not turn by itself for at least 6 seconds

#### Scenario: A plain pass
- **WHEN** the answer is right but not excellent
- **THEN** no share icon appears

### Requirement: A ready postcard
Tapping the icon SHALL show a picture of that scribble with the learner's own strokes and ink in the blank, "Grab a stylus!" and `https://escriba.tlatoani.net`, together with a one-liner the learner can swap. The picture SHALL hold no name, date or progress data.

#### Scenario: The postcard opens
- **WHEN** the learner taps the share icon
- **THEN** the picture, a one-liner and the ways to share that this browser supports are shown

### Requirement: Only the learner shares
The picture SHALL be made on the device and SHALL leave it only through the learner's tap on share, copy or save. The app SHALL NOT send it to any server.

#### Scenario: The learner closes the postcard
- **WHEN** the learner closes the postcard or cancels the system's share sheet
- **THEN** nothing has been sent and the scribble is still there
