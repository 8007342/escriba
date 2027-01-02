# Spec Delta: Practice session

## ADDED Requirements

### Requirement: Who writes the alphabet starts at words
An adult who understands a language written in the same alphabet SHALL get words from the first card, and single letters only when one was missed or is new to their own languages. Where understanding is no proof of writing (scripts other than Latin), words SHALL be asked first and letters taught when they do not come.

#### Scenario: English to Spanish
- **WHEN** a learner who understands English opens Spanish for the first time
- **THEN** the first card is a word, and no letter of the English alphabet is asked alone unless it was missed

#### Scenario: Learns fewer letters than thought
- **WHEN** letters of one teaching group keep being missed when asked alone
- **THEN** that group is taught with its models

### Requirement: A new letter in passing
A letter the learner's own alphabet lacks, a letter that looks and sounds the same in a script they write, and a known letter with a mark SHALL be shown once and then practised in words. Missed there, it SHALL be asked alone and learned the ordinary way.

#### Scenario: ñ
- **WHEN** ñ was written once after its model
- **THEN** words with ñ may be asked from memory

### Requirement: False friends take care
No more than two letters that look like one the learner knows and sound otherwise SHALL be begun and not yet met at a time, and none SHALL skip steps because its model was written quickly.

#### Scenario: Cyrillic for who writes Latin
- **WHEN** в and н were begun and neither was written from memory yet
- **THEN** р waits

### Requirement: A word written right at first sight is learned
For an adult whose known languages are known to the app, a word written from memory the first time it is asked SHALL count as learned when it was readable, quick, and done without help or a second try. Its first review SHALL come days later, the later the nearer the word is to a known language. Otherwise it SHALL be asked again on another day, as before.

#### Scenario: A cognate
- **WHEN** a Spanish speaker writes "animal" in French at once, quickly and readably
- **THEN** the word does not come back in the cards for about two weeks

#### Scenario: A slow answer
- **WHEN** the same word took twice the usual time
- **THEN** it is asked once more on another day before it counts as learned

### Requirement: The learner's results set the pace of new words
New words SHALL have no fixed limit while they come out right. After a missed word no new one SHALL come before another word was written right. The wait before first reviews SHALL grow or shrink with how such reviews came out.

#### Scenario: Half learned in an older version
- **WHEN** a stored word was written right from memory once and is not learned yet
- **THEN** it is asked before words the learner has never met

#### Scenario: A miss
- **WHEN** a word was missed and others are being learned or due
- **THEN** the next word is not a new one

### Requirement: Reviews leave room for new words
While new words go well and few words are due, reviews SHALL take about a third of the cards at most; a word that is probably still known MAY wait. With many words due, reviews SHALL come first.

### Requirement: The pace goes by nearness and results
How many letters are begun at once, the share of words and the length of the first words SHALL follow the nearest of the languages understood. What a letter needs to count as known SHALL be the same for everyone.

#### Scenario: Progress from before
- **WHEN** a learner with stored progress gets this version
- **THEN** every state and date stays as it was, and nothing more is due than before

### Requirement: Korean blocks are learned in words
A block whose letters are known SHALL be practised in words that hold it instead of alone, and a right word SHALL count for its letters.

#### Scenario: 나무
- **WHEN** ㄴ ㅏ ㅁ ㅜ are known
- **THEN** 나무 may be asked, without cards for 나 and 무 first

### Requirement: The first word soon
In a new alphabet the letters that complete a short word SHALL come first until a few words can be written. The very first word MAY be made of letters that were each written only once after their model; it SHALL be shown with its own model. After it, a word holds at most one letter not known yet, as before.

#### Scenario: Korean
- **WHEN** the letters of a short word were each written once
- **THEN** the word is shown, to be copied, in the first session
