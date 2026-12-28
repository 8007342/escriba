# Spec Delta: Writing hands

## Purpose

Lets a learner learn several hands of one script at the same time, such as block and cursive Hebrew or print and cursive Russian. Each hand is tracked for writing and for reading, the second hand never slows the first, and the learner always sees which hand a card asks for.

## ADDED Requirements

### Requirement: Hands and models
A script SHALL list one or more hands in a fixed order; the first is the first hand. Each hand SHALL have at least one model font and SHALL declare whether its letters join. A script with one hand SHALL behave as before this change. The first release SHALL give Hebrew the hands block and cursive, and Russian the hands print and cursive.

#### Scenario: Hebrew
- **WHEN** the hands of Hebrew are listed
- **THEN** they are block, then cursive, and neither joins

#### Scenario: Russian
- **WHEN** the hands of Russian are listed
- **THEN** they are print, which does not join, then cursive, which joins

#### Scenario: A script with one hand
- **WHEN** a learner practises Arabic
- **THEN** no hand is named on any card and planning is unchanged

### Requirement: Thumbs choose a model, never a hand
A thumbs-up or thumbs-down SHALL choose between the models of one hand. It SHALL NOT change which hand a card asks for, and SHALL NOT change any progress. This replaces "Style thumbs-up" of `calligraphy-styles`, where the most-liked style became the model hand of the script.

#### Scenario: Thumbs inside a hand
- **WHEN** the learner gives a thumbs-up to a second model of Latin print
- **THEN** later print cards use that model, and the hand asked and all progress are unchanged

#### Scenario: A retired style
- **WHEN** a stored profile has a thumbs-up for the old Cyrillic "handwritten" style
- **THEN** the vote is ignored and Russian print cards use the print model

### Requirement: Progress per hand
A letter's sound, name, place in the teaching order and difficulty SHALL be learned once. Writing the letter SHALL have its own mastery state, review schedule and attempt history in each hand. Reading the letter SHALL have its own review schedule in each hand. A word SHALL have one state for knowing the word, and SHALL record per hand when it was last written and read.

#### Scenario: Acquired in print only
- **WHEN** a learner has acquired т in print and never written it in cursive
- **THEN** т is acquired in print and new in cursive

#### Scenario: A lapse in one hand
- **WHEN** a review of cursive т is illegible
- **THEN** the schedule and state of print т do not change

#### Scenario: The proficiency estimate
- **WHEN** a second-hand attempt is graded
- **THEN** the script's proficiency estimate does not move

### Requirement: Existing progress is kept
Progress stored before this change SHALL belong to the script's first hand and SHALL load unchanged. The storage version SHALL NOT change, and no stored record SHALL be rewritten. Second-hand progress SHALL be stored under new keys formed from the letter's key and the hand.

#### Scenario: Upgrade
- **WHEN** a profile stored before this change is opened
- **THEN** every item state reads back identical, and first-hand counts on the Progress page are the same as before

#### Scenario: An older app version
- **WHEN** an older cached version of the app reads a profile that holds second-hand states
- **THEN** it shows the same first-hand progress as if they were absent

#### Scenario: Practised with the retired Cyrillic style
- **WHEN** most stored attempts of a Russian letter used the retired "handwritten" style
- **THEN** the letter stays as it was in print, and its first cursive card is one recall probe which, if legible, places it

### Requirement: Reading a hand
Reading a hand SHALL be practised by showing a letter or word in that hand and asking the learner to write it in a hand they already write, with no model of the answer shown. A legible answer SHALL count as a successful reading review for the hand shown. "I can't read it" SHALL show the answer and count as a failed reading review. An illegible answer SHALL NOT be counted as a reading review. Reading cards SHALL be words wherever the learner's letters allow.

#### Scenario: A cursive word
- **WHEN** the word дом is shown in cursive to a learner who writes print
- **THEN** the card asks them to write it in print, and a legible дом schedules the next cursive reading of that word later

#### Scenario: Cannot read it
- **WHEN** the learner taps "I can't read it"
- **THEN** the word is shown in print and its cursive reading comes back sooner

#### Scenario: When reading words start
- **WHEN** five letters are acquired in the second hand or were shown in it side by side
- **THEN** words made only of such letters are offered for reading, at about one word card in six

### Requirement: The second hand opens letter by letter
For an adult profile the second hand of a script SHALL open when 8 letters are acquired in the first hand and 80% of the first teaching group is acquired. A letter SHALL enter the second hand only when it is acquired in the first hand, and not in the session that acquired it, unless it was placed or tested out. For a child profile the second hand SHALL open when every first-hand letter is acquired.

