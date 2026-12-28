# Practice modes and pacing: research note

Written 2026-12-28 for the OpenSpec change `openspec/changes/practice-modes`. It answers four questions: which exercise types work and which are liked; how hard a card should be and in what order cards should come; what Valve published about the Left 4 Dead director and how far it carries over; and which motivation devices help or harm.

## 1. How the sources were read

Most publishers and repositories cannot be reached from this forge. So each source below carries one of these marks:

| Mark | Meaning |
|---|---|
| **full** | The whole document was read |
| **abstract** | Only the abstract was read, from the OpenAlex record (`https://api.openalex.org/works/doi:<DOI>`) or the Semantic Scholar record (`https://www.semanticscholar.org/paper/<id>`). Anything said to be in the body of the paper is marked "not verified" |
| **second-hand** | Read only as quoted on another page |
| **not opened** | Could not be reached. No claim rests on it |

Read in full: Valve's two slide decks (from the Internet Archive's copy of Valve's publications), the Anki manual (from its source on GitHub), and the code of the `fsrs` package the app uses. **Every journal article is abstract only.** Quotes are verbatim from the record read. The reading was done by two helper agents in this session; the phase slide of Booth's deck was checked again in the extracted text.

A claim marked **[J]** is this note's judgement and has no source.

## 2. Exercise types: what teaches and what is liked

### 2.1 Writing from memory (retrieval)

- Roediger & Karpicke 2006, *Psychological Science* 17(3). doi 10.1111/j.1467-9280.2006.01693.x. **abstract.** "on the delayed tests, prior testing produced substantially greater retention than studying, even though repeated studying increased students' confidence in their ability to remember the material." Prose passages, students; nothing about writing shapes.
- Dunlosky et al. 2013, *Psychological Science in the Public Interest* 14(1). doi 10.1177/1529100612453266. **abstract.** "Practice testing and distributed practice received high utility assessments"; interleaved practice "moderate"; rereading "low". A narrative review: no effect sizes.
- Kang 2010, *Memory & Cognition* 38(8). Semantic Scholar 721dd22f3a3b2c10e4ce89052041e74676dab3af. **abstract.** The nearest study to this app: "the subjects who had practiced retrieval were more accurate at writing/drawing the Chinese characters than were those who had studied repeatedly", tested after 10 minutes and after 24 hours, and "the subjects seemed unaware that retrieval practice was more effective". The comparison was with restudy, not with copying; the longest delay was a day.

Supports: recall cards as the core of every mode, and spaced review as the best supported use of two minutes. Does not show: a comparison of recall with overt copying for a foreign script. None was found.

### 2.2 Handwriting against typing or looking

- Longcamp et al. 2005, *Acta Psychologica* 119(1). **abstract.** Children of 3 to 5 copying letters by hand or by typing: better letter recognition after handwriting "in the older children".
- Longcamp et al. 2008, *Journal of Cognitive Neuroscience* 20(5). doi 10.1162/jocn.2008.20504. **abstract.** Adults, new characters: "stronger and longer lasting (several weeks) facilitation in recognizing the orientation of characters that had been written by hand compared to those typed."
- Wiley & Rapp 2021, *Psychological Science* 32(7). doi 10.1177/0956797621993111. **abstract.** Adults (N = 42), typing, visual and writing conditions: "handwriting compared with nonmotor practice produces faster learning and greater generalization to untrained tasks". That the script was Arabic is not in the abstract: not verified.
- Araújo, Domingues & Fernandes 2022, *Educational Psychology Review* 34(3). **abstract.** Meta-analysis, 50 experiments, 1525 participants: handwriting training g = 0.58, "larger for fine-grained, g = 0.93, than coarse-grained, g = 0.19" visual discrimination. The authors read the gain as perceptual learning rather than the motor act.
- Against: Lu, Ostrow & Heffernan 2019, *AERA Open* 5(4). doi 10.1177/2332858419890326. **abstract.** Preregistered; the title calls handwriting practice an ineffective use of instructional time. The direction of the effect is not in the abstract: not verified.

