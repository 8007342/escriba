# Spec Delta: Level and pace

## Purpose

Brings each learner to their level in few cards and keeps new letters coming as fast as they are learned. A learner who already writes a script is found out by writing, credit is given only for what was written, and reviews of letters happen inside words where a word can carry them.

## ADDED Requirements

### Requirement: An answer that finds out is not a failed review
A recall on a placement card or on a card that asks for a letter before it is taught SHALL NOT count in the recall-accuracy gate for new letters, whether it is legible or not. When such an answer is not legible, or is "I don't know this one", it SHALL NOT count in the window that decides the session's zone. It SHALL still update the proficiency estimate. This replaces the gate flag on probe recalls in `mastery-pacing` "New-item limits".

#### Scenario: Four letters not known
- **WHEN** a learner with ten acquired letters answers "I don't know this one" to four new letters asked from memory
- **THEN** the recall-accuracy gate is as open as before those four cards, and new letters keep coming

#### Scenario: A real lapse still counts
- **WHEN** a learner fails the review of an acquired letter
- **THEN** that recall counts in the recall-accuracy gate as before

### Requirement: Words say nothing about letters not learned yet
A word attempt SHALL update the word-tier offset of the proficiency estimate and SHALL NOT change the letter ability. This replaces the half-weight credit of `mastery-pacing` "Proficiency estimate".

#### Scenario: Twenty words in a row
- **WHEN** a learner with six acquired letters writes twenty words legibly
- **THEN** the estimated chance of writing the next unlearned letter is the same as before the words

### Requirement: A new script asks first
For an adult, a script with no progress and no finished placement SHALL open with the placement probe at its first position: the learner writes a letter from memory or answers "I don't know this one". An "I don't know this one" SHALL NOT be tested again with a second item. Children SHALL start guided as before. This replaces, for adults, the start on the ladder of `mastery-pacing` "Placement".

#### Scenario: A beginner
- **WHEN** an adult opens Arabic for the first time and answers "I don't know this one" on the first card
- **THEN** the probe ends after that one card, nothing is credited, and the next card is the trace of the first letter

#### Scenario: A learner who writes the script
- **WHEN** an adult opens Russian for the first time and writes every probe card legibly
- **THEN** the probe ends within 8 cards with the level at the last position

#### Scenario: Time to think
- **WHEN** a learner looks at a card that asks what they know for a minute without writing
- **THEN** the model does not fade in, and nothing is counted

#### Scenario: A child
- **WHEN** a child opens a new script
- **THEN** the first card is a trace and no probe runs

#### Scenario: A script with progress
- **WHEN** an adult opens a script in which a letter already has a state
- **THEN** no probe starts by this rule

### Requirement: Two letters known before they are taught start the probe
When an adult writes two letters in a row legibly from memory before they are acquired, by "I know this" or on a card that asks first, the planner SHALL start a placement probe above the teaching group of the second one, at most once per script in a session, and only above the level already found. One such card not written SHALL reset the count.

#### Scenario: In the middle of a script
- **WHEN** a learner with the first group acquired answers "I know this" on two letters of the third group and writes both
- **THEN** a placement probe starts at the fourth group

#### Scenario: One miss
- **WHEN** the learner writes one such letter and misses the next
- **THEN** no probe starts and the count starts again

### Requirement: Only what was written is credited
A placement probe SHALL place only the letters the learner wrote legibly from memory during it. The other familiar letters of the teaching groups at or below the level found SHALL be presumed, not acquired: they have no mastery state and no review schedule until the learner writes them. This replaces the credit of whole groups in `mastery-pacing` "Placement".

#### Scenario: After the probe
- **WHEN** a probe ends at the third teaching group after four legible cards
- **THEN** the letters written on those cards are acquired with a first review within 2 days, and every other letter of the first three groups is presumed

#### Scenario: Progress stored before this change
- **WHEN** a profile placed before this change is loaded
- **THEN** every letter it had acquired is still acquired, with its schedule, and no letter is presumed

### Requirement: Presumed letters are confirmed in words
While a script has presumed letters, the planner SHALL ask for the word, of at most 7 letters and written from memory, that holds the most presumed letters and no letter that is neither presumed nor acquired, as long as a word with at least 2 presumed letters is left. Each presumed letter the grader finds legible in the word SHALL be placed.

#### Scenario: A word confirms four letters
- **WHEN** the presumed letters include к, о, ш, а and the learner writes кошка legibly
- **THEN** к, о, ш and а are acquired, each with a first review within 2 days

#### Scenario: The word was judged as a whole
- **WHEN** a sweep word is not legible and the grader gives no verdict per letter
- **THEN** no letter is credited, none counts as missed, and the letters stay presumed

### Requirement: A presumed letter missed in a word is asked once alone
A presumed letter not legible in a sweep word SHALL be asked once alone: legible places it, otherwise it is taught on the ordinary ladder starting with a trace, with no lapse recorded. When no sweep word is left, presumed letters SHALL be asked alone one at a time, while fewer letters are being learned than the learner's window holds.

#### Scenario: One letter missed in a word
- **WHEN** the grader finds every letter of a sweep word legible except ш
- **THEN** the other presumed letters of the word are acquired, ш is not, and ш is asked alone on a later card

#### Scenario: The grader was wrong once
- **WHEN** ш was not legible in the word and is legible alone
- **THEN** ш is acquired and nothing else happened to it

#### Scenario: Not known after all
- **WHEN** ш is not legible alone either
- **THEN** ш starts at a trace like any new letter, with no lapse and no review recorded