#### Scenario: One sleep behind
- **WHEN** an adult acquires 10 Russian print letters today
- **THEN** no cursive letter is offered today, and those 10 are open for cursive in the next session

#### Scenario: Already writes print
- **WHEN** a learner is placed in Russian print by the probe
- **THEN** cursive opens in the same session for the placed letters

#### Scenario: Not yet acquired in the first hand
- **WHEN** ж is still learning in print
- **THEN** ж is not offered in cursive

### Requirement: Shape class sets the pace
Each letter SHALL have a shape class in each second hand: same, near or new. A same letter SHALL be placed by one legible recall probe, with its first review due within 2 days. A same letter whose probe is illegible SHALL be treated as near.

#### Scenario: Same shape
- **WHEN** cursive о is asked for the first time and written legibly from memory
- **THEN** it is acquired in cursive after that one card

#### Scenario: The owner's examples
- **WHEN** the classes are read from the content
- **THEN** Russian т д г и п and Hebrew א ל ש צ are new

### Requirement: Near and new shapes
A near letter SHALL be introduced probe-first and acquired by two legible recalls of which one is interleaved; a failed probe SHALL send it to copy with both shapes shown. A new letter SHALL start with a card that shows the known shape beside the new one, and SHALL then follow the ordinary ladder with the ordinary rung skips.

#### Scenario: Near shape
- **WHEN** a near letter is written legibly from memory, and again after another card
- **THEN** it is acquired in the second hand after those two cards

#### Scenario: New shape
- **WHEN** cursive т is introduced
- **THEN** the first card shows print т beside cursive т, and the next cards are trace, copy and recall

### Requirement: The second hand never holds up the first
Second-hand items SHALL NOT take a slot in the first hand's batch, SHALL NOT count toward its new items per session, and SHALL NOT be read by any gate of the first hand: batch acquired, carried learning, recent recall accuracy, the stop-new rule or the cruising window.

#### Scenario: Cursive always fails
- **WHEN** a simulated learner fails every cursive card and writes print legibly 95% of the time
- **THEN** they finish the print letters in the same number of print cards as a learner with no second hand

#### Scenario: Recall gate
- **WHEN** the last ten cursive recalls were illegible and print recalls are 90% legible
- **THEN** a new batch of print letters still opens

### Requirement: Second-hand budget
While the first hand has letters not yet acquired, second-hand cards SHALL be at most 30% of an adult's session. At most 3 second-hand letters SHALL be learning at once per script. At most 8 near or new letters and 12 same probes SHALL be introduced per session and script. The second hand SHALL stop opening letters while fewer than 70% of its last 10 recalls, with at least 5, were legible.

#### Scenario: Share
- **WHEN** print still has new letters and cursive has many open
- **THEN** no more than 3 cards in any 10 are cursive

#### Scenario: First hand finished
- **WHEN** every print letter is acquired
- **THEN** the 30% limit no longer applies

#### Scenario: Struggling in cursive
- **WHEN** 6 of the last 10 cursive recalls were legible
- **THEN** no further cursive letter opens, and cursive letters already learning go on

### Requirement: Hands are mixed in review
Due reviews of both hands SHALL be mixed by due date and SHALL NOT run as one block per hand. The same letter SHALL NOT be asked in two hands within 3 cards, except on the side-by-side card. A legible review of a same-class letter in either hand SHALL refresh a due review of it in the other hand without moving its ladder. Look-alike letters of one hand SHALL get contrast cards once both are acquired in that hand.

#### Scenario: Mixed reviews
- **WHEN** four print reviews and four cursive reviews are due
- **THEN** they come in due-date order across both hands

#### Scenario: Look-alikes in cursive
- **WHEN** cursive т and cursive ш are both acquired
- **THEN** a contrast pair asks for them on neighbouring cards

### Requirement: Words and hands
A word SHALL be asked in a hand only when all its letters are acquired in that hand. Once a word can be asked in the second hand, it SHALL be asked there 3 times out of 4 and in the first hand 1 time out of 4, unless the learner chose otherwise. In a hand that joins, a word's first card in that hand SHALL be a trace and its second a copy. Writing a word SHALL give soft credit to its letters in the hand it was written in.

#### Scenario: Not all letters yet
- **WHEN** a word has a letter not yet acquired in cursive
- **THEN** the word is asked in print only

#### Scenario: First joined word
- **WHEN** a Russian word is asked in cursive for the first time
- **THEN** the card is a trace of the joined word

#### Scenario: Hebrew word in cursive
- **WHEN** a Hebrew word whose letters are acquired in cursive is asked there for the first time
- **THEN** the card is at recall, as for a block word

