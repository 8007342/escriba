# Proposal

## Why

For most people learning a foreign language, the alphabet is the first and highest barrier. Research shows that *writing* letters by hand teaches them better than looking at or typing them. Escriba turns a pen tablet into a notepad that teaches people to write a new script, and to write it beautifully. The scaffold (a Flutter web/Flame PWA with a notepad shell) exists, but it has no learning runtime yet. This change defines that runtime and ships the first letter exercises, so that everything after it (words, quotes, verses, paragraphs, domains) builds on one model.

## What Changes

- **Script-agnostic content model**:
  - Scripts, glyphs (with positional and variant forms), names, sounds, example words and translations.
  - Reference languages: English, French and Spanish (Latin script).
  - Preselected targets: Arabic, Simplified Chinese, Traditional Chinese, Russian, Japanese (hiragana, katakana, kanji), Hebrew and Hindi (Devanagari).
  - Content ships as versioned JSON packs.
- **Ink capture**:
  - Stylus-first input that reads pressure when the device reports it and simulates it from speed when it does not.
  - Pen-priority palm rejection, and no scroll or zoom on the writing surface.
  - Variable-width ink rendering with per-script nib/brush models.
  - Raw sample logging for measuring fluency.
- **Handwriting assessment** in stages, all local and offline:
  1. A legibility and shape gate against the reference glyph.
  2. Stroke order and direction, where reference strokes exist.
  3. Calligraphy quality against a chosen style.
  4. A per-user preference model trained from thumbs-up and thumbs-down.
- **Practice sessions**:
  - **Baseline calibration**: the learner first writes in a script they already know, so speed targets are personal.
  - **Prompt card**: one glyph in the known script plus *one* target script. Target scripts rotate and interleave.
  - **Assistance ladder**: demo → trace → copy → cover-write-compare → recall.
- **Mastery and pacing engine**:
  - States: new → acquired → mastered → fluent.
  - FSRS spaced-repetition scheduling.
  - Limits on new items per session, drop-back rules, and speed-based unlocks of longer content.
- **Content ladder and domains**:
  - Tiers from strokes to glyphs, short words, longer words, phrases, sentences, quotes, verses and paragraphs.
  - 18 general domains plus hobby domains, chosen by the learner.
  - A licensing rule: only public-domain, openly licensed or original texts are bundled.
- **Calligraphy styles**: several exemplar styles per script, with thumbs-up feedback that sets the learner's model hand.
- **Local-only learner profile**:
  - Language and script selection, progress, attempts and preference weights stored in IndexedDB.
  - No account and no network required. Export happens only on explicit request.
- **Notepad shell navigation** (already built): this change formalises it in a spec, and the sticky notes route to the new Practice, Alphabets, Languages, Progress and Settings pages.
- **First exercises**: a letter practice exercise for every preselected target script, using starter glyph sets.

## Capabilities

### New Capabilities
- `notepad-shell`: wooden desk, spiral-bound ruled notepad, and sticky-note navigation that adapts to landscape and portrait.
- `script-catalog`: scripts, glyphs, forms, reference and target languages, preselection, and versioned content packs.
- `ink-capture`: stylus, touch and mouse input, pressure, palm rejection, ink rendering and raw sample logging.
- `handwriting-assessment`: staged local grading (legibility/shape, stroke order/direction, calligraphy quality, personal preference).
- `practice-session`: baseline calibration, prompt cards, the assistance ladder, and per-attempt feedback.
- `mastery-pacing`: mastery states, spaced-repetition scheduling, new-item limits, drop-back rules, and unlocks.
- `content-ladder`: progression tiers, vocabulary selection, topic domains, and content licensing rules.
- `calligraphy-styles`: exemplar styles per script, and style preference feedback.
- `learner-profile`: local-only storage of settings, progress and attempts; export; privacy.

### Modified Capabilities
<!-- none: no specs exist yet -->

## Impact

- **Code**:
  - New `lib/content`, `lib/ink`, `lib/grading`, `lib/learning` (sessions and pacing) and `lib/storage` modules.
  - `lib/notepad/pages.dart` and `lib/lessons` are replaced by real pages.
  - The Flame writing canvas (`lib/ink/writing_canvas.dart`) becomes the ink surface.
- **Assets**:
  - JSON content packs under `assets/content/`.
  - Subsetted OFL fonts and their licence files under `assets/fonts/`.
  - Reference stroke data under `assets/refs/`, with its licences: Make Me a Hanzi / hanzi-writer-data (Arphic PL) and KanjiVG (CC BY-SA 3.0).
- **Dependencies**:
  - Possibly `perfect_freehand` (MIT) and an FSRS Dart implementation (MIT).
  - IndexedDB via `package:web` or `idb_shim`.
- **Deployment**: unchanged (Cloudflare Workers static assets). The asset size grows with fonts and reference data, so fonts must be subsetted.
- **Licensing**: escriba is GPL-3.0, so code reuse from the sibling arabiya project (also GPL-3.0) is allowed. Bundled third-party data keeps its own licence and attribution.
