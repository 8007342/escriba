# Spec Delta: Practice director

## Purpose

Orders the cards of a round so that every learner mostly succeeds, meets a few hard cards when calm, and gets relief when strained. It only chooses among cards the planner admits, and it shows calm feedback that fits the notebook.

## ADDED Requirements

### Requirement: Success chance of a card
The planner SHALL give each candidate card an estimated chance that its first attempt is legible: for a recall of an acquired item its spaced-repetition retrievability, less 0.2 per recent failure, within 0.50 to 0.99; for a recall of an item not acquired its proficiency (Elo) chance, within 0.05 to 0.95; for cover-write-compare, copy and trace 0.88, 0.93 and 0.97 until the learner's own rates replace them. The first card of a new item SHALL count as at most 0.85.

#### Scenario: A due review
- **WHEN** an acquired letter is due with retrievability 0.90 and no recent failure
- **THEN** its recall card's chance is 0.90

#### Scenario: A new letter with its model
- **WHEN** a new letter's first card is a trace
- **THEN** its chance counts as 0.85, and it is never used as relief

### Requirement: Strain
The planner SHALL keep, per session, a strain from 0 to 1 that is never shown and never stored. Under 0.30 SHALL be calm, 0.30 to under 0.60 tense, 0.60 and over strained. Strain SHALL be halved when a later round of the session starts.

#### Scenario: Not kept
- **WHEN** the app is closed and opened again
- **THEN** strain starts at 0

### Requirement: What raises and lowers strain
After the first attempt on a graded card, strain SHALL rise by 0.40 for an illegible attempt, "I don't know this one" or "I can't read it", and by 0.15 for a legible attempt slower than 1.5 times the expected time or made with the model or a hint revealed. Each of the first two illegible retries of a card SHALL add 0.10. A legible attempt in time and without help SHALL multiply strain by 0.60.

#### Scenario: Two misses in a row
- **WHEN** a calm learner at 0 misses two cards in a row
- **THEN** strain is 0.80, which is strained

#### Scenario: Recovering
- **WHEN** a learner at 0.80 writes two cards cleanly
- **THEN** strain is about 0.29, which is calm

### Requirement: Hesitation
A legible attempt in time and without help whose first stroke came later than both 3 seconds and twice the learner's median for that kind of card SHALL add 0.05 to strain and SHALL NOT multiply it by 0.60.

#### Scenario: A long look before writing
- **WHEN** a learner whose first stroke usually comes after 1 second starts a card after 5 seconds and writes it legibly in time
- **THEN** strain rises by 0.05

### Requirement: What leaves strain alone
Placement probes, demos, "not now", "I know this" and a switch of focus SHALL NOT change strain. An attempt with a pause over 10 seconds, or longer than 6 times the expected time, SHALL add nothing for slowness or hesitation.

#### Scenario: Away from the page
- **WHEN** a legible attempt took eight times the expected time
- **THEN** strain changes as for a clean attempt

### Requirement: Order inside a round
For an adult profile the next card SHALL be chosen among the admitted, ready cards whose chance lies in the band the director asks for. Among those, the existing order SHALL decide (script rotation; due reviews, items being learned, new items, words, early cards), and closeness to the band's target SHALL decide between cards of one kind and script. This lets the director choose among the cards admitted by "Never-empty practice queue" of `practice-session`.

#### Scenario: Two due reviews
- **WHEN** the target is 0.81 and two letter reviews of one script are due, at 0.92 and 0.80
- **THEN** the one at 0.80 is asked first

### Requirement: An empty band
With no admitted card in the band, a build SHALL take the admitted card nearest the target at 0.60 or over.

#### Scenario: Nothing near the target
- **WHEN** the target is 0.78 and the admitted cards are at 0.93 and 0.96
- **THEN** the card at 0.93 is asked

### Requirement: Opening and closing of a round
The first 2 cards and the last 2 cards of a round SHALL have a chance of at least 0.90 or show their model, and SHALL NOT be a new item, a hard card or a stretch card. The last card SHALL have a chance of at least 0.95 or show its model.

#### Scenario: Last card
- **WHEN** a round of 30 reaches its 30th card
- **THEN** that card is one the learner writes at least 95 times in 100 by the estimate, or its model is shown

