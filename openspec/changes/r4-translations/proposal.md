# Proposal: Translations checked with local models

## Why

The owner speaks English, Spanish and French and met cards whose translation was a bit off. Nobody had read all of them side by side. "mañana (madrugada)" for morning was wrong, and "cometa" stood for a kite on one card and a comet on another with nothing to tell them apart.

## What Changes

- A word with two senses says which one is meant, in a short note in brackets: "wave (sea)", "pièce (de monnaie)".
- Wrong translations are corrected in the files the content is built from.
- A tool in `tool/i18n/` asks local models about every pair, prints the ones a judge accuses, and remembers the pairs a person has looked at.

## Out of scope

- The Scribbles' sentences: what was found there is handed to their builder.
- Deciding between regional words (coche or carro): the owner's choice.

## Impact

- `assets/content/`, its sources in `docs/research/content-seed/`, `docs/research/languages/`, and the words of the ten later topics in `docs/research/scribbles/content/words-en.jsonl`.
- `tool/scribbles/build.lua`: an optional note behind an English meaning.
- No id changes, so progress stays. The app and its tests need no model.
