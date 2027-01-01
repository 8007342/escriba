# Reading mode

## ADDED Requirements

### Requirement: Scribbles are read, not graded
Asked with `forReading`, the graders SHALL say beside `legible` whether the ink is `readable`: complete, and the word asked rather than any other. Ink that is legible SHALL be readable. Without `forReading` the verdict SHALL NOT change.

#### Scenario: Ugly and right
- **WHEN** every letter of the asked word is there but its sizes, its line or its shapes are too rough to pass
- **THEN** the verdict is readable and not legible, and keeps its marks
- **AND** it names no other word and no missing part

#### Scenario: Unfinished
- **WHEN** a letter or the end of the word is missing
- **THEN** the verdict is not readable

#### Scenario: Another word
- **WHEN** the ink fits another word better, with one letter changed, added or left out
- **THEN** the verdict is not readable

#### Scenario: Joined words
- **WHEN** a joined word is doubtful to the strict grader and reads well
- **THEN** it is readable, and the learner is not asked to compare it by eye
