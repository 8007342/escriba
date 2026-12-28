# Spec Delta: Latin writing

## Purpose

Makes English, French and Spanish languages a learner can practise writing: letters for those new to the alphabet, and accents, words, a model hand and joined writing for those who already write it.

## ADDED Requirements

### Requirement: Latin tracks
English, French and Spanish SHALL each be a track with its own letters, words, sounds and speech locale. A track's letters SHALL be the 26 base letters plus the accented and special letters its language uses (French 16, Spanish 7, English none).

#### Scenario: French letters
- **WHEN** the catalog lists the items of `latn-fr`
- **THEN** it holds 42 letters, with `ç` and `œ` and without `ñ`

#### Scenario: Speech locale
- **WHEN** a Spanish word is spoken on the `latn-es` track
- **THEN** a Spanish voice is requested

### Requirement: One state per letter across Latin tracks
A Latin letter SHALL have one mastery state shared by every Latin track. Words SHALL belong to one track, and a word spelled the same in two languages SHALL be two items.

#### Scenario: French after English
- **WHEN** a learner who acquired the 26 letters on the English track ticks French
- **THEN** French offers no base letter as new, and starts with its accented letters and words

#### Scenario: Same spelling, two languages
- **WHEN** a word is spelled alike in English and Spanish and both tracks are active
- **THEN** each has its own item, state, sound and meaning

### Requirement: Known letters are placed, not taught
A track whose writing system is also that of an understood language SHALL start with the self-report "I can write it" already set, without showing the self-report page for it. The placement probe SHALL confirm before any letter is placed. Ticking alone SHALL acquire nothing.

#### Scenario: Spanish speaker learns French
- **WHEN** a learner who understands Spanish ticks French
- **THEN** a probe of at most 8 cards runs, and on passing, the base letters are placed

#### Scenario: The probe fails
- **WHEN** that learner writes the probe cards illegibly
- **THEN** letters are taught from the level the probe found, as for any learner

#### Scenario: No Latin background
- **WHEN** a learner who understands only Arabic ticks English
- **THEN** the self-report page is shown and letters are taught in the pack's formation families

### Requirement: After the letters
Once the base letters are placed or acquired, a Latin track SHALL offer, mixed by the planner: accented and special letters that no understood language uses, words, and, once 20 words are acquired, joined writing. Letters that an understood language also uses SHALL be placed with the base letters.

#### Scenario: Only the new accents
- **WHEN** a learner who understands Spanish learns French
- **THEN** `é` and `ü` are placed with the base letters and `ç`, `œ`, `è` are offered as new

#### Scenario: English has no accents
- **WHEN** a placed learner practises English
- **THEN** the next new cards are words

### Requirement: Same-language practice
When the language being learned is also the only understood language, word cards SHALL prompt by sound and, at copy, by the model, and SHALL show no translation.

#### Scenario: English to English word
- **WHEN** a learner who understands only English practises the English word "bread" at recall
- **THEN** the word is spoken, no translation is shown, and the written word is graded as any word

### Requirement: Model hands for Latin
A Latin track SHALL offer print, the school hand and at least one country school hand with joined letters for its language. The fonts SHALL be openly licensed, listed on the attributions page, and loaded only when a Latin track is being learned.

#### Scenario: Choosing a hand
- **WHEN** the learner picks a cursive school hand for French
- **THEN** trace guides and models use it, and the choice applies to every Latin track

#### Scenario: No Latin track
- **WHEN** no Latin language is ticked under "I'm learning"
- **THEN** no cursive font is fetched

### Requirement: Joined writing
Joined writing SHALL start with frequent letter pairs of the language and go on to whole words. It SHALL be graded for legibility only. The order and direction of joins SHALL be shown and SHALL never fail an attempt.

#### Scenario: A pair
- **WHEN** the card is the joined pair "th"
- **THEN** the model shows the join, and a legible "th" written in two strokes still passes

### Requirement: Latin content is sourced and counted
Every bundled Latin word list, font and stroke template SHALL name its source and licence in its pack. A source SHALL be used only after its licence was read at the source and recorded. The build SHALL fail if a Latin track has fewer usable practice words than the committed minimum.

#### Scenario: Unverified source
- **WHEN** a pack names a source with no recorded licence check
- **THEN** the content tool fails and names the source

#### Scenario: Word minimum
- **WHEN** the content tool builds `latn-en`
- **THEN** it reports at least 180 usable practice words, or fails
