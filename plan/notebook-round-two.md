# Notebook, round two: the owner's requests of 2026-12-31

After trying 1.2.1 on the iPad. In the owner's own terms, nothing left out.
Loved and to be kept: the cover and open page, the look of the Scribbles pages,
the auto-tuning for new learners, the eye and the pencil, the reset button.

## Tabs and pages
1. Scribbles tab: sticks outside like the top tabs (quick, mix, letters, words,
   review), to their left, much larger and older looking, reachable at all times.
2. "Left Handed" toggle in Quick Settings: the edge with the side stickers goes
   to the left. The top stickers stay.
3. All top menus change with page animations, like the side stickers: one page
   turn from any to any, left or right by their relative place. Today Quick
   Settings drops half a page and the others flicker.
4. The small Calligraphy menu moves to the top. It and Quick Settings become a
   few single-page tabs: fountain pen (ink), hand (finger input), mouth
   (speech), eye (size, hint speed, hint progress, style corrections,
   calligraphy feedback and the like).

## Scribbles
5. Sharpie highlight that follows the spoken words, so a learner can read the
   whole sentence at least phonetically.
6. Speech top notch, browser speech well tuned; it has been hit and miss.
7. The Mix scorer's difficulty applies here too: a quick learner soon stops
   getting single letters, then gets words, then full sentences.
8. Full sentences: a few accepted alternatives first. Long-term goal: a local
   model on the device that judges grammar, and whether a word completes the
   sentence ("The white cat [____] over the table" takes many words, but not
   every correctly written word).
9. Quick practice cards are broken: overflowing, overlapping elements.
10. A single character asked in the middle of a word looks clearly different:
    narrower, a small padded box, dashed dots instead of solid.
11. Hints: not all at the top like regular notes, but random little notes around
    the page, with mistakes and similar spellings struck out.

## Practice page
12. Bring back "reset to the grey shape": clears ink and strokes, starts with
    the shape in the background.
13. Stroke order for whole words again ("the magic sauce"), and on Scribbles
    pages after a slightly longer time.

## Feedback
14. Actionable sentences. Green highlighter: progress. Yellow: acceptable, could
    improve. Then clear errors. "Steady lines", "a part is missing" and "extra
    parts" tell the learner nothing.
15. Research by a Fable agent: how calligraphy is taught, and its short cues
    ("purposeful strokes", "don't rush the tail", "round well the top").
16. Colours on the written ink itself: a 10-letter word with 2 small errors shows
    where they are. With several errors, the most important one, or the
    catch-all "doesn't look correct".

## Ink
17. Erase by scribbling over: a squiggle over a glyph removes everything it
    touches, while writing and after grading, without restarting the word.

## Not now
- No syncing of local progress. First each of web, Apple and Android is strong
  and complete by itself; then their progress is merged (it only goes forward).

## Release
- The owner re-enabled Cloudflare's builds; a push to main deploys the site.
- The Mac session puts the finished build on the owner's iPad.

## The owner's answers, 2026-12-31
- The broken cards of item 9 are the practice cards with one letter or word
  (writing box, eye, pencil). The Quick Settings page is broken as well: rows
  off the lines, circles overlapping.
- Voices on the web: download the better voice by itself on Wi-Fi. Safari does
  not say which connection it is on, so say plainly how that case is handled.
- Scribbles: the learner may write anything, but until a local model can judge
  it only the word seeded in the template counts as correct.
- Erasing by scribbling: every stroke it touches goes.

## More requests, 2026-12-31 evening
18. Practice cards must make clear what is asked. "write o" does not say whether
    it is the sound o, the letter o, the character that looks like o, or the
    meaning. Very different cards per kind: small ballpoint art, a few strategic
    icons under marker, the right marker colour. A UX agent researches the right
    icons per card type.
19. Scribbles from: a setting with four steps. Single character and up, single
    word and up, several words and up, full small sentences. Cute names, each
    with a small ballpoint icon. (The owner doubts that single letters suit
    Scribbles, but wants us to keep trying.)
20. Scribbles in Korean (Hangul): the next target. Then measure how hard Chinese,
    Hebrew and the others would be. The templates should let one language be
    swapped in for another.
21. Hints: where possible, ballpoint art of the missing word, but never as the
    only art on the page: one of several pictures may be the word asked for.
22. The hint under the palm sits too high. Further down and to the right for
    right-handed writers, to the bottom left for left-handed ones.

## Found while building
23. Latin words in real people's print letters are nearly always refused: 3% of
    right words pass (docs/research/latin-recognition), again measured on
    2026-12-31 (UJI letters side by side: words of 4 or more letters 0 of 40).
    Single letters are fine. Scribbles now ask for words sooner, so this must
    be repaired in this round (`work/r2-latin-words`).