### Requirement: Cards that confirm are questions, not lessons
A sweep word and a presumed letter asked alone SHALL NOT count as new letters, in the session accuracy or in the recall-accuracy gate, and SHALL offer "I don't know this one".

#### Scenario: Limits untouched
- **WHEN** a learner is placed through nine sweep words in one session
- **THEN** the session's count of new letters is the same as before those cards

### Requirement: Two misses end a presumption
When the learner has missed two presumed letters of one teaching group, in words or alone, the other letters of that group SHALL no longer be presumed and SHALL be taught the ordinary way. This SHALL be remembered with the script's proficiency record.

#### Scenario: A group not known
- **WHEN** a learner misses two presumed letters of the fourth teaching group
- **THEN** no further letter of that group is asked as presumed, in this session or the next

#### Scenario: Nothing to undo
- **WHEN** a presumption ends
- **THEN** no acquired letter changes state, because no letter was acquired without being written

### Requirement: New letters refill one by one
For an adult, the planner SHALL count the letters being learned now: letters of the active scripts in the first hand that are begun, not acquired and not set aside. A new letter SHALL be allowed while that count is below the learner's window, within the session's limit of new letters and the other gates. Letters carried over from an earlier session SHALL count in the window and SHALL NOT close it by themselves. This replaces, for adults, the batch rule of `mastery-pacing` "New-item limits".

#### Scenario: One stubborn letter
- **WHEN** three letters of a window of four are acquired and the fourth keeps failing
- **THEN** three new letters are allowed at once

#### Scenario: Carried over
- **WHEN** a session starts with two letters still being learned and a window of four
- **THEN** two new letters are allowed before those two are acquired

#### Scenario: Set aside
- **WHEN** a letter is set aside for the day after three failures
- **THEN** it does not count in the window

### Requirement: The window adapts as the batch did
The window SHALL start at 4 and stay between 3 and 8. Each time as many letters as it holds have been acquired, it SHALL grow by one when at least 95% of their first tries were legible (past 6 only when they were also quick) and shrink by one after a drop-back, as the batch size does today. Children SHALL keep whole batches with their own sizes.

#### Scenario: A clean set
- **WHEN** an adult acquires four letters with every first try legible
- **THEN** the window holds five letters

#### Scenario: A child
- **WHEN** a child has one letter of a batch of two still to acquire
- **THEN** no new letter is allowed

### Requirement: Due letters are reviewed in words
When letters of the first hand are due and a word can carry them, the planner SHALL ask for the word instead of the letters alone. The word SHALL be one whose letters are all acquired, written from memory and not asked in the last 4 cards: the one with the most due letters, the shorter on a tie. Each due letter the grader finds legible in it SHALL be reviewed with its own schedule. This extends `practice-session` "Session shape".

#### Scenario: A word reviews three letters
- **WHEN** м, о and к are due and the learner writes молоко legibly
- **THEN** м, о and к are each reviewed as legible recalls, and none of them is asked alone today

### Requirement: Letters a word cannot review
A due letter that no available word holds SHALL be asked alone as before. A letter that is not due SHALL NOT be reviewed by a word.

#### Scenario: No word holds it
- **WHEN** ъ is due and no available word holds it
- **THEN** ъ is asked alone

#### Scenario: Not due
- **WHEN** a word holds a letter that is due in five days
- **THEN** writing the word leaves that letter's schedule as it is

### Requirement: A letter not legible in a review word is asked alone
A due letter not legible in a review word, or any due letter of a word that is not legible and has no verdict per letter, SHALL have nothing recorded for it by the word. The letter SHALL then be asked alone, and only that answer can be a lapse.

#### Scenario: One letter slips in the word
- **WHEN** the grader finds к not legible in молоко
- **THEN** м and о are reviewed, nothing is recorded for к, and к is asked alone on a later card

#### Scenario: Refused by mistake
- **WHEN** к is then written legibly alone
- **THEN** к is reviewed as a legible recall and has no lapse

### Requirement: A second hand takes its cards from the words
The letter cards of a second hand SHALL count toward the words' share of the session, so that the share of cards left for new letters of the first hand is the same with and without a second hand. This extends `writing-hands` "The second hand never holds up the first".

#### Scenario: Cursive on
- **WHEN** a learner with letters left to learn in print has Russian cursive open
- **THEN** over 100 cards the second hand's letter cards and the word cards together take no more than the words' share plus the cards the second hand may take

### Requirement: A round goes on across the session limit
When the session reaches its limit of cards in the middle of a round, the round SHALL go on with a new session without showing the end of a round. A session that ends in a closing run SHALL end its round as before.

#### Scenario: The third round
- **WHEN** a learner is on the 20th card of their third round and the session reaches 80 cards
- **THEN** the next card comes from a new session and the round ends after its 30th card

### Requirement: Measured with simulated learners
The repository SHALL hold a simulation of learners on the real decks that reports, for one script and for several, the cards until a learner is placed, the letters credited without being known, the letters acquired after 300 cards, the longest run of cards without a new letter and the letters a day opens with. Its output SHALL say that the learners are simulated. The numbers of `design.md` "Acceptance" SHALL hold.

#### Scenario: A learner who writes the script
- **WHEN** the simulated returning expert practises Russian without being asked anything
- **THEN** 90% of the letters are acquired within 20 cards and no letter is credited that the learner does not know

#### Scenario: A beginner with one script
- **WHEN** the simulated quick beginner practises Russian alone for 300 cards
- **THEN** at least 26 letters are acquired, and no run of more than 80 cards passes without a new letter while letters are left
