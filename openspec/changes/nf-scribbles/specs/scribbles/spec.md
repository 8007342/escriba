# Spec Delta: Scribbles

## Purpose

A second kind of practice: a messy notebook page with one word or letter missing, open to everyone, different every time.

## ADDED Requirements

### Requirement: A sticker opens Scribbles for everybody
The Practice section SHALL show a torn "scribbles" sticker at the top left from the first day, for every profile that learns a language with scribbles. A tap SHALL riffle several pages with a page sound and land on a scribble in a language being learned. Nothing SHALL have to be met or unlocked first.

#### Scenario: A beginner on the first day
- **WHEN** a new learner of Spanish taps the sticker
- **THEN** pages riffle and a scribble is shown

### Requirement: Languages without scribbles
Scribbles SHALL exist at first in English, Spanish, French, Arabic, Japanese and Hebrew. When none of a learner's languages has scribbles the sticker SHALL NOT be shown, and the Settings page SHALL say which languages have them.

#### Scenario: Russian only
- **WHEN** a learner learns only Russian
- **THEN** no sticker is shown and Settings names the languages that have scribbles

### Requirement: The page holds only the scribble and its box
A scribble SHALL show the sentence, its drawings and one writing box for the missing word or letter, with no instructions. The box SHALL be large enough to write in, turned at most 8°, and SHALL behave as the box on a card, with the same timed hints. Ink SHALL be judged as if written upright.

#### Scenario: A turned blank
- **WHEN** the missing word lies on a line turned 5°
- **THEN** the box is turned with it and a word written along it is judged like the same word written level

### Requirement: No skip
A scribble SHALL have no skip, next or close control. Only a right answer SHALL turn to the next scribble; the learner leaves by the notebook's tags, tabs and stickers.

#### Scenario: Too hard
- **WHEN** a learner cannot solve a scribble
- **THEN** the only ways on are to write it right or to go to another page

### Requirement: Another one every time
Each showing of Scribbles SHALL take the next sentence of a stored shuffle, so that leaving and returning never shows the same scribble, answered or not. Every sentence of the shuffle SHALL be shown once before any returns; when all were shown the shuffle SHALL start again, unanswered sentences first, and a returning sentence SHALL have another look.

#### Scenario: Leaving and returning
- **WHEN** a learner leaves an unanswered scribble for Letters and taps the sticker again
- **THEN** a different scribble is shown

#### Scenario: All were seen
- **WHEN** the last sentence of the shuffle was shown
- **THEN** the next showing starts a new shuffle and its first sentence is not the one just shown

### Requirement: Sentences follow the learner's topics
The shuffle SHALL hold the sentences of the topics ticked on the Languages page, leaning toward the learner's level and mixed so that neighbours differ in topic and kind where possible. When the ticked topics have fewer than 30 sentences in a language, related topics and then all topics SHALL fill it; a topic that runs out SHALL never leave the learner without a scribble.

#### Scenario: One small topic
- **WHEN** a learner has ticked only a topic with 12 sentences in Spanish
- **THEN** Scribbles shows those and sentences of neighbouring topics

### Requirement: A topic just for Scribbles
The quick settings SHALL let the learner pick one topic for Scribbles alone, without changing the topics ticked on the Languages page. While it is picked, only sentences of that topic SHALL be shown.

#### Scenario: Before a meeting
- **WHEN** a learner picks Business in the quick settings
- **THEN** every scribble is a business sentence and the Languages page's ticks are unchanged

### Requirement: A topic is listed only where it leads somewhere
The Languages page SHALL list a topic only when a language the learner learns has words or scribbles for it. A ticked topic SHALL be passed over in a language that lacks it, and a language left with no ticked topic of its own SHALL use all its topics.

#### Scenario: A language without the new topics
- **WHEN** a learner of Russian alone opens the Languages page
- **THEN** the new topics are not listed and a pencil line says where they exist

### Requirement: Reopening the app
When the app is opened again on Scribbles within 30 minutes of last showing one, it SHALL show the same scribble, rebuilt exactly, with an empty box. Later it SHALL show the next one.

#### Scenario: The page was reloaded
- **WHEN** the browser reloads the app one minute after a scribble was shown
- **THEN** the same scribble with the same look is shown

### Requirement: A right answer counts
A right answer SHALL be recorded for the sentence's item with the credit of the help used. For an item the learner never met, a right answer written from memory or after a glimpse SHALL create the item as met, with one recall and no introduction; one written after more help SHALL create it as introduced. Items entering this way SHALL NOT use up the new-item numbers of ordinary practice.

