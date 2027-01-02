# Design: journeys

Pictures of today: `pictures/before-landscape.jpg`, `before-portrait.jpg`, `before-phone.jpg`. The plan: `pictures/after-sketch.svg`.

## 1. What there is today

C: cards, S: Scribbles. Every key is in `Profile.settings`.

| where (tab) | what it says | what it does | works on | default | key |
|---|---|---|---|---|---|
| pen | tip | shape of the nib | C S | reed | `pen.tip` |
| pen | size | width of the line | C S | medium | `pen.size` |
| pen | feels pressure, tilt | the line widens | C S | on, off | `pen.pressure`, `pen.tilt` |
| pen | ink, drops | colour, glitter | C S | blue-black, none | `pen.color`, `pen.shimmer` |
| hand | left handed | the book and the card turn round | all | off | `pen.leftHanded` |
| hand | write with my finger | a finger leaves ink; the first pen stroke locks it out for the session | C S | on | `touchWriting` |
| hand | check it by itself | grades when the writing looks finished | C S | on | `autoCheck` |
| hand | after a wait | length of that wait | C S | quick (a child: patient) | `checkPace` |
| hand | go on when it is right | next card by itself | **C only** | on | `autoAdvance` |
| mouth | mute, read words aloud | the voice | C S; **words: C only** | off, on | `ttsMuted`, `autoSpeakWords` |
| mouth | for a letter | what is said after a letter | **C only** | a word | `letterAudioMode` |
| mouth | it speaks | speed | C S | normal | `speechRate` |
| mouth | better voice for ... | fetches a voice (web, sometimes) | all | | |
| mouth | I practise now | which of my languages | C S | all | pref `practiceFocus` |
| mouth | this word in another language | does something now, no setting | **C only** | | |
| eye | size | the writing box | **C only** | auto | `writingSize` |
| eye | hints come | waits of the help in the box | C S | normal | `hint.speed` |
| eye | and show | how far the help goes by itself | C S | strokes | `hint.progress` |
| eye | notes on calligraphy | also notes on beauty | C S | on | `calligraphyFeedback` |
| eye | adapt to my own style | learns my letter shapes | C | on | `localAdaptation` |
| eye | shine on fine writing | glitter as praise | C S | on | `shine` |
| bulb | turn by itself | next Scribble by itself | **S only** | slow | `scribble.next` |
| bulb | hints start | notes round a new Scribble | **S only** | off | `scribble.hints` |
| bulb | scribbles from | the least that is asked | **S only** | letters (r4-pace: words) | `scribble.from` |
| bulb | topics | what Scribbles are about | **S only** | my topics | `scribble.topic` |

Elsewhere: Languages (what I know, what I learn, my topics), Alphabets (which hand, thumbs on styles), start (this run, start over), Settings (ways to four of the five tabs, install, my speed, erase, beta, thanks). Top tabs: Scribbles, the five drawings, mix, letters, words, review. Side tabs: five sections, and start, so far, now. Beside the box: tick, eraser, grey shape, eye (closed, open, pencil). Stored without a control: `showKnownSlot`, `reward`, `thermo`, `open.last`, the Scribbles' memory.

### Overlaps and contradictions

1. **Going on by itself is two settings with two names on two pages.** Who unticks "go on when it is right" still has Scribbles turn by themselves.
2. Hints stand on two pages. "hints come" also changes Scribbles, and nothing says so.
3. "I practise now" and an action stand under the mouth, where nobody looks for a language.
4. "size" is on two pages and means the pen here and the box there. The box size does nothing on Scribbles, and nothing says so.
5. The wait can be chosen while checking by itself is off. It then does nothing.
6. Settings lists four of the five pages.
7. **The bulb means two things**: on a Scribble it brings hints, on the edge it leads to the topics. The eye means hints on a card.
8. "Hand", "Eye" and "Ideas" name the drawing, not what is behind it.
9. On a phone the five pages share one tab that shows the last one opened: a pen, for who never opened any. Nothing tells of the others.
10. The app's own texts are English only. For others the drawings and a live example must carry the meaning.

## 2. Who comes, and when

| learner | needs a menu when | notices | thinks today | with this change |
|---|---|---|---|---|
| a friend, first time | the app checks before they are done; the page turns too soon; it talks on a bus | five drawings, no reason to touch them | the hand is for dragging, the eye for looking, the bulb for hints | the name under the drawing; a note from "hand" right after the check that came too soon; the example shows wait, tick and next page |
| returning learner | wants more, or less, help; is bored by the topics | remembers a drawing, not which | tries two or three | "help" and "topics" are words; Settings lists all five in a sentence each |
| the owner | changes one thing between two cards | knows the places | | the pages keep place, colour and drawing; five things moved (below) |
| a left-hander | on the first page: the hand lies on the icons | the hand | right | first line of "hand", as now |
| on a phone | as above, and the box too small | one tab with a pen | "my pen" | the one tab shows sliders, and the row of drawings has its names |
| not an English reader | as above | drawings only | guesses | the axolotl does it before their eyes: no words needed |

Back is the same for all: "back" at the top of the page, or any exercise's tab; the card or Scribble lies there as it was left.

## 3. The groups

Six, each for one question. The owner decided on the sixth, "pace", with a rabbit (§8).

