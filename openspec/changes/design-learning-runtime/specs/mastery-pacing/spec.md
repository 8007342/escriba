# Spec Delta

## Purpose

Decides what the learner practises next and when they advance. It tracks mastery of each item, schedules reviews with spaced repetition, limits new material, steps back after failures, and unlocks harder content as the learner's writing speed and accuracy grow.

## ADDED Requirements

### Requirement: Mastery states
Each item (glyph, form or word) SHALL have a mastery state per learner: new, learning, acquired, mastered or fluent. Seen items SHALL be distinguished from mastered items in all progress views.

#### Scenario: Progress view
- **WHEN** the learner opens Progress
- **THEN** each script shows counts of items in each state

### Requirement: Personal expected time
The expected writing time for an item SHALL be: its stroke count × the learner's baseline time per stroke × a novelty factor. The novelty factor SHALL start at 1.5 for a new script and decrease toward 1.0 as the learner masters items in that script.

#### Scenario: Faster writer, tighter target
- **WHEN** two learners with baseline times per stroke of 0.4 s and 0.8 s practise the same 3-stroke glyph
- **THEN** their expected times are 1.8 s and 3.6 s respectively, with a novelty factor of 1.5

### Requirement: Acquisition
An item SHALL become acquired after, within one session: 2 legible traces, 2 legible copies, 2 legible cover-write-compare attempts, and 3 legible recalls, at least 2 of which come after other items were practised in between. Acquired items SHALL enter spaced-repetition scheduling.

#### Scenario: Acquiring a glyph
- **WHEN** the learner completes the ladder for ب with 3 legible recalls interleaved with other glyphs
- **THEN** ب becomes acquired and receives a review due date

### Requirement: Mastery and fluency
An item SHALL become mastered after legible recalls on 3 different days, the last at least 3 days after acquisition. Each SHALL have a shape score of at least 0.85 and a median time of at most 1.5× expected. Items with stroke data SHALL also require correct stroke order. An item SHALL become fluent when its median time is at most 1.2× expected and its review interval is at least 21 days.

#### Scenario: Mastery across days
- **WHEN** an acquired glyph is recalled correctly within time on day 1, day 3 and day 5
- **THEN** it becomes mastered

### Requirement: Spaced-repetition scheduling
Review timing SHALL use a spaced-repetition algorithm (FSRS) with a target retention of 0.90. The result of each graded recall SHALL update the item's schedule.

#### Scenario: Failed review
- **WHEN** a mastered item's review recall is illegible
- **THEN** its next review is scheduled sooner than if it had passed

### Requirement: New-item limits
A session SHALL introduce at most 4 new items for adult profiles (configurable 3–5) and 2–3 for child profiles. New items SHALL be introduced only when the previous new batch is acquired, recent recall accuracy is at least 85%, and no overdue reviews remain. The slots SHALL be spread over the target scripts one at a time, fewest items introduced first, so that with more targets than slots the scripts left out get the next session's new items.

#### Scenario: Backlog blocks new items
- **WHEN** the learner has overdue reviews
- **THEN** the session presents reviews and no new items

#### Scenario: More targets than new-item slots
- **WHEN** an adult with seven targets finishes a first session that introduced one item in four scripts
- **THEN** the next session introduces its first new items in the three scripts left out

### Requirement: Drop back
Two consecutive illegible recalls of an item SHALL return it to the cover-write-compare level. Three failures within 7 days SHALL return it to the copy level.

#### Scenario: Repeated failure
- **WHEN** a learner fails recall of Ж twice in a row
- **THEN** the next Ж card is at the cover-write-compare level

### Requirement: Teaching order
New items SHALL be introduced in the order the script's content pack declares, which is designed for writing pedagogy:
- **Arabic**: shape families.
- **Russian**: letters that look like Latin, then false friends, then new shapes.
- **Han and kanji**: basic strokes, then frequent component characters.
- **Kana**: by row.
- **Hebrew**: separating confusable groups.
- **Devanagari**: simple shapes first.

#### Scenario: Arabic order
- **WHEN** a new Arabic learner receives their first new items
- **THEN** they come from the ا ب ت ث ن ي family

### Requirement: Content unlocks
A content tier SHALL unlock in each target script only when its prerequisites are met:
- **Words**: at least 80% of the glyphs in the script's first teaching group acquired.
- **Sentence-level tiers**: recent writing speed of at least 50% of the learner's baseline letters per minute.
- **Paragraph tiers**: at least 70%.

#### Scenario: Words unlock
- **WHEN** the learner acquires 5 of the 6 glyphs in Arabic's first family
- **THEN** 2–3 letter Arabic words built only from acquired glyphs become available