Supports: writing by hand for learning shapes, most for look-alikes. Does not show: finger against pen, or retention past weeks.

### 2.3 Reading and writing feed each other only in part

- Xu, Chang, Zhang & Perfetti 2013, *Foreign Language Annals* 46(3). doi 10.1111/flan.12040. **abstract.** "reading produced superior meaning and sound recalls"; "In developing the skill of reproducing characters from memory, writing was superior."
- Guan et al. 2011, *Journal of Educational Psychology* 103(3). doi 10.1037/a0023730. **abstract.** Writing helped "word recognition and … character-meaning links but not … the character-phonology link."
- Conrad 2008, *Journal of Educational Psychology* 100(4). doi 10.1037/a0012544. **abstract.** Grade 2, first language: "transfer from spelling to reading was greater than transfer from reading to spelling."

Supports: no reading-only mode; a reading card does not stand in for a writing card. Writing does not teach the sound, so the voice stays on cards.

### 2.4 Tracing and copying

- Naka 1998, *Memory & Cognition* 26(4). **abstract.** Children: "The advantage of writing was decreased … when subjects were instructed to trace or write without feedback".
- Thomas 2015, *Language Learning* 65(3). doi 10.1111/lang.12128. **abstract.** 75 adult learners of Japanese: writing in the air had "a small but statistically significant advantage … compared to … iterative paper-and-pen copying."
- Joseph et al. 2012, *Psychology in the Schools* 49(2). doi 10.1002/pits.20622. **abstract.** Meta-analysis: cover-copy-compare was "effective for helping students acquire and become fluent in academic skills." School spelling and maths, mostly single-case designs.
- Hsiung et al. 2017, *Computers in Human Behavior* 74. **abstract.** 91 participants: emphasis on correct stroke order "demonstrated no significant impact on the effectiveness of recognizing and writing Chinese characters." Legibility and speed were not measured, so this says nothing against stroke guidance for the hand.

Supports: the app's ladder (trace and copy as steps toward recall, not as an end), and no copy-only mode on a sticker. That copying is calming or liked rests on the weak calligraphy trials already cited in `docs/research/pedagogy.md` §6.1.

### 2.5 Speed and time pressure

- Nation 2007, "The Four Strands", *Innovation in Language Learning and Teaching* 1(1). doi 10.2167/illt039.0. **abstract.** "roughly equal amounts of time given to each strand", fluency being one of four. The conditions of the fluency strand (easy, familiar material; pressure to go faster) are in the body: not verified.
- Kellogg, Hopko & Ashcraft 1999, *Journal of Anxiety Disorders* 13(6). **abstract.** N = 30: "the timing manipulation negatively affected arithmetic performance in both high and low anxious participants".
- Grays, Rhymer & Swartzmiller 2017, *Journal of Behavioral Education* 26(2). **abstract.** 81 pupils: "more digits correct during explicit timing".
- Caviola et al. 2017, *Frontiers in Psychology* 8:1488. doi 10.3389/fpsyg.2017.01488. **abstract.** Review of 19 articles on time pressure and anxiety: "currently there is not much evidence of clear associations."

Mixed, and none of it is about handwriting or adults learning for pleasure. Supports nothing strong either way. **[J]** A clock on the card would work against the calm of the notebook and against a grader that judges shape; speed stays measured and unshown, as today.

### 2.6 Look-alikes side by side

