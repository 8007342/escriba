# Spec Delta: Practice modes

## Purpose

Lets a learner choose in one tap what to practise now (everything, letters, words, or a short review) and in which of their languages, without touching the Languages selection and without losing or distorting any progress.

## ADDED Requirements

### Requirement: Focus
Practice SHALL have one focus: a mode (`mix`, `letters`, `words` or `review`) and a set of languages (all the selected ones, or some of them). The default SHALL be `mix` and all languages. The focus SHALL only narrow which cards are admitted; it SHALL NOT open a gate, raise a limit, skip a ladder rung or change a grade.

#### Scenario: Default
- **WHEN** a learner with no stored focus opens Practice
- **THEN** the mode is mix, every selected language takes part, and cards are planned as before this change

#### Scenario: A focus opens no gate
- **WHEN** a learner switches mode every five cards for 200 cards
- **THEN** no more new items are introduced than in 200 cards of mix

### Requirement: The focus is the only way to steer a round
The focus SHALL replace "More of a script or kind" of `practice-session`, "Practice preferences", "Preferred scripts" and "Preferred kinds of card" of `mastery-pacing`, the script pin of `quick-settings-and-exploration`, and the "+ letter" and "+ word" picks. None of those controls SHALL remain.

#### Scenario: The overview has no "more"
- **WHEN** the learner opens "so far"
- **THEN** no row offers "more"

### Requirement: Modes
`mix` SHALL admit every card. `letters` SHALL admit letter cards only and `words` word cards only: due reviews, items being learned, new items when the new-item rules allow, and early cards. `review` SHALL admit reviews of letters and words only, due ones first and then early cards of the weakest acquired items, with no new item and no card below recall, in a round of 10 cards. Placement probes SHALL come first in `mix`, `letters` and `words`, and SHALL wait during `review`.

#### Scenario: Letters
- **WHEN** the mode is letters and words are available
- **THEN** the next cards are letters, except catch-up cards

#### Scenario: Review with three due
- **WHEN** the mode is review and three items are due
- **THEN** the three due reviews come first, seven early cards of the weakest known items follow, and the tally reads out of 10

#### Scenario: Nothing new in review
- **WHEN** the mode is review
- **THEN** no card introduces an item and no card shows its model before the attempt

### Requirement: Reviews held back by a mode catch up
In `letters` and `words`, a due review of the other kind in the focus's languages that has been due for 24 hours or more SHALL be admitted, most overdue first, while such cards are at most 1 in 5 of the cards issued in that mode in the session.

#### Scenario: Letter reviews in words mode
- **WHEN** the mode is words and ten letter reviews have been due for two days
- **THEN** at most one card in five is one of those reviews, and all ten have been asked within 60 cards

#### Scenario: Due today
- **WHEN** the mode is words and a letter review became due two hours ago
- **THEN** it is not asked in this mode yet

### Requirement: Languages of a focus
The learner SHALL be able to limit a focus to some of the languages selected on the Languages page, and to return to all of them. Limiting a focus SHALL NOT change the Languages selection, and languages outside the focus SHALL get no cards. A language removed on the Languages page SHALL drop out of the focus; a focus left with no language SHALL mean all.

#### Scenario: Only Arabic
- **WHEN** a learner of Arabic, Russian and Hebrew circles Arabic under "languages:"
- **THEN** the next cards are Arabic only, and the Languages page still shows all three selected

#### Scenario: Back to all
- **WHEN** the learner circles "all"
- **THEN** Russian and Hebrew cards come again, their due reviews first

### Requirement: A mode with nothing to give is not offered
`words` SHALL be offered only when a language of the focus has a word available, and `review` only when a language of the focus has an acquired item. A mode not offered SHALL be drawn in pencil grey, SHALL do nothing when tapped, and SHALL say why in its accessibility label. If a mode runs out of cards during a round, the round SHALL end with its summary and the mode SHALL return to `mix`.

#### Scenario: Beginner
- **WHEN** a learner has acquired no letter yet
- **THEN** "words" and "review" are grey, and their labels read "words, they open after three letters" and "review, nothing learned yet"

### Requirement: Switching keeps the session
A change of mode or of the focus's languages SHALL keep the session, its new-item count, the items set aside, the run and its tally. A switch between `mix`, `letters` and `words` SHALL keep the round and its count.

