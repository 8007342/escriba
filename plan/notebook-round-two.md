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