- Kang & Pashler 2012, *Applied Cognitive Psychology* 26(1). doi 10.1002/acp.1801. **abstract.** "interleaving paintings by different artists enhances discriminative contrast".
- Carvalho & Goldstone 2014, *Memory & Cognition* 42(3). **abstract.** "interleaved study results in better generalization for categories with high within- and between-category similarity, whereas blocked presentation results in better generalization for categories with low … similarity."
- Birnbaum et al. 2013, *Memory & Cognition* 41(3). **abstract.** "temporal spacing was harmful when it interrupted the juxtaposition of interleaved categories".
- Brunmair & Richter 2019, *Psychological Bulletin* 145(11). doi 10.1037/bul0000209. **abstract.** 59 studies: interleaving g = 0.42 overall; "An advantage of blocking compared with interleaving was found for studies based on words (g = -0.39)."
- Wiley, Wilson & Rapp 2016, *JEP: Human Perception and Performance* 42(8). doi 10.1037/xhp0000213. **abstract.** Arabic letters are confused differently by novices and experts. No training study on Arabic dotted pairs was found.

Supports: asking the two letters of a look-alike pair one after the other, with nothing between (the planner's contrast cards do this). Does not support: mixing similar words on purpose. All of it is recognition and category learning, not production.

### 2.7 Dictation

No direct experimental source was found for "hear, then write" in learning a second script. The nearest, Guan et al. (§2.3), says writing does not by itself build the link to sound. So a dictation-only mode has no evidence for or against. **[J]** It is left for later.

### 2.8 What learners like is not what teaches

- Kornell & Bjork 2008, *Psychological Science* 19(6). doi 10.1111/j.1467-9280.2008.02127.x. **abstract.** "Participants rated massing as more effective than spacing, even after their own test performance had demonstrated the opposite."
- Karpicke, Butler & Roediger 2009, *Memory* 17(4). doi 10.1080/09658210802647009. **abstract.** 177 students: "A majority of students repeatedly read their notes or textbook … but relatively few engage in self-testing".
- Rosell-Aguilar 2018, *Computer Assisted Language Learning* 31(8). doi 10.1080/09588221.2018.1456465. **abstract.** Survey of 4095 users of a language app: "Most users are at beginner level and learn for personal interest." Which exercise types they prefer is not in the abstract.
- García Botero, Questier & Zhu 2019, *CALL* 32(1-2). doi 10.1080/09588221.2018.1485707. **abstract.** 118 students: questionnaires called the app fun, "but interviews reveal a lack of sustained motivation … reflected in the low usage".
- Loewen et al. 2019, *ReCALL* 31(3). doi 10.1017/s0958344019000065. **abstract.** Nine learners over a semester: flexibility and game elements viewed "positively", with "variability in motivation" and "frustration with instructional materials".

**No source read here says which exercise types learners of a script ask for.** The user's own request (letters, words, quick review) is the only direct evidence of demand in this note, and it is one person's. The literature does say that stated liking predicts neither learning nor use.

### Summary for question 1

| Exercise | Evidence that it teaches | Evidence that it is liked or keeps people | Place |
|---|---|---|---|
| Writing from memory, spaced | strong for memory in general; one close study for characters (abstracts) | learners underrate it | the core of every mode; `review` |
| Handwriting itself | consistent for shapes, most for look-alikes (abstracts, one meta-analysis) | none read | unchanged |
| Tracing, copying | weaker than free writing; fine as steps | weak | the ladder, and relief cards |
| Reading | helps meaning and sound, not production | none read | cards the planner already has; no mode |
| Look-alike pairs | moderate, for telling apart, when side by side | none read | stretch cards; a `tricky` mode later |
| Dictation | none found | none found | cards the planner already has; a `by ear` mode later |
| Speed under a clock | mixed | none read | not built |
| Free choice of what to practise | raises motivation (§5.4), no evidence on learning here | yes | the modes themselves |

## 3. How hard, and in what order

### 3.1 The "85% rule"

Wilson, Shenhav, Straccia & Cohen 2019, *Nature Communications* 10:4646. doi 10.1038/s41467-019-12552-4. **abstract.** "For all of these stochastic gradient-descent based learning algorithms, we find that the optimal error rate for training is around 15.87% or, conversely, that the optimal training accuracy is about 85%." Derived for binary classification and shown in artificial and "biologically plausible" neural networks. No human experiment, no recall, no writing, no motivation. It is a centre to aim near, not a law.

### 3.2 What happened when difficulty was varied with real learners

- Lomas, Patel, Forlizzi & Koedinger 2013, CHI '13. doi 10.1145/2470654.2470668. **abstract.** Two experiments ("10K and 70K subjects") with a maths game: "in almost all cases, subjects were more engaged and played longer when the game was easier … Troublingly, we also found that the most engaging design conditions produced the slowest rates of learning."
- Lomas et al. 2017, CHI '17. doi 10.1145/3025453.3025638. **abstract.** "Moderately difficult levels were most motivating when self-selected; yet, when difficulty was blindly assigned, the easiest games were most motivating." Also, "close games" (n = 6511) were "beneficial".
- Jansen et al. 2013, *Learning and Individual Differences* 24. **abstract.** 207 children, three pre-set success rates: "the higher the pre-set success rate, the more problems were attempted, and the larger the improvement in math performance". The gain came through more practice. The three rates are not in the abstract.
- Klinkenberg, Straatemeier & van der Maas 2011, *Computers & Education* 57(2). **abstract.** Math Garden samples items "with a mean success probability of .75". A design choice, not a tested optimum.
- Papoušek, Stanislav & Pelánek 2016, ITS 2016. doi 10.1007/978-3-319-39583-8_28. **abstract.** Geography facts: "easy questions are better for short term engagement, whereas difficult questions are better for long term engagement and learning."
- Pelánek 2016, "Applications of the Elo rating system in adaptive educational systems", *Computers & Education* 98. doi 10.1016/j.compedu.2016.03.017. **abstract.** Elo is "simple, robust, and effective" for such systems. No target rate.

These do not agree on a number. They agree on a trade: ease keeps people practising, difficulty teaches more per card, and people accept difficulty they chose.

### 3.3 Hard but successful

- Pyc & Rawson 2009, *Journal of Memory and Language* 60(4). **abstract.** "difficult but successful retrievals are better for memory than easier successful retrievals."
- Kornell, Hays & Bjork 2009, *JEP: LMC* 35(4). doi 10.1037/a0015729. **abstract.** "Unsuccessful retrieval attempts enhanced learning", with verbal material and feedback at once.
- Butterfield & Metcalfe 2001, *JEP: LMC* 27(6). doi 10.1037/0278-7393.27.6.1491. **abstract.** "highly confident errors were the most likely to be corrected".
- Bjork's "desirable difficulties": **not opened** (no abstract reachable). Not used.
- Hiroto & Seligman 1975, *JPSP* 31(2). doi 10.1037/h0076270. **abstract.** Helplessness after insoluble problems. Nothing was found on runs of ordinary misses in practice systems.

Supports: a few cards that are hard but likely to succeed. Nothing here tests errors in producing strokes, where a wrong movement practised may differ from a wrong word recalled. That a run of three misses discourages is **[J]**.

### 3.4 Starting and ending on something easy

- Finn 2010, *JEP: LMC* 36(6). doi 10.1037/a0020605. **abstract.** "An extremely effortful study episode extended by a more moderate interval was preferred to a shorter, unextended interval, despite better test performance following the shorter interval. Future study choices reflected this preference."
- Finn & Miele 2016, *JEP: LMC* 42(1). doi 10.1037/xlm0000150. **abstract.** Five experiments: "test-takers' bias in favor of test experiences that start or end on a high note."
- Weinstein & Roediger 2012, *Memory & Cognition* 40(5). **abstract.** Easy-to-hard order "produced more optimistic performance evaluations … even though performance on the two versions did not differ significantly".
- Kahneman et al. 1993, *Psychological Science* 4(6); Redelmeier & Kahneman 1996, *Pain* 66(1). **abstracts.** The peak and the end weigh most in how an episode is remembered (pain, not learning).

Supports: an easy opening and an easy close make a round feel better and more worth repeating. It does not make it teach more, and in Finn 2010 it cost some test performance. So it is kept short.

## 4. Valve's director

### 4.1 What Valve published

Michael Booth, "The AI Systems of Left 4 Dead", keynote at AIIDE 2009, 95 slides. **full**, from `https://archive.org/download/valve-publications/2009/ai_systems_of_l4d_mike_booth.pdf` (Valve's own addresses are blocked here). Page numbers are PDF pages.

- p. 78: "Algorithmically adjusting game pacing on the fly to maximize "drama" (player excitement/intensity)". "Constant, unchanging combat is fatiguing • Long periods of inactivity are boring • Unpredictable peaks and valleys of intensity create a powerfully compelling and replayable experience".
- p. 79: "Estimate the "emotional intensity" of each Survivor • Track the max intensity of all 4 Survivors • If intensity is too high, remove major threats for awhile • Otherwise, create an interesting population of threats".
- p. 80: "Increase Survivor Intensity • When injured by the Infected, proportional to damage taken • When the player becomes incapacitated • When player is pulled/pushed off of a ledge by the Infected • When nearby Infected dies, inversely proportional to distance • Decay Survivor Intensity towards zero over time • Do NOT decay Survivor Intensity if there are Infected actively engaging the Survivor".
- p. 81, the four phases:
  - "Build Up • Create full threat population until Survivor Intensity crosses peak threshold"
  - "Sustain Peak • Continue full threat population for 3-5 seconds after Survivor Intensity has peaked • Ensures minimum "build up" duration."
  - "Peak Fade • Switch to minimal threat population ("Relax period") and monitor Survivor Intensity until it decays out of peak range • This state is needed so current combat engagement can play out without using up entire Relax period."
  - "Relax • Maintain minimal threat population for 30-45 seconds, or until Survivors have traveled far enough toward the next safe room, then resume Build Up."
- p. 82: the minimal population has "No Wanderers until team is "calm" • No Mobs • No Special Infected (although existing Specials may attack)", and "Boss Encounters NOT affected by adaptive pacing".
- p. 92: "Algorithm adjusts pacing, not difficulty • Amplitude (difficulty) is not changed, frequency (pacing) is". "Survivor Intensity estimation is crude, yet the resulting pacing works".
- p. 64: "Structured Unpredictability": "Not purely random, nor deterministically uniform".

Michael Booth, "Replayable Cooperative Game Design: Left 4 Dead", GDC 2009, 71 slides. **full**, same archive. Pages 36 to 41 repeat the pacing slides almost word for word. The "pacing, not difficulty" slide is only in the AIIDE deck.

Developer commentary of the game, node "Stress Levels", Gautam Babbar. **second-hand**: a fan transcription on the Left 4 Dead wiki, read from an Internet Archive dump (revision of 2010-01-31), not checked against the game. "we created a system that tracks each Survivor's 'stress level' by watching for events like 'how much damage you are taking', 'how many zombies have you killed near you' … If a Survivor's stress gets too high, the system will step in and forcibly throttle back the zombie population system to make sure the team gets a break every now and then. These breaks are critical … battle fatigue … a chance to regroup, heal, and reassess … these big, exciting battles are only exciting if there are also periods of quiet". The same node says the system was built after playtests in which some teams fell into "a downward spiral of being overwhelmed".

Numbers the slides do not give (the threshold 0.9, a 15-second minimum build-up) appear in lists of console variables on Valve's community wiki, read from a dump, for the arcade edition and Left 4 Dead 2. They are **second-hand** and not used.

### 4.2 What Valve did not publish

- No measurement that the pacing raises enjoyment or play time. The evidence offered is the analogy with Counter-Strike, playtests, and "the resulting pacing works".
- No threshold, decay rate or scale in the slides.
- Nothing about skill. The slides list four inputs and call the estimate crude.

Common claims the material does not support: that the director adjusts difficulty to skill (the AIIDE deck says the opposite; the commentary is softer); that it gives struggling teams more supplies; that it averages the team (it takes the maximum); that Build Up is a ramp (it is the full population until the threshold); that Relax means no enemies.

Gabe Newell's 2008 essay in *Edge*: **not opened**.

### 4.3 Does adaptive pacing or difficulty help? Other studies

All **abstract** only.

- Hunicke 2005, "The case for dynamic difficulty adjustment in games", ACE '05. doi 10.1145/1178477.1178573. "preliminary evaluation results which challenge common assumptions about player enjoyment and adjustment dynamics." What Hamlet measured and whether players noticed is not in the abstract: not verified.
- Denisova & Cairns 2015, "Adaptation in Digital Games", CHI PLAY. doi 10.1145/2793107.2793141. A hidden adaptive timer: "players in the experimental group found the game more immersive."
- Denisova & Cairns 2015, "The Placebo Effect in Digital Games". doi 10.1145/2793107.2793109. Being told a game adapts raised immersion "while it is not present in the game."
- Lomas et al. 2017 (§3.2): suspense in close games helped.

Small, mixed, and about games played for fun. None tests a build, peak and relief cycle in learning.

### 4.4 Where the analogy stops

Set out in the design (D12). In short: Valve paces and says it does not change difficulty, and this design does change the difficulty of the next card; Valve's intensity is arousal in a fight, and strain here is mostly failure; players want the peaks, learners do not want the misses; Valve's relief is a thinner world, and relief here is still a card; Valve counts seconds, and a learner sets the pace, so phases are counted in cards.

## 5. Motivation

### 5.1 Rewards and feedback

- Deci, Koestner & Ryan 1999, *Psychological Bulletin* 125(6). doi 10.1037/0033-2909.125.6.627. **abstract.** 128 studies: "engagement-contingent, completion-contingent, and performance-contingent rewards significantly undermined free-choice intrinsic motivation (d = -0.40, -0.36, and -0.28, respectively)". "Positive feedback enhanced both free-choice behavior (d = 0.33) and self-reported interest (d = 0.31)." Mostly tangible rewards; not apps.
- Lepper, Greene & Nisbett 1973, *JPSP* 28(1). doi 10.1037/h0035519. **abstract.** Preschool children drawing: less later interest in the expected-award condition "than subjects in either of the other two conditions" (unexpected award, no award).
- Ryan, Rigby & Przybylski 2006, *Motivation and Emotion* 30(4). **abstract.** "perceived in-game autonomy and competence are associated with game enjoyment". Correlational.

### 5.2 Points, badges, leaderboards

- Sailer & Homner 2020, *Educational Psychology Review* 32(1). doi 10.1007/s10648-019-09498-w. **abstract.** Small positive effects of gamification on cognitive (g = .49), motivational (g = .36) and behavioural (g = .25) outcomes; "effects on motivational and behavioral outcomes were less stable."
- Mekler et al. 2017, *Computers in Human Behavior* 71. **abstract.** "game elements did not significantly affect competence or intrinsic motivation", while "points, and especially levels and leaderboard led to a significantly higher amount of tags generated".
- Hanus & Fox 2015, *Computers & Education* 80. **abstract.** 71 students, two classes: "students in the gamified course showed less motivation, satisfaction, and empowerment over time". Not randomised; a corrigendum of 2018 was **not opened**.
- Sailer et al. 2017, *Computers in Human Behavior* 69. doi 10.1016/j.chb.2016.12.033. **abstract.** "badges, leaderboards, and performance graphs positively affect competence need satisfaction".

Mixed. The safest reading: such elements raise how much is done, not the wish to do it.

### 5.3 Streaks

- Silverman & Barasch 2023, *Journal of Consumer Research* 49(6). doi 10.1093/jcr/ucac029. **abstract.** Seven studies: "intact streaks highlighted via behavioral logs increase consumers' subsequent engagement in that behavior, relative to when broken streaks are highlighted", "amplified when consumers attribute a break in the streak to themselves" and "attenuated when consumers can "repair" a broken streak."
- Duolingo's own figures on streaks: **not opened** (its blog is blocked). Not used.

### 5.4 Choice

Patall, Cooper & Robinson 2008, *Psychological Bulletin* 134(2). doi 10.1037/0033-2909.134.2.270. **abstract.** 41 studies: "providing choice enhanced intrinsic motivation, effort, task performance, and perceived competence", more "when 2 to 4 successive choices were given" and "for children compared to adults". See also Lomas 2017 in §3.2: difficulty is better taken when chosen.

### 5.5 Progress toward a near goal

- Kivetz, Urminsky & Zheng 2006, *Journal of Marketing Research* 43(1). doi 10.1509/jmkr.43.1.39. **abstract.** People speed up as a goal nears, and "the illusion of progress toward the goal induces purchase acceleration".
- Nunes & Drèze 2006, *Journal of Consumer Research* 32(4). doi 10.1086/500480. **abstract.** A head start of two stamps "increases the likelihood of task completion"; the authors call it "artificial advancement".

The mechanism is real and is easily used to mislead. A true count of cards in a round uses it honestly; an invented head start would not.

### 5.6 Dark patterns

- Zagal, Björk & Lewis 2013, "Dark Patterns in the Design of Games", FDG 2013. **abstract.** Design elements "whose purpose can be argued as questionable and perhaps even unethical". The named patterns are in the body: not verified.
- Gray et al. 2018, CHI '18. doi 10.1145/3173574.3174108. **abstract.** Patterns "where user value is supplanted in favor of shareholder value."

Both are conceptual. They give names, not measurements.

## 6. Extra practice and the schedule

- The `fsrs` package, version 2.0.1, as resolved in `pubspec.lock`. **full** (`lib/fsrs.dart` in the pub cache). A review less than one day after the last one uses `_shortTermStability`: stability × e^(w17·(G − 3 + w18)) × S^(−w19), not less than 1 for Good and Easy. With the default weights (w17 = 0.7536, w18 = 0.3332, w19 = 0.1437): Good on stability 1 day gives × 1.29; Good on 10 days gives × 1.00; Easy on 10 days gives × 1.96. A review a day or more later uses the ordinary formula, whose gain shrinks as retrievability nears 1. The app grades a quick, well-shaped recall as Easy, so a second recall on the same day can nearly double an interval. Calculated from the code; not run.
- Anki manual, "Filtered Decks & Cramming". **full**, from `https://cdn.jsdelivr.net/gh/ankitects/anki-manual@main/src/filtered-decks.md`. "If the cards are reviewed soon after they were scheduled however, their new delay will be similar to their previous delay." "the "review ahead" custom study setting is not appropriate for repeated use". With rescheduling off, cards "are returned exactly as they started."
- Anki manual, deck options. **full**, same source. "The default value of 90% will schedule cards so you have a 90% chance of remembering them when they come up for review again."
- Cepeda et al. 2008, *Psychological Science* 19(11). doi 10.1111/j.1467-9280.2008.02209.x. **abstract.** More than 1350 people: "an increase in the interstudy gap at first increased, and then gradually reduced, final test performance." Reviews that come too early are worth less.
- SuperMemo's notes on early repetitions: **not opened**.

Supports: the rule that a card asked before it is due does not move its schedule. The Anki manual is documentation of a design, not evidence that the design is best.

## 7. The simulation

`docs/research/practice-modes/director_sim.lua` (run with `lua`, fixed seed, 4000 rounds of 30 cards per learner). It models only the director of the design: each turn a pool of cards with a true and an estimated chance of success, the director's band, and a learner who misses by chance. "None" picks at random among ordinary and hard cards.

```
learner                           director  success  longest run of misses   rounds with   cards with true    relief cards
                                                     mean   p95   max        3+ in a row   chance <= 0.85     per round
struggling, estimate +0.10 high   none      65.8%    2.85   5     9          56.0%         89.6%              0
                                  on        81.1%    1.51   2     4           3.6%         62.7%              6.6
struggling, estimate +0.20 high   none      60.7%    3.26   6     13         70.5%         100%               0
                                  on        77.6%    1.79   3     6          11.8%         65.0%              8.7
middle, estimate right            none      78.6%    1.94   3     8          19.4%         67.6%              0
                                  on        85.7%    1.24   2     3           0.8%         40.1%              4.1
expert, estimate -0.05 low        none      91.2%    1.15   2     4           1.9%         18.1%              0
                                  on        89.8%    1.08   2     3           0.2%         29.2%              2.3
expert, nothing hard left         none      96.8%    0.64   1     3           0.1%         0%                 0
                                  on        94.8%    0.86   2     3           0.1%         0%                 0.7
```

What this shows: the rules do what they say on made-up learners. A struggling learner's rounds with three misses in a row fall from about half to a few in a hundred, and an expert gets more hard cards, not fewer. What it does not show: anything about a person. The learners are five rows of numbers, the pool is always full, and the baseline is not the planner the app has. The last row is the case the director cannot fix by ordering: when nothing admitted is hard, only new content helps.

## 8. What is only judgement

- Every number of the strain estimate (0.40 for a miss, 0.15, 0.05, the decay 0.60, the bands 0.30 and 0.60).
- The shape of a wave: 5 build cards from 0.90 to 0.78, 1 or 2 hard cards, relief of 1 to 4 cards, 2 opening and 2 closing cards. The sources give a region (roughly 0.75 to 0.90 on average, hard cards that still succeed, an easy end), not these values.
- That the build should ramp. Valve's does not.
- That a run of three misses is what must be avoided.
- The success chance of cards with the model shown (0.88, 0.93, 0.97).
- Two misses before an early card counts as a lapse; the recheck after 3 cards.
- 24 hours and 1 card in 5 for reviews held back by a mode; 10 cards for `review`.
- That `mix`, `letters`, `words` and `review` are the right four. One learner asked for them; no study of what learners of scripts ask for was found.
- That the star and "that was a hard one" will be felt as information and not as a reward to chase.
- That moving "start" and "so far" to the bottom edge is better than six stickers on top.

## 9. Not opened

Blocked from this forge, so nothing was read there: `steamcdn-a.akamaihd.net`, `cdn.cloudflare.steamstatic.com`, `www.valvesoftware.com`, `developer.valvesoftware.com`, `left4dead.fandom.com`, `combineoverwiki.net`, `web.archive.org`, `www.gamedeveloper.com`, `dl.acm.org`, `ojs.aaai.org`, `doi.org`, `www.nature.com`, `journals.sagepub.com`, `www.sciencedirect.com`, `academic.oup.com`, `psycnet.apa.org`, `onlinelibrary.wiley.com`, `www.cambridge.org`, `www.tandfonline.com`, `www.frontiersin.org`, PubMed and PubMed Central, Europe PMC, `eric.ed.gov`, `core.ac.uk`, `osf.io`, `www.researchgate.net`, `docs.ankiweb.net` (the manual was read from its source instead), `supermemo.guru`, `help.supermemo.org`, `blog.duolingo.com`, `research.duolingo.com`. `link.springer.com` answered with errors.

Named above and not opened: Newell's *Edge* essay; Hunicke & Chapman 2004; Alexander, Sear & Oikonomou 2013; Bjork & Bjork on desirable difficulties; SuperMemo on early repetitions; Duolingo on streaks; the corrigendum to Hanus & Fox; the body of every journal article.