#### Scenario: Session limits survive
- **WHEN** a learner who has met 12 new items this session limits the focus to one language
- **THEN** the session still counts 12 new items

#### Scenario: Round count
- **WHEN** a learner at card 12 of 30 taps "words"
- **THEN** the tally still reads 12 of 30

### Requirement: The open card on a switch
On a switch, an open card with a recorded attempt, with ink, or being checked SHALL stay until the learner moves on. An untouched open card that the new focus does not admit SHALL be released with no grade, no failure count and no set-aside, and the first card of the new focus SHALL be shown at once.

#### Scenario: Untouched card
- **WHEN** a letter card is open with nothing written and the learner taps "words"
- **THEN** a word card is shown, and the letter's stored state is as it was

#### Scenario: Card with ink
- **WHEN** a letter card has ink on it and the learner taps "words"
- **THEN** the card and its ink stay, and the card after it is a word

### Requirement: Review rounds
Tapping `review` SHALL start a round of 10 cards at once; the round in progress SHALL end without a summary and its cards SHALL stay in the run's tally. At the end of a review round the page SHALL show the round summary, and the mode in force before `review` SHALL return. Leaving `review` before its end SHALL make the round an ordinary one with its count kept.

#### Scenario: After a review
- **WHEN** a learner in words mode taps "review" and writes 10 cards
- **THEN** the summary is shown, and "another round" starts a round of words

### Requirement: Early cards leave the schedule alone
A recall of an acquired item whose spaced-repetition card is not due SHALL be an early card. A legible early card SHALL leave that item's spaced-repetition card unchanged. This replaces the sentence of "Early reviews" in `practice-session` that they feed spaced repetition; they still feed the recall-accuracy gate.

#### Scenario: Ten early recalls in a day
- **WHEN** an item due in 12 days is written legibly ten times in one day as an early card
- **THEN** it is still due in 12 days with the same stability

### Requirement: An early miss needs a second miss
The first illegible early card of an item in a session SHALL leave its spaced-repetition card unchanged and SHALL bring the item back once, as a recheck, after at least 3 other cards. Only an illegible attempt at that recheck SHALL be rated as a lapse.

#### Scenario: One slip
- **WHEN** an early card is illegible once and its recheck is legible
- **THEN** the item's schedule is unchanged

#### Scenario: Two misses
- **WHEN** an early card is illegible and its recheck is illegible too
- **THEN** the item is rated as a lapse at the time of the recheck

#### Scenario: The session ends first
- **WHEN** the session ends before the recheck
- **THEN** the item's schedule is unchanged

### Requirement: Facets and due reviews
The early-card rules SHALL hold for each facet's card by its own due date, and a facet without a card SHALL get one from its first legible attempt. A due review SHALL be graded and scheduled as before this change, in every mode.

#### Scenario: Due review in a mode
- **WHEN** a due word is recalled in words mode
- **THEN** its new interval is the one the same recall gives in mix

#### Scenario: A new facet
- **WHEN** an acquired word that is not due is first asked from its meaning and written legibly
- **THEN** a card for that facet is created and the word's main card is unchanged

### Requirement: Focus is stored
The mode (`mix`, `letters` or `words`) and the focus's languages SHALL be stored per profile under the prefs key `practiceFocus` and restored when the app starts. `review` SHALL NOT be stored. A missing or unreadable record, or an unknown mode, SHALL mean `mix` and all languages. The key `practicePreferences` SHALL no longer be read and SHALL NOT be deleted. No item state, attempt or profile record SHALL change shape.

#### Scenario: Restart
- **WHEN** a learner in words mode, Arabic only, closes and reopens the app
- **THEN** the mode is words and the focus is Arabic

#### Scenario: Older data
- **WHEN** a profile stored before this change, with a `practicePreferences` record, is opened
- **THEN** it loads with every item state as it was, in mix, with all languages

### Requirement: Stickers on the Practice page
While Practice is open the top edge SHALL carry five sticky notes with handwritten labels, left to right: "quick", "mix", "letters", "words", "review". The bottom edge SHALL carry three, in the order of the run's pages: "start", "so far", "now". This replaces "Practice bookmarks" and "Bookmarks in portrait" of `notepad-shell`; "Run page order" and "Bookmarks outside Practice" stand.

