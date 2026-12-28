# Spec Delta: Accelerated path

## Purpose

Sets the default pace for adults: quick, correct writing earns more new material sooner. One item that keeps failing is set aside and never holds the rest back. A slower path for children stays possible.

## ADDED Requirements

### Requirement: Accelerated pace is the default
A profile SHALL use the accelerated pace unless it is a child profile. Every pace number SHALL be defined in one pacing configuration selected by profile type, and no other code SHALL branch on the age band.

#### Scenario: New profile
- **WHEN** a profile is created
- **THEN** it is adult and paced by the accelerated numbers

#### Scenario: Child numbers untouched
- **WHEN** the profile type is child
- **THEN** the batch is 2 to 3 new items, a session introduces at most 4, and one rung is skipped at most

### Requirement: Accuracy first, speed second
Speed SHALL count only on legible attempts. No speed SHALL lower a legibility threshold. Speed SHALL NOT shorten the days required for mastery or fluency.

#### Scenario: Fast but illegible
- **WHEN** an attempt is illegible and very fast
- **THEN** it earns nothing and counts as a failure

#### Scenario: Mastery still takes days
- **WHEN** a learner writes an item perfectly and quickly many times in one day
- **THEN** the item is acquired, not mastered

### Requirement: What quick, correct writing earns
While the last 10 graded cards (at least 6) are more than 92% legible with a median time ratio of 1.0 or less, the learner is cruising. Cruising SHALL send a first-try excellent trace straight to recall, acquire any letter after 2 legible recalls of which 1 is interleaved, and raise the share of word cards to 50%.

#### Scenario: Cruising learner
- **WHEN** a cruising learner traces a new letter legibly on the first try with shape at least 0.9 and time ratio at most 1.2
- **THEN** the next card for that letter is a recall, and two legible recalls with another item in between acquire it

#### Scenario: Not cruising
- **WHEN** the last 10 graded cards are 85% legible
- **THEN** rungs, recalls and the word share follow the ordinary rules

### Requirement: Clean, quick batches grow
A batch acquired with at least 95% first-try accuracy SHALL grow the next batch by one, up to 8, and above 6 only if its median time ratio was 1.2 or less. Each batch that grows the next SHALL add 4 to the session's new-item limit, from 12 up to 24.

#### Scenario: Batches grow
- **WHEN** an adult acquires three batches in a row with every first try legible and a median time ratio of 1.1
- **THEN** the batch size has gone from 4 to 7 and the session may introduce up to 24 new items

#### Scenario: Accurate but slow
- **WHEN** a learner is 100% legible with a median time ratio of 1.6
- **THEN** the batch grows to 6 at most and the session limit stays at 12

### Requirement: Whole groups when they prove easy
When two teaching groups in a row were tested out or placed, the next group SHALL be offered probe-first as a whole.

#### Scenario: Third group
- **WHEN** a learner tested out of two groups in a row
- **THEN** every item of the next group starts as a recall probe

### Requirement: The learner can skip
Every card for an item that is not yet acquired SHALL offer "I know this" and "not now". "I know this" SHALL give one recall probe: legible places the item with a review due within 2 days, otherwise the item follows the normal ladder. "Not now" SHALL set the item aside for the session with no penalty.

#### Scenario: I know this, and it is true
- **WHEN** the learner taps "I know this" and writes the item legibly
- **THEN** the item is placed and its first review is due within 2 days

#### Scenario: I know this, and it is not
- **WHEN** the learner taps "I know this" and the recall is illegible
- **THEN** the item starts its normal ladder, with no other consequence

#### Scenario: Not now
- **WHEN** the learner taps "not now"
- **THEN** another card follows, the item does not return this session, and its state and schedule are unchanged

### Requirement: A failing item is set aside
An item SHALL be set aside when, in one session, it is illegible twice in a row or has three attempts without moving up a rung. A set-aside item SHALL return at most once more in that session, with one rung more help and not within 10 cards. The mark SHALL be stored. The item SHALL return in the next session with more help. After three sessions set aside it SHALL be listed as "hard for now" on the Progress page, where the learner can retry it.

#### Scenario: Two failures in a row
- **WHEN** a letter is illegible twice in a row
- **THEN** the next 10 cards are on other items, and if the letter returns it comes with more help

#### Scenario: Reload
- **WHEN** the learner reloads after an item was set aside
- **THEN** the item is still set aside

#### Scenario: Hard for now
- **WHEN** an item was set aside in three sessions
- **THEN** it is on the "hard for now" list, practice goes on without it, and the learner can retry it from the list

### Requirement: One item never blocks progress
For any item X and any results on X, while the active tracks hold another item or word that is not yet acquired, no gate for new items, words or batches SHALL stay closed because of X alone, and the session SHALL NOT end because of X. A card for a new item or new word SHALL be issued within 12 cards of X being set aside, session limits permitting.

#### Scenario: A letter that always fails
- **WHEN** a simulated learner fails one letter every time and writes everything else legibly 95% of the time
- **THEN** they finish the letters of the track within the cards a learner without that letter needs, plus 20

#### Scenario: A word that always fails
- **WHEN** a simulated learner fails one word every time
- **THEN** new letters and other words keep coming, and the session does not go into its closing run because of that word

#### Scenario: Carried over
- **WHEN** an item was still learning at the start of the session and keeps failing
- **THEN** a new batch still opens once the other carried items are acquired

#### Scenario: Shared character
- **WHEN** the failing item is a Han character shared by Simplified and Traditional and both tracks are active
- **THEN** neither track is held back

### Requirement: A failing item weighs little
One item's failures SHALL count at most twice toward session accuracy and at most twice toward recent recall accuracy. A word that contains a set-aside letter SHALL be skipped while other words go on. A set-aside word SHALL NOT hold back any letter or other word.

#### Scenario: Ten failures of one item
- **WHEN** one item fails ten times in a session and every other attempt is legible
- **THEN** session accuracy counts two failures, and new items are not stopped

#### Scenario: Word with a set-aside letter
- **WHEN** a letter is set aside
- **THEN** words that need it are skipped and words that do not are still offered

### Requirement: Room for a children's path
A track SHALL be able to declare more than one teaching order. The Latin pack SHALL keep its formation families as teaching groups in an order suitable for first writers.

#### Scenario: Families kept
- **WHEN** the Latin pack is built
- **THEN** its curly caterpillar, long ladder, one-armed robot and zig-zag groups are present with their letters

#### Scenario: Second order
- **WHEN** a pack declares a second teaching order for child profiles
- **THEN** the catalog loads it and an adult profile is paced as before
