# Spec Delta

## Purpose

Defines how practice material grows, from single strokes to paragraphs. It also defines how vocabulary is chosen from the glyphs the learner knows and from the topics they care about, and what content may be shipped legally.

## ADDED Requirements

### Requirement: Progression tiers
Content SHALL be organised in ordered tiers:
1. strokes;
2. single glyphs;
3. glyph forms in context;
4. 2–3 glyph words;
5. 4–7 glyph frequent words;
6. 2–3 word phrases;
7. short sentences;
8. proverbs and quotes (books, science, film);
9. verses;
10. 30–60 word paragraphs;
11. 80–150 word domain paragraphs;
12. dictation and free writing.

#### Scenario: Tier listing
- **WHEN** the learner views Progress for a script
- **THEN** each tier is shown as locked, available or in progress

### Requirement: Real characters first
Isolated strokes SHALL NOT hold back glyphs: a script's teaching order starts with real characters, whose stroke-order demos teach the strokes, and lists isolated strokes last.

#### Scenario: First Chinese cards
- **WHEN** a learner starts Simplified Chinese
- **THEN** the first card is 一, and characters of several strokes follow within the first round

### Requirement: Known-glyph vocabulary
Word-level and higher prompts SHALL use only glyphs the learner has acquired in that script, preferring high-frequency words and cognates.

#### Scenario: Word selection
- **WHEN** the learner has acquired only ا ب ت ن ي in Arabic
- **THEN** every Arabic word prompt is spelled with those letters only

### Requirement: Words as practice items
Word practice items SHALL be built from the bundled content: the domains pack's short words and domain words per language, and each letter's example words. A word SHALL be kept only when it splits entirely into letters the script's packs teach (longest match first, so ligatures and kana digraphs count as one letter), with 2–7 letters. Words SHALL be ordered shortest first, the learner's interest domains before other domains.

#### Scenario: Untaught letter
- **WHEN** a Hindi word needs a vowel sign that the Devanagari pack does not teach
- **THEN** that word is not offered

### Requirement: Word spellings per script
Japanese words SHALL use their kana spelling (and kanji where those are taught); Chinese words their Simplified or Traditional spelling for the matching target; Korean words their Hangul spelling, split into syllable blocks (each block one letter of the word, written in one square cell).

#### Scenario: Japanese words in kana
- **WHEN** the learner practises Japanese
- **THEN** word cards ask for kana words of 2–7 kana, only once those kana are acquired

### Requirement: Topic domains
The system SHALL offer at least 18 general vocabulary domains and a set of hobby domains, and the learner SHALL be able to pick the domains they want to learn about.

#### Scenario: Domain list
- **WHEN** the learner opens the interests list
- **THEN** it includes these general domains:
  - people and identity; family; home; food and cooking;
  - daily routine and time; numbers and math; body and health; shopping and services;
  - travel and directions; places; nature and weather; animals and plants;
  - school and work; free time and sports; arts and music; science and technology;
  - culture and holidays; feelings and communication
- **AND** it includes hobby domains such as gardening, crochet and knitting, baking and astronomy

#### Scenario: Choosing interests
- **WHEN** the learner selects "gardening" and "astronomy" on the Languages page
- **THEN** later word and sentence prompts favour vocabulary from those domains

### Requirement: Learner choice
At tier transitions and at the start of a session, the learner SHALL be offered 2 to 4 choices, such as the next topic, the next style or a quote theme, rather than a single forced path.

#### Scenario: Session start choice
- **WHEN** a session starts and word tiers are unlocked
- **THEN** the learner may choose between at least two topic domains

### Requirement: Content licensing
Bundled texts (quotes, verses, paragraphs) SHALL be public domain, openly licensed with attribution, or original, and each SHALL record its source and licence. Copyrighted song lyrics and modern quotes SHALL NOT be bundled. Learners MAY paste their own texts for private practice, and these SHALL stay on the device.

#### Scenario: Attribution
- **WHEN** a quote is presented
- **THEN** its author and source are shown, and its licence is listed on the attributions page