### Requirement: Build
Between opening and closing a round SHALL run in waves. A wave SHALL begin with a build of 5 cards with targets 0.90, 0.87, 0.84, 0.81 and 0.78, each card within 0.06 of its target.

#### Scenario: A clean build
- **WHEN** a learner writes five build cards cleanly
- **THEN** the cards' targets were 0.90, 0.87, 0.84, 0.81 and 0.78

### Requirement: Peak
After a build that ended calm, a peak SHALL ask 1 hard card with a chance from 0.60 to 0.75, the lowest first, and a 2nd when the 1st was clean and strain is calm.

#### Scenario: Two hard cards
- **WHEN** a calm learner writes the first hard card cleanly
- **THEN** a second hard card follows, and no third

### Requirement: Relief
After the peak, calm strain SHALL mean no relief and a next build starting at 0.87; tense strain SHALL mean relief until calm, at least 1 card; strained SHALL mean relief until calm, at least 2 cards. Relief SHALL be at most 4 cards in a row, each with a chance of at least 0.95 or with its model shown, and never a new item.

#### Scenario: An expert passes the peak
- **WHEN** a learner writes a build and both hard cards cleanly
- **THEN** no relief card follows and the next build starts at 0.87

#### Scenario: A miss at the peak
- **WHEN** a calm learner misses the hard card
- **THEN** the next card is a relief card, and relief lasts until strain is calm

### Requirement: Strain interrupts a build
During a build, tense strain SHALL raise the next card's target to at least 0.90 and SHALL hold back the peak until calm. Strained strain SHALL start relief on the next card, for at least 2 cards, after which a new wave SHALL start at 0.90.

#### Scenario: Two misses in a build
- **WHEN** a learner misses two cards in a row during a build
- **THEN** the next two cards are relief cards

#### Scenario: One miss
- **WHEN** a calm learner misses one card during a build
- **THEN** the next card's chance is at least 0.90 and no hard card is asked until strain is calm

### Requirement: A way to succeed always exists
When no admitted card is in the relief band, relief SHALL take, in this order: a trace or copy card of an item being learned that is not its first card; an early card of the acquired item with the highest retrievability not written in the last 8 cards, from the focus's languages whatever the mode; the item last written legibly in the session, at copy. A relief card SHALL NOT be labelled as easy.

#### Scenario: A beginner with nothing acquired
- **WHEN** a learner with no acquired item misses two cards in a row
- **THEN** the next card shows the model of a letter being learned

### Requirement: A gentle round
If relief reaches 4 cards and strain is still not calm, the rest of the round SHALL have no hard card and no target under 0.90. "Session shape" of `practice-session` (stop new items under 70%, the closing run) SHALL stand.

#### Scenario: Still strained after relief
- **WHEN** a learner is strained after 4 relief cards
- **THEN** no hard card is asked for the rest of the round

### Requirement: Floor for hidden models
A card that hides its model SHALL NOT be chosen with a chance under 0.60, unless it is a placement probe or the only admitted card.

#### Scenario: Only hard recalls left
- **WHEN** every admitted recall has a chance under 0.60 and a copy card is admitted
- **THEN** the copy card is asked

### Requirement: Due reviews stay in the round
When the due reviews admitted are as many as the cards left before the closing, only due reviews SHALL be candidates, nearest the target first. Relief MAY still come between them.

#### Scenario: Twenty due, twenty left
- **WHEN** 20 reviews are due and 20 cards remain before the closing
- **THEN** each of those cards is a due review or a relief card

### Requirement: Stretch cards
When a peak finds no admitted card from 0.60 to 0.75, it SHALL ask the first of these that exists and that the mode admits: a look-alike pair of acquired letters, taking both peak places; an acquired word in a facet not yet asked or due first; the longest new word the learner's letters spell; a new item asked from memory, when the new-item rules allow one now; a speed strip for an accurate but slow item.

#### Scenario: Everything is easy
- **WHEN** an expert's admitted cards all have a chance over 0.90 and two acquired look-alike letters exist
- **THEN** the peak asks those two letters one after the other

