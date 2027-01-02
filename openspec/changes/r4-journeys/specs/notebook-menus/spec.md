# Spec Delta: Notebook menus

## ADDED Requirements

### Requirement: One place for each setting
Every setting SHALL stand on exactly one page, under ink, hand, pace, voice, help or topics. A setting that works only on cards or only on Scribbles SHALL say so.

#### Scenario: Nothing should go on by itself
- **WHEN** a learner opens "pace"
- **THEN** going on is there for cards and for Scribbles, side by side

### Requirement: Tabs say their name
Where the top edge is high enough, each settings tab SHALL show its name with its drawing. Where the pages share one tab, the row of drawings on the page SHALL show the names.

#### Scenario: A phone
- **WHEN** a learner opens the shared tab
- **THEN** the six pages are there with drawing and name

### Requirement: A note once
At the moment a page would help, a note MAY come, with a small copy of its tab. It SHALL cover no title, writing box, word or button, SHALL NOT come while the pen is down, SHALL take no touch outside itself, SHALL leave at the next touch, and SHALL NOT come again once its page was opened or one of its settings changed.

#### Scenario: Checked too soon
- **WHEN** a check by itself refuses the writing and "pace" was never opened
- **THEN** a note with that tab's rabbit says where the wait is, and a tap on it opens the page

#### Scenario: Known
- **WHEN** the learner has opened "pace"
- **THEN** no note speaks of it any more

### Requirement: A live example
On ink, hand, pace, voice and help a small figure SHALL show what the settings do, drawn with them and with their real waits. It SHALL play once when the page opens and once after a change, and SHALL draw no frame after that. With reduced motion it SHALL be a still picture.

#### Scenario: A longer wait
- **WHEN** the learner circles "patient"
- **THEN** the example plays again and its tick comes later

#### Scenario: The rabbit
- **WHEN** the learner circles "patient", "normal" or "quick" on "pace"
- **THEN** the rabbit sits, hops or dashes while the check waits, and then is still

### Requirement: Another ink until one is picked
Until the learner picks an ink or an accent, each launch SHALL write in another pair. Each SHALL be readable on the paper and SHALL NOT look like the teacher's red, to colour-blind eyes too. A pick SHALL stay.

#### Scenario: Only the hand was set
- **WHEN** a learner without a pick ticks "left handed" and starts the app again
- **THEN** the hand is kept and the ink is another one

#### Scenario: Stored before
- **WHEN** a learner comes with a pen stored by an earlier version
- **THEN** its ink and accent are as they were
