# Pen bench

## ADDED Requirements

### Requirement: A hidden page records real writing
The web app SHALL open the pen bench when its address carries `bench`, and no page SHALL link to it. It SHALL ask for the same Spanish and English words and letters in the same order on every computer, show the verdict of the app's own graders with what they read and why, and keep the writer's word on whether it was right.

#### Scenario: A word at the writer's own size
- **WHEN** the writer writes a word and checks it
- **THEN** the page shows the verdict, what was read, the size against the lines and the numbers it rests on
- **AND** "I wrote it right" or "I wrote it wrong" keeps the attempt and asks for the next

#### Scenario: A pen without pressure
- **WHEN** the pen arrives as a mouse, or its pressure does not change
- **THEN** the page says so, and on Windows names the Windows Ink setting

### Requirement: Recordings stay with the writer
A recording SHALL hold the strokes with pressure, tilt and times, the box and the device, SHALL survive a reload, and SHALL leave the browser only as a file the writer saves. Recordings SHALL NOT be committed.

#### Scenario: Reload
- **WHEN** the page is loaded again after some words
- **THEN** it goes on where it was, with everything kept

### Requirement: Recordings can be graded again
A tool SHALL grade recordings with the current grader and print what changed, with the shares accepted, unsure and refused, and of wrong words accepted.

#### Scenario: After a change to the grader
- **WHEN** a recording is replayed
- **THEN** every attempt shows the verdict then and now