# Next batch: requests of 2027-01-01 (after round two is live)

The owner tried Spanish on the released 1.2.1. A native who has written by hand
all their life, and still often refused. They write much smaller than the lines,
and so do the few beta testers.

24. **Lines that follow the writer.** The top and bottom line of the writing box
    adapt to the learner's own size, from their history, with a SHORT memory:
    another posture or way of holding the tablet changes the size. Consistent
    size of the input is a strong signal, stronger than matching the expected
    size. Needs serious specifying and design first. After the rest.
25. Scribbles in Italian (an easy one), Croatian and Macedonian (rare ones).
    Use them to learn the relative size and cost of each further language, since
    many share the Latin or Cyrillic alphabet.
26. Turkish: full support in the app, all the way to Scribbles.
27. Reading aloud while the text is highlighted, or sometimes underlined. Flow
    is "a massive thing". Round two has the highlight; add the underline as a
    second look.
28. Reminder: the Scribbles sticker stands on top like the other tabs, the
    "cherry on top" (built in round two, `r2-tabs`).

## More for the next batch, 2027-01-01

Two learning phases. **Scribbles: understanding new words in context, and flow.
Regular cards (letters, words, mix, review): studious guides, fine calligraphy.**

29. Scribble hints start Off. A setting chooses the start: Off, Low or Full.
    - The page opens simple: the learner looks, thinks and enjoys the drawings.
      Wait much longer than on a regular card.
    - Small ballpoint hint icons stand in random places of the page. A tap goes
      from Off to Low; Low brings in a new icon that goes to Full.
    - Untouched, the Low hints fade in by themselves after a good while. The word
      flashes once, after a still longer wait.
    - Hints fade in scattered, at different angles, in different hands and colours.
30. Scribbles move to whole words quickly.
31. Scribbles pass what can be read: "hmm, I can read it, but it is quite ugly"
    is a pass, with no lower score, and still shows where it was ugly.
    Incomplete or wrong does not pass.
32. Regular cards fine-tune the calligraphy. They also need more variety in
    words early on: a broader pool even with few letters unlocked, since
    repeating the same few words is boring.
33. A test build on a computer with a Wacom pen display, where the owner writes
    words in Spanish (with ñ) and English, to test and tune Latin input. "This
    should have been the easiest." English and Spanish must work out of the box.
34. Art everywhere: hundreds of tiny ballpoint drawings (stars, cars, flowers and
    so on), so that they seldom repeat, made with our local models if they serve.
    A library of ballpoint stick figures in many poses (walking, running, sitting
    and so on) that can be composed: holding other drawings, crushed by them,
    fighting, drawing a moustache on another drawing. The aftermath of idle hands
    in an old notebook: new drawings bring mayhem over old ones. Find out how
    composable and reusable this can be, for the art and for telling stories.

## Builders of the next batch (from 2027-01-01)

Same rules as round two. Worktree `r3-<name>`, branch `work/r3-<name>`, change
`openspec/changes/r3-<name>/`.

| name | requests | owns |
|---|---|---|
| reading | 24 (design first), 31 (the grader's side), 33 | `lib/grading/`, a test page for writing |
| scribble-flow | 29, 30, 31 (the page's side), 27 | `lib/scribbles/` but the art, `pages/scribble_page.dart` |
| doodles | 34 | drawings and their build, `lib/scribbles/art*`, stick figures |
| variety | 32 | `lib/learning/`, the choice of words |
| languages (later) | 25, 26 | Italian, Croatian, Macedonian, Turkish |

Seam for 31: `WordGrader.grade(..., forReading: true)` and the same for single
characters. The assessment says `readable` (complete and correct, however ugly)
beside `legible`; reading fills it, scribble-flow uses it.

35. (2027-01-01) The book opening while the app loads is very pretty but not
    smooth: it seems to move with the loading and looks like a glitchy drawing.
    Make it smooth and beautiful whatever the loading speed. Builder: `opening`.

36. (2027-01-01, told to the Mac session) Share progress between Apple devices
    with Apple's own libraries, "since our progress is just forward we'll just
    merge forward progress". Replaces "no syncing" for Apple devices. The Mac
    session designs it on its own branch, to be built after 1.3.0. States can
    fall back and due dates move both ways, so merge the history of answers, or
    whole item states by the newest answer, never field by field. Handwriting
    stays on the device. The web app could take part later through CloudKit JS
    (sign in with Apple, plan/apple-sign-in.md); Android cannot. Design: branch
    work/progress-sync, openspec/changes/progress-sync.

Requests 37 and on: `plan/notebook-round-four.md`.
