# Proposal: Scribbles

## Why

The owner wants a second kind of practice that feels like a real, messy school notebook: a page of somebody's notes, jokes, recipes and doodles with one word or letter missing, to be written into a breathing box. It is reached by a big ugly sticker, a riffle of pages and its sound. It is open to everybody from the first day, has no skip button, shows hints by a setting, and one sentence can appear in many looks (brief: `plan/notebook-flow.md`, "Scribbles", as changed on 2026-12-31). Research and a working layout proof: `docs/research/scribbles/README.md` (R).

## What changes

- A torn sticker "scribbles" at the top left of Practice. A tap riffles the pages, with sound, onto a random scribble in a language being learned.
- A scribble is composed from five things chosen separately: a sentence, a template, drawings, inks and adornments, from one seed.
- The page holds no instructions: the sentence, the drawings and the breathing box of `nf-hint-breathing`.
- A right answer is read aloud, counts toward progress, and lifts the bottom right corner. A wrong or abandoned one costs nothing. There is no skip.
- Quick settings get a Scribbles section: NextScribble Off / Slow / Fast, Hints Off / Few / Lots, and a topic just for Scribbles.
- Sentences follow the topics ticked on the Languages page, which gains ten topics. A build step turns the writers' files into packs and checks them.
- English, Spanish, French, Arabic, Japanese and Hebrew at first. All but the first three are beta, and Settings says so.

## What this replaces in other changes

`fluid-learning-tts-and-ml` language-bridge-and-enrichment "Notebook cloze sentences, illustrated scenes, and margin-circle reading" stands beside it. `practice-modes` "Stickers on the Practice page" gains the sticker. `language-pairs-and-latin` and `practice-modes` topic lists gain ten topics. See design.md, "Replaces".

## Out of scope

Scribbles written by learners. Languages beyond the six. Animated drawings. A skip button.

## Capabilities

### New capabilities
- `scribbles`: the sticker and riffle, composition, the page, hints, the shuffle, progress, content and its checks.

## Impact

The Languages page (topics listed). New `lib/scribbles/`, `lib/notebook/pages/scribble_page.dart`, `lib/notebook/page_riffle.dart`, `lib/audio/riffle_sound.dart`, `assets/scribbles/` (about 0.5 MB of drawings and 0.1 MB per language learned added to the offline download), `tool/scribbles/`, word additions to the packs. Three settings and one stored shuffle.