#### Scenario: An advanced learner
- **WHEN** a learner who never practised "libro" writes it right from memory in a scribble
- **THEN** "libro" is recorded as met with one recall, and its next card is a recall card

### Requirement: A wrong or abandoned scribble costs nothing
A wrong answer SHALL show its correction and SHALL change no item's state, review date, gate or pace. A scribble that is left SHALL record nothing.

#### Scenario: Three wrong tries
- **WHEN** a learner writes a word wrong three times and leaves
- **THEN** no item is marked forgotten and nothing is scheduled

### Requirement: When it is right
After a right answer the sentence SHALL be read aloud and the bottom outer corner of the page SHALL lift. A quick setting NextScribble SHALL be Off, Slow or Fast, Slow by default: Off waits for a tap on the corner, Slow and Fast turn by themselves after a wait that no countdown shows and that the pen coming down cancels.

#### Scenario: Off
- **WHEN** NextScribble is Off and the answer is right
- **THEN** the page stays until the corner is tapped

### Requirement: Hints by a setting
A quick setting Hints SHALL be Off, Few or Lots, Few by default. Few SHALL write the meaning of up to three context words; Lots SHALL add a related sentence, the reading aid and the whole translation. The notes SHALL be in the first language the learner ticked as understood that the sentence has, else in English.

#### Scenario: Lots, for a French speaker
- **WHEN** a learner who understands French opens a Spanish scribble with Hints on Lots
- **THEN** the context words, a related Spanish sentence and the French translation are written

#### Scenario: Off
- **WHEN** Hints is Off
- **THEN** no note is written

### Requirement: Hint notes keep out of the way
Hint notes SHALL be written in pencil on the facing page in landscape and in a band at the top of the page otherwise, never over the box or a drawing and never where the writing hand rests. Reading them SHALL cost no credit, and the box's own timed hint SHALL be unaffected.

#### Scenario: Portrait
- **WHEN** a scribble is shown on a phone with Hints on Few
- **THEN** the notes are on the top two lines and the scribble is laid out beneath

### Requirement: Composed from separate parts
A scribble SHALL be composed of a sentence, a template, drawings, inks and adornments chosen separately by their metadata, so that one sentence appears in several looks. The same sentence, page size, hand and seed SHALL always give exactly the same page.

#### Scenario: A page is rebuilt
- **WHEN** a page is composed twice from the same seed
- **THEN** the two pages are identical

### Requirement: Composition rules
No drawing SHALL depict the answer. Nothing SHALL be drawn in the box or the cleared band around it, and no drawing SHALL cover text. Drawings MAY overlap each other within set limits, and decoration SHALL cover at most 18% of the free paper.

#### Scenario: The answer is "cat"
- **WHEN** a scribble's missing word means cat
- **THEN** no cat is drawn on that page

### Requirement: Flags keep their colours
A flag SHALL be drawn in its own colours and SHALL never be recoloured, mirrored, stretched or covered.

#### Scenario: A flag beside a country sentence
- **WHEN** a page with red ink shows a flag
- **THEN** the flag has its true colours and is not flipped

### Requirement: Drawings are cheap
Drawings SHALL be shipped as prepared path data, not parsed from SVG in the app. A composed page SHALL be drawn once and kept, and an idle scribble SHALL draw no frames. The Scribbles files SHALL add nothing to the first screen's download, and sentence files SHALL be fetched only for languages the learner learns.

#### Scenario: Idle
- **WHEN** a scribble has been on screen untouched for a second
- **THEN** no frame is scheduled

### Requirement: The build step checks the content
A build step SHALL turn the writers' sentence files into packs and SHALL leave a sentence out, naming it, when a text does not have exactly one blank, a topic is unknown, a gloss or a context word's meaning is missing, a note or the text gives the answer away, or a character is missing from the fonts of its page. It SHALL exclude for each sentence every drawing that shows the answer. Languages not checked by a native reader SHALL be named as beta on the Settings page.

#### Scenario: Two blanks
- **WHEN** a sentence has two blanks
- **THEN** the sentence is left out and named, and the others are built

#### Scenario: A drawing of the answer
- **WHEN** the library has a drawing tagged with a sentence's answer and the sentence does not avoid that tag
- **THEN** the build excludes that drawing for the sentence

### Requirement: The riffle is finite and may be silent
The riffle SHALL run once and stop. Its sound SHALL be made on the device, SHALL play only when the browser allows sound, and nothing SHALL wait for it. With reduced motion the pages SHALL cross-fade without riffle or sound.

#### Scenario: Sound not allowed
- **WHEN** the browser's audio is interrupted
- **THEN** the pages riffle silently
