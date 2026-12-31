# Proposal: speech that can be relied on

## Why

The browser's voice was "running hit and miss" (owner, 2026-12-31, request 6), and the scribbles want to mark the word being spoken (request 5). The better Piper voices, thought to be supported already, never ran: no ONNX runtime was loaded, letters were fed to a model that reads phonemes, the files were written with a call Safari lacked, and the first voice listed for English forbids this use.

## What changes

- The browser's voice gets an engine of its own, in plain Dart, tested against a synthesizer that misbehaves as browsers do.
- One rule chooses the voice: the language, its region, then quality; never a joke voice or another language's; one that speaks on a server only as the last choice.
- Piper runs: runtime and phonemizer come with the site, voices from Hugging Face, one per language, each with a licence that allows the use.
- Voices download by themselves on Wi-Fi or a cable, and with one tap where the browser cannot tell.
- `spokenRange` is filled by every voice.
- iOS picks the best installed voice and tells the word.

## Out of scope

Whether the iPad speaks in Silent Mode. Drawing the highlighter (r2-scribbles).