### Requirement: Look-alike pairs and speed strips wait for a peak
With the director on, look-alike pairs and speed strips SHALL be asked only as stretch cards. A stretch card of an acquired item SHALL be an early card.

#### Scenario: Start of a session
- **WHEN** a session starts with an acquired look-alike pair available
- **THEN** the pair is not asked in the opening or in a build

### Requirement: Nothing hard left
After two waves in a row in which strain stayed calm and the peak found no card at or under 0.85, the director SHALL report that the learner wants more, until the next miss. This change SHALL NOT act on the report.

#### Scenario: Reported
- **WHEN** an expert finishes two calm waves with no card at or under 0.85
- **THEN** the report is on, and a miss turns it off

### Requirement: The director is for adults
A child profile SHALL have no director: its cards SHALL be chosen as before this change.

#### Scenario: Child
- **WHEN** a child profile practises
- **THEN** no band, peak or relief is applied

### Requirement: Simulated bars
The change SHALL keep a test that runs simulated learners through the real planner on real decks, with a fixed seed, for 200 rounds of 30 cards each, with the director on and off. For every learner the number of new items with the director on SHALL be within 1 of the run with it off.

#### Scenario: New items unchanged
- **WHEN** any simulated learner's run is compared with the director off
- **THEN** the count of new items differs by at most 1

### Requirement: Bars for a struggling learner
With the director on, the simulated struggling learner SHALL have at least 75% legible first attempts, at most 10% of rounds with 3 or more misses in a row, and no round with 5 in a row. After 2 misses in a row the next card SHALL always have its model shown or a chance of at least 0.95.

#### Scenario: Struggling learner
- **WHEN** the simulated struggling learner writes 200 rounds with the director on
- **THEN** at least 75% of first attempts are legible and no round has 5 misses in a row

### Requirement: Bars for a middle learner and an expert
With the director on, the simulated middle learner SHALL have 82% to 90% legible first attempts and at most 3% of rounds with 3 or more misses in a row. The simulated expert SHALL have 86% to 95% legible first attempts, at least 20% of cards that are stretch cards or have a chance of 0.85 or less while any exists, and never more than 5 cards in a row over 0.95 while a harder admitted card exists.

#### Scenario: Expert
- **WHEN** the simulated expert writes 200 rounds with the director on
- **THEN** between 86% and 95% of first attempts are legible and at least 20% of cards are hard or stretch cards while any exists

#### Scenario: Middle learner
- **WHEN** the simulated middle learner writes 200 rounds with the director on
- **THEN** between 82% and 90% of first attempts are legible

### Requirement: A hard card passed is named
When a peak or stretch card is written legibly at the first attempt, the feedback SHALL add a small pencilled star in the margin and the pencil line "that was a hard one". The run overview SHALL read "hard ones: N of M" once the run has had one. Nothing SHALL mark a relief card. With reduced motion the star SHALL be drawn at once, and it SHALL add no idle frames.

#### Scenario: Passing a hard card
- **WHEN** a learner writes a peak card legibly at the first attempt
- **THEN** a star and "that was a hard one" appear in pencil, and "so far" counts one more hard one passed

#### Scenario: Relief
- **WHEN** a relief card is written
- **THEN** its feedback is that of any other card

### Requirement: Round end says what happened and what waits
The round-end page SHALL show the letters acquired in the round, written out with a highlighter stroke, when there are any. It SHALL say in pencil, as plain counts, which reviews wait in languages outside the focus and which reviews the mode held back, when there are any.

#### Scenario: Words mode, Arabic only
- **WHEN** a round of words in Arabic ends while 14 reviews are due in Russian and Hebrew and 9 Arabic letter reviews are due
- **THEN** the page reads "also waiting: 14 reviews in Russian, Hebrew" and "9 letter reviews waiting"

### Requirement: No pressure devices
Practice SHALL NOT show points, levels, badges, a leaderboard, a streak, a countdown or a timer, and SHALL NOT send reminders or notifications. Speed SHALL stay measured without being shown on the card and SHALL NOT fail an attempt.

#### Scenario: A day missed
- **WHEN** a learner returns after a week away
- **THEN** no page mentions the gap, and "days practised" on the Progress page is as it was
