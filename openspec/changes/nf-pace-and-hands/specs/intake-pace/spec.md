# Spec Delta: Intake and pace

## Purpose

Brings variety early, keeps untidy but known writing from holding new items back, and keeps a quick learner moving.

## ADDED Requirements

### Requirement: The first Chinese characters are varied
The Simplified and Traditional tracks SHALL teach their first 40 characters in this order: 人 大 天 口 日, 月 明 我 女 好, 你 中 国 一 本, 木 林 山 水 火, 小 心 手 目 看, 见 不 有 上 下, 门 车 生 学 十, 来 电 字 家 三 (in the track's own forms). For scripts written in square cells the planner SHALL NOT pull characters forward because they have fewer strokes.

#### Scenario: A new learner of Chinese
- **WHEN** an adult starts Simplified Chinese
- **THEN** 我 and 好 are among the first ten characters asked and 二 is not

### Requirement: A met item frees its place
For an adult, an item SHALL stop occupying a place among the items being learned once it was written legibly from memory at least 3 cards after its model was last seen. At most 12 items SHALL be met and not yet acquired at once.

#### Scenario: One later recall
- **WHEN** a character is written from memory three cards after it was shown
- **THEN** a new character may open although the first is not yet acquired

### Requirement: Intake numbers for adults
For an adult the items being learned at once SHALL start at 5 and grow to 8, a session SHALL allow 24 new items growing to 32, the recall accuracy gate SHALL be 0.75 over 20 recalls, and words SHALL be at most a quarter of the cards while the script has items left to meet. Child profiles SHALL keep their earlier numbers.

#### Scenario: A child
- **WHEN** a child profile practises
- **THEN** new items come in batches of 2 as before

### Requirement: Mastery does not choose what is asked
The quality of a learner's shapes SHALL decide praise, corrections and the Progress page. It SHALL NOT hold back a new item.

#### Scenario: Ugly but legible
- **WHEN** a learner writes every character legibly with a shape score of 0.70
- **THEN** new characters open as fast as for a learner with 0.93

### Requirement: Known, untidy
An answer from memory that the grader finds not legible, with a shape match from 0.60 to under 0.70, coverage of at least 0.65 and no other letter fitting better, SHALL be answered "known, untidy": shown with its correction, counted neither as a pass nor as a failure in any gate or schedule, and asked again after 4 cards.

#### Scenario: Untidy
- **WHEN** a known character is written from memory with a shape match of 0.65 and nothing else fits better
- **THEN** the correction is shown, nothing is counted as forgotten, and the character returns after 4 cards

### Requirement: Known, untidy never lets a wrong letter through
The "known, untidy" answer SHALL be active for a script only while that script's wrong-letter tests show it given to a wrong letter in under 1% of cases and never to a listed look-alike pair. Otherwise that script SHALL keep two answers.

#### Scenario: The gate fails for a script
- **WHEN** the wrong-letter tests of a script exceed the limit
- **THEN** that script has only "right" and "not legible"

### Requirement: Helped answers
An answer written after only a glimpse SHALL count as a recall with less weight and a review rating of at most Hard. An answer written after more help SHALL leave the review schedule unmoved and the item SHALL be asked again after 4 cards. A due item needing such help twice in one day SHALL count as forgotten once.

#### Scenario: After the whole model
- **WHEN** a due word is written after its whole model was shown
- **THEN** its review date does not move and it is asked again four cards later

### Requirement: Quick clean writing keeps the learner moving
For an adult, several quick, clean, unhelped answers in a row SHALL shorten the pause before the next card to no less than 220 ms, skip the closing easy card of the round, and prefer words and new items over extra reviews. Speed SHALL never shorten the time allowed on a card, SHALL never be shown, and SHALL count only when the shape match is at least 0.75.

#### Scenario: Three very quick cards
- **WHEN** an adult writes three cards cleanly in under 0.7 of their own usual time
- **THEN** the next card comes sooner and the round's closing easy card is left out

### Requirement: Intake is measured with simulated learners
The intake rules SHALL be checked with simulated learners of Simplified Chinese: after 300 cards a learner with a shape score of 0.70 SHALL have met at least 45 characters, a learner refused by the grader 15% of the time at least 30, and no learner's share of failed cards SHALL be more than 2 points above the earlier rules'.

#### Scenario: The simulation runs
- **WHEN** the simulation is run with the new rules
- **THEN** the three bars hold