| tab | the question | holds | moved here |
|---|---|---|---|
| ink (pen) | what do I write with? | tip, width, pressure, tilt, ink, drops | |
| hand (hand) | how do I write? | left handed, finger, box size | box size from the eye |
| pace (rabbit) | what happens when I lift the pen, and how soon? | check, wait; next card, next Scribble | checking and the next card from the hand, next Scribble from the bulb |
| voice (mouth) | what do I hear? | mute, words, letters, speed, better voices | |
| help (eye) | what am I shown? | hint speed, how far they go, the notes a Scribble opens with; calligraphy, my style, shine | the notes from the bulb |
| topics (open book) | what do I practise? | languages now, this word in another language, Scribbles from, topics | the languages from the mouth |

Words say where a thing works: "next card", "next Scribble", "box on cards". While checking by itself is off, the wait is pale; it can still be chosen. The bulb leaves the edge and stays what it is on a Scribble: a hint.

Settings keeps what is about the app and not about writing: the ways to all six, install, my speed, my data (the sharing switch goes there), erase, beta, thanks. The run's first page keeps its sentence about checking, which now leads to "pace".

**Room for what comes.** Whimsicalness: a row on topics, over the topics. Transliteration: a row on help, under the notes of a Scribble. Scratch-out: a tick on hand, if it ever needs one. The topics and the axolotl give way first, so a phone stays one page.

Left out on purpose: a menu that changes with the page one comes from. Things would move about, and each page already says what it is for.

## 4. Names and drawings

A name of one word under each drawing of the top edge, in the marker of the other tabs, wherever the edge is high enough (iPad and laptop). On a phone the shared tab shows three ballpoint sliders and the row on the page has the names.

## 5. Notes that come once

A strip of paper with one line in ballpoint, and a small copy of the tab it means, slides up at the foot of the page (`pictures/note.jpg`), in the corner away from the hand that writes. The foot keeps 1.6 rules for the page's number on every page, so nothing to read, write in or tap is ever there. Under the tab itself, where it came from first, there is only a third of a rule above the title.

| tab | moment | says |
|---|---|---|
| pace | a check came by itself and refused | checked too soon? the wait is here |
| pace | a page went on by itself, the second time | it turns by itself. or not: here |
| help | the strokes came by themselves, the second time | more help, or less: here |
| voice | a word was read aloud, the second time | louder, slower, silent: here |
| ink | not picked yet, from the second launch on, after the first verdict | a new ink each time, until I pick one here |
| topics | the third Scribble is right | other topics are here |

It never comes while the pen is down, leaves at the next touch or after nine seconds, and there are two minutes between two notes. A tap on it opens the page. A tab is **known**, and silent for good, once its page was opened, its note stood for three seconds, or one of its settings was ever changed. So the owner will see none for the pages in use. Stored as `menu.known`, a list of names.

## 6. The axolotl

`MenuExample` (`pages/quick/example.dart`) draws the figure with the learner's own settings, with the real waits. It plays once when the page opens and once after each change, then lies still; with reduced motion only the last picture is there.

- ink: written on the paper to try, with this tip, width, ink and glitter. It goes when the learner writes there.
- hand: the box in its size, and the pen, and the finger if it writes, on the side of the hand.
- pace: the arc of the wait, the tick, and the corners of a card and a Scribble that turn or do not; below them the rabbit (§8).
- voice: the axolotl speaks, and its words light up at the chosen speed; muted, it is crossed out.
- help: the box goes blank, glimpse, shape, red strokes, as fast and as far as chosen; beside it a Scribble with no, few or many notes.

**Seam with `r4-axolotl`.** Its commit 68d5e76 is merged here unchanged. The page of the ink shows its `AxolotlSample`; `MenuExample` draws the same figure and ink (`lib/axolotl/`) for the waits, the steps of a hint and the voice, which the sample does not show.

## 7. Another ink each launch

`launchInks` lists pairs of an ink and a glitter in which hue neighbours are far apart. Each ink has at least 4.5 to 1 on the paper, 3 to 1 where it glitters most, and keeps a clear distance from the teacher's red and amber to normal, red-blind, green-blind and blue-blind eyes; a test works that out. The place in the list is the pref `ink.launch`, so nothing is written to the learner's settings.

**Picked** means that `pen` has a stored `color`. Circling an ink or a drop, also the one already there, stores both for good. Changing the tip or the hand no longer stores a colour that nobody chose. Who has a stored pen from before keeps it, also if it is blue-black: nothing set may change. Until then the circle is in pencil.

## 8. Pace and its rabbit

**How soon hints come stays on help.** It means nothing without how far they go, which stands beside it, and its example is there. Who wants help sooner looks for help.

**The drawing.** Five were drawn and looked at in the size of a tab (`docs/ux/rabbit/versions.png`, from `tool/rabbit/versions_shots_test.dart`). Ears up, from the front, is a rabbit at 24 pixels. Ears down became a dog, a folded ear became a tangle, and a whole body is too small there. It has the dot eyes, the cheeks and the smile of the axolotl, and no whiskers, so it is no cat.

**On the page** it runs on the ground below the example. It sits for "patient", hops for "normal" and dashes for "quick", and takes as long from the box to the tick as the check really waits. After a change of what comes next it goes on to the pages: sitting for "slowly" and "I turn", dashing for "quickly". Then it stays where it is. With reduced motion it is there at once.

**Room.** Six tabs, the Scribbles label and four modes stand side by side where the page is at least 600 wide (an iPad mini upright), or 410 for each page of a spread. In smaller windows and on phones the settings share one tab, and the six stand in a row on the page. Before, that began at 530: eleven tabs would have left the modes too narrow to read. The order is from the tool to the content: ink, hand, pace, voice, help, topics. Mint is used by no other tab.
