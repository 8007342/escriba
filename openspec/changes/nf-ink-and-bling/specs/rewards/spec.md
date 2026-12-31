# Spec Delta: Rewards

## Purpose

Tells the learner truthfully how fine their writing was on every card, and lets excellent writing shine now and then, without anything to collect, count or lose.

## ADDED Requirements

### Requirement: Three levels on every card
Every legible first answer SHALL be shown at one of three levels: passes, good or woah. The three levels SHALL differ in colour, size and place of what is written on the card, whether or not an effect plays.

#### Scenario: Woah without an effect
- **WHEN** a woah is earned while effects are held back
- **THEN** the large note in blue ink is still written

### Requirement: What good and woah need
Good SHALL need a beauty of at least 0.75, a weakest measured feature of at least 0.50 and a shape match of at least 0.75. Woah SHALL need a beauty of at least 0.90 (0.95 with one or two strokes), a weakest feature of at least 0.75, a shape match of at least 0.85, a stroke order that is not wrong, at least four measured features, a first try, and no help beyond a glimpse.

#### Scenario: Even but shaky
- **WHEN** an answer has a beauty of 0.72 and its weakest feature is 0.10
- **THEN** it passes and is not called good

### Requirement: Praise names what was good
A good answer SHALL get one short handwritten note in the language being learned about one measured feature that scored at least 0.90, with a gloss in an understood language. A woah SHALL get the script's note for the whole. A feature that was not measured SHALL never be praised, and a note SHALL NOT repeat within 20 cards. Notes in languages other than English, Spanish and French SHALL be named as beta on the Settings page.

#### Scenario: On the line
- **WHEN** an Arabic word sits exactly on the line and that is the learner's best feature against their own average
- **THEN** the note says so in Arabic, with its meaning beneath in pencil

### Requirement: Effects celebrate the learner's own ink
After the grey model and the stroke-order ink are gone, a good or woah answer MAY get one effect on the learner's ink: a glint along the strokes, wet ink drying, a line of light, an ink bloom, gold leaf, raised light, a few star points, a seal, or an ornament beside the work. An effect SHALL never cover the ink, flash, repeat, shake or fill the page, and SHALL end as a still picture.

#### Scenario: Gold leaf
- **WHEN** a woah with a beauty of 0.94 is allowed its effect
- **THEN** the strokes turn gold in the order they were written and stay gold until the next card

### Requirement: Effects on words
For a word the levels SHALL be computed from its letters' scores, and no letter may fall below a beauty of 0.60. A word judged only as a whole SHALL be able to reach good and SHALL NOT reach woah.

#### Scenario: One weak letter
- **WHEN** four letters of a word are excellent and one has a beauty of 0.55
- **THEN** the word passes and is not called good

### Requirement: One backoff for every effect
Every effect, and the lighting of the fire, SHALL obey one shared rule: an effect may play only when at least `gap` first tries have passed since the last one; `gap` starts at 3 on each practice day and doubles after every effect; nothing else changes it. For a learner whose every card is beautiful this gives 3 effects in a day of 30 cards and 5 in a day of 120. The verdict, the level's look and an earned note SHALL always be shown.

#### Scenario: Thirty beautiful cards
- **WHEN** a learner earns an effect on every one of 30 cards in a day
- **THEN** effects play on cards 3, 9 and 21 only, and every card shows its note

#### Scenario: The next day
- **WHEN** the learner practises again on another day
- **THEN** the gap is 3 again

### Requirement: Nothing to collect
The app SHALL show no badges, streaks, points, levels or countdowns, SHALL NOT announce an effect beforehand, and SHALL NOT count, list or mention effects.

#### Scenario: After a week
- **WHEN** a learner looks through every page
- **THEN** no page says how many effects were seen

### Requirement: Input ends an effect
The pen coming down or a tap on a control SHALL end a running effect within 120 ms, and no effect SHALL delay input. Automatic advance SHALL wait for an effect to end.

#### Scenario: Eager learner
- **WHEN** the learner taps "next" while star points are appearing
- **THEN** the next card comes at once

### Requirement: A subtle fire at very high speed
When an adult has written several cards very quickly and cleanly, a faint warm edge SHALL appear just outside the writing box, at most 6% strong, fading in over 2 seconds and out over 4, and still in between. It SHALL have no flicker, sound, number or name, SHALL never lie under the ink, and SHALL NOT appear for child profiles.

#### Scenario: A child
- **WHEN** a child profile writes very quickly
- **THEN** no fire appears

### Requirement: A thermometer of the hand
The Progress page SHALL show, for each measured quality of the hand, a thermometer whose value is the mean of the learner's 10 best attempts for that quality. It SHALL never fall, SHALL show no number, and SHALL say when a quality cannot be measured with the learner's device.

#### Scenario: A bad day
- **WHEN** a learner writes twenty poor attempts
- **THEN** no thermometer is lower than before

### Requirement: Shine can be switched off and respects reduced motion
A setting SHALL switch all effects and the fire off, leaving levels, notes and the thermometer. With reduced motion each effect SHALL appear as its still version at once and the fire SHALL stay off.

#### Scenario: Reduced motion
- **WHEN** a woah is allowed its effect with reduced motion
- **THEN** the still version is shown without animation

### Requirement: Rewards are still when idle
No effect and no fire SHALL leave a frame scheduled once it has reached its still state.

#### Scenario: After an effect
- **WHEN** 100 ms have passed since an effect ended
- **THEN** no frame is scheduled