#### Scenario: Phone portrait
- **WHEN** Practice is open at 390×844
- **THEN** the eight notes are on screen, none overlaps another, and the "words" note is at least 44 px wide

#### Scenario: Looking back at the run
- **WHEN** the learner, writing a card, taps "start" on the bottom edge
- **THEN** a page turns to the run's first page, and "now" turns back to the same card with its ink

### Requirement: Stickers show and set the mode
The note of the mode in force, of the open run page, and "quick" while its sheet is open SHALL stick out further than the others. Tapping a mode note SHALL set the mode, close the Quick Settings sheet and turn to the active card. Tapping the mode in force SHALL do nothing.

#### Scenario: Mode from a run page
- **WHEN** "so far" is open and the learner taps "letters"
- **THEN** the notebook turns to the active card, the mode is letters, and the "letters" note sticks out

### Requirement: Sticker tap areas
Each sticky note of the Practice page SHALL have a tap area at least 44 px wide and 44 px tall, reaching from the note's outer end into the page. Tap areas SHALL NOT overlap each other or cover a tappable part of the page, and SHALL lie under the open Quick Settings sheet.

#### Scenario: Sizes
- **WHEN** Practice is open at 390×844, 844×390, 800×1280 or 1280×800
- **THEN** every note's tap area is at least 44×44 px and no two overlap

### Requirement: Sticker accessibility
Each sticky note of the Practice page SHALL be a semantic button with a selected state, and a disabled state when not offered. Their identifiers SHALL be `practice-quick`, `practice-mode-mix`, `practice-mode-letters`, `practice-mode-words`, `practice-mode-review`, `tab-practice-start`, `tab-practice-sofar` and `tab-practice-now`. A change of mode SHALL be announced once.

#### Scenario: Screen reader
- **WHEN** a screen-reader user activates the "words" note
- **THEN** "words only" is announced once and the note reports selected

### Requirement: Sticker spoken labels
The spoken labels SHALL be, in the order of the identifiers: "quick settings", "practise everything", "practise letters only", "practise words only", "quick review, ten cards", "start of this run", "this run so far", "back to the card".

#### Scenario: Review
- **WHEN** a screen reader reads the "review" note
- **THEN** it says "quick review, ten cards"

### Requirement: Modes in Quick Settings
The Quick Settings sheet SHALL begin with a row "practise:" offering the four modes, each with a tap area at least 44 px tall and 44 px wide. Choosing a mode SHALL close the sheet. "across languages" SHALL stay on the sheet.

#### Scenario: Choosing words
- **WHEN** the learner circles "words" under "practise:"
- **THEN** the sheet closes and the next card is a word

### Requirement: Languages in Quick Settings
The sheet's second row, "languages:", SHALL offer "all" and each selected language, of which several may be circled, each with a tap area at least 44 px tall and 44 px wide. Choosing a language SHALL keep the sheet open. With one selected language the row SHALL show it and a pencilled "more on the languages page" that turns to Languages. This replaces Pin script in "Quick Settings instant controls and script pinning".

#### Scenario: Two languages
- **WHEN** the learner circles Arabic and Hebrew under "languages:"
- **THEN** both are circled, "all" is not, the sheet stays open, and the next cards are Arabic and Hebrew

#### Scenario: One language
- **WHEN** only Arabic is selected on the Languages page
- **THEN** the row shows Arabic and "more on the languages page"

### Requirement: Focus on the run pages
The run's first page and the run overview SHALL each state the focus in one line ("practising: words · Arabic, Hebrew"; "all languages" when all). The overview SHALL keep its tallies per script and per kind and SHALL NOT offer "more".

#### Scenario: Overview
- **WHEN** a learner in letters mode, all languages, opens "so far"
- **THEN** the page reads "practising: letters · all languages" above the tallies

### Requirement: Children keep their path
A child profile SHALL see no mode notes and no "practise:" row, and its focus SHALL be `mix` with all languages.

#### Scenario: Child profile
- **WHEN** a child profile opens Practice
- **THEN** the top edge carries "quick" only, and rounds are planned as before this change