### Requirement: Switching hand before the check
The learner SHALL be able to switch the hand of the current card. Before the check, the same letter or word SHALL be asked at once in the chosen hand, and ink already written SHALL be kept and judged in the chosen hand. Nothing SHALL be recorded for the hand left: no attempt, no failure, no change of schedule. Its card SHALL stay due and return after at least 3 cards.

#### Scenario: Switch before writing
- **WHEN** a print review of д is shown and the learner switches to cursive
- **THEN** the card asks for cursive д, print д keeps its due date and state, and no attempt is stored for print

#### Scenario: A letter not yet open in that hand
- **WHEN** the learner switches to cursive on a letter that cursive has not opened
- **THEN** the card becomes that letter's first cursive card, at copy with both shapes shown

### Requirement: Switching hand after the check
After the check, the attempt SHALL stay recorded in the hand it was judged in, and a switch SHALL apply from the next card. A switch SHALL NOT change any stored score, state or due date of either hand.

#### Scenario: Switch after the verdict
- **WHEN** the learner switches after a print д was checked
- **THEN** that attempt stays a print attempt and the next card may be in cursive

#### Scenario: Scores untouched
- **WHEN** the learner switches hand ten times in a session without writing
- **THEN** every item state is identical to what it was before

### Requirement: Credit follows the hand asked
When the grader reports a legible letter in a hand other than the one asked, nothing SHALL be recorded for the hand asked: no pass, no failure, no rung, no review, and no count in any accuracy window or toward set-aside. The hand written SHALL get soft credit when the letter is acquired there, and nothing otherwise. This states what the planner does with "Several accepted forms per letter" of `personal-hand`, whose legibility verdict is unchanged.

#### Scenario: Cursive where print was asked
- **WHEN** a print card for т is answered with a clear cursive т
- **THEN** print т is neither passed nor failed, and its schedule is unchanged

#### Scenario: A word with mixed hands
- **WHEN** every letter of a cursive word is legible and two of them are in print
- **THEN** the word counts as written, those two letters get no cursive credit, and the card names them

### Requirement: The other hand is named kindly
A card answered in another hand SHALL say so in one sentence that names the letter as right, show the model of the hand asked and offer one retry. It SHALL NOT use the error tone. The card SHALL return after at least 3 cards and at most once more in the session.

#### Scenario: The note
- **WHEN** a print card for т is answered with a clear cursive т
- **THEN** the card says it is the right letter in cursive and that print is asked, and shows print т

#### Scenario: Twice in a session
- **WHEN** the same card is answered in the other hand a second time
- **THEN** it does not return in that session and its due date is unchanged

### Requirement: The card names its hand
While a script has more than one open hand, every card for it SHALL show the hand asked: its name in an understood language and a two-letter sample in that hand that is not the target. The tag SHALL sit on the slot's label line, SHALL be at least 14 px high in text and 44 px to the finger, and SHALL be marked once when the hand differs from the previous card of that script. A reading card SHALL say which hand to write the answer in.

#### Scenario: Small phone
- **WHEN** a cursive card is shown at 360 × 640
- **THEN** the tag is visible on the label line without a new row and nothing overflows

#### Scenario: The hand changes
- **WHEN** a cursive card follows a print card of the same script
- **THEN** the tag is underlined on that card

#### Scenario: Recall
- **WHEN** a recall card for cursive т is shown
- **THEN** the tag's sample letters do not include т

### Requirement: Hand picker
Tapping the hand tag SHALL open a list of the script's hands, each with its name, a sample and its status (learning, not started or paused), and SHALL offer "ask this card in" and "write words in". The Alphabets page SHALL let the learner pause and resume a hand and choose its model. Pausing a hand SHALL keep its progress.

#### Scenario: Pause cursive
- **WHEN** the learner pauses Hebrew cursive
- **THEN** no cursive card is issued, block goes on, and cursive progress is still there when it is resumed

#### Scenario: Words in print
- **WHEN** the learner chooses "write words in print"
- **THEN** words are asked in print 3 times out of 4

### Requirement: Progress shown per hand
The Progress page SHALL show, for a script with more than one open hand, one line per hand with letters written and letters read. The script's own totals SHALL stay those of the first hand.

#### Scenario: Two hands
- **WHEN** a learner has 22 block letters and 9 cursive letters acquired
- **THEN** Progress shows a block line and a cursive line with those counts, and the Hebrew total is unchanged from before the second hand opened

### Requirement: Hand pace lives in the pacing configuration
Every number of this capability SHALL be defined in the pacing configuration and selected by profile type. No other code SHALL branch on the age band.

#### Scenario: Child numbers
- **WHEN** the profile type is child
- **THEN** one second-hand letter is learning at a time, at most 2 are introduced per session, and second-hand cards are at most 20% of a session
