# Escriba

escriba.tlatoani.net

A web application to learn to write using 2-in-1 tablets and stylus input:
practice handwriting in foreign alphabets on a notepad lying on a wooden desk.
It is a Flutter web PWA: installable, and once opened with a network it starts
without one (`web/sw.js`). Everything, the writing surface included, is painted with
Flutter `CustomPainter`s that repaint only on change, so an idle page renders
no frames.

Status: first learning runtime. Nothing is asked or measured first: interleaved
letter practice across the default target scripts (Arabic, Russian Cyrillic,
Simplified and Traditional Chinese, Japanese kana and kanji, Hebrew,
Devanagari, Korean Hangul, and English, Spanish and French in Latin letters;
eight more languages as Beta, see [adding a language](docs/research/languages/README.md)) with on-device grading, stroke-order demos, spaced repetition
and progress, all stored locally (IndexedDB; in memory when unavailable).
New learners begin with Japanese and a gray tracing guide; the app then follows
how each letter is written.
All target scripts and topics start selected. Existing profile choices persist.
On an idle guided card, reference strokes play after 800 ms where available.
On recall, a picture or a question mark accompanies the prompt. The guide fades
in after 2.2 seconds without ink, then the stroke demo starts after another
800 ms. Starting early keeps the writing area clear of further automatic hints.

The pink eraser clears to blank paper. The blue eraser restores the gray
model. Both restart the attempt on the same card. Only the first recorded
grade counts toward progression. Quick picks queue an unfamiliar letter or
word, or a related word in another selected language when one is available.
See [stroke guidance and illustrated recall](docs/research/stroke-and-scene-roadmap.md)
for the next script and illustration pilots.

In Practice, the sticky notes on the top and bottom edges of the notebook
turn to the run's first page ("start": its settings and a crossed-out "start
over"), the run so far ("so far": cards per script and kind; circle "more" to
get more of a script, words, reviews or new letters) and back to the card
("now").
Screenshots: [docs/ux/](docs/ux/).

## Run it locally

```bash
flutter pub get
flutter run -d web-server --web-port 8080   # then open http://localhost:8080
```

Checks: `flutter analyze`, `flutter test`, `flutter build web --release`.

## Code layout

```
lib/
  main.dart            entry point
  app/                 composition: startup, engine services, view models, adapters
  notebook/            UI shell: wood desk, notebook (paper, rules, spiral), tabs, pages
  notebook_ui/         notebook UI kit (ruled rows, ink checkboxes, red-pen marks)
  content/             content catalog and pack loader (assets/content)
  learning/            mastery, FSRS scheduling, session planner, unlocks
  grading/             handwriting grader (legibility, stroke order, quality, preference)
  ink/                 stroke capture (Listener input, palm rejection) and the ink surface (CustomPaint layers)
  storage/             local repository (IndexedDB / memory) and erase
tool/
  content/ refs/       Lua tools that build the content packs and stroke references
  fonts/               Lua glyph collector + subset script for the bundled fonts
  ux_shots/            renders docs/ux screenshots
```

### Why no game loop

The writing surface was first a Flame game, but a game loop renders every
frame even when nothing moves; with several writing slots on a page a
software-rendered browser fell to about 1 fps. The surface is now two
`CustomPaint` layers in `RepaintBoundary`s: guides that repaint only when
their settings change, and ink (a cached `Picture` of finished strokes plus
the wet stroke) that repaints only when the `InkController` notifies. The
chrome around it (desk, notepad, sticky notes) is plain Flutter widgets with
`CustomPainter`s: simpler, responsive, and accessible (the notes are semantic
buttons). `test/perf/idle_frames_test.dart` checks that every section settles
to zero scheduled frames. Everything is painted procedurally; there are no image assets.

## Research

- [Handwriting pedagogy](docs/research/pedagogy.md)
- [Stylus input and grading](docs/research/stylus-and-grading.md)
- [Fair grading and error highlighting](docs/research/error-highlighting.md)
- [Placement and progression](docs/research/placement-and-progression.md)
- [Korean Hangul](docs/research/hangul.md)
- [Fluid learning, client-side ML & browser TTS](docs/research/fluid-learning-ml-and-tts.md)
- [Content seed](docs/research/content-seed/)
- [Headless browser run](docs/e2e/2026-11-29-headless-chromium.md)

## Deploy

Cloudflare Workers (static assets, free tier) through Workers Builds connected
to this repository: production deploys from `main`, built with
`npm run build` (which fetches the current stable Flutter SDK and
the latest packages: no version is pinned) and deployed with
`npx wrangler deploy`. Nothing deploys until the repository is connected in
the Cloudflare dashboard; see [docs/deploy-cloudflare.md](docs/deploy-cloudflare.md).

## Voices

On the web, better voices are [Piper](https://github.com/rhasspy/piper) voices.
Each is fetched once from huggingface.co and then runs on the device. Where the
device has no voice for a language and there is no such voice either, the
browser may read the lesson's text with an online voice of its own; what the
learner writes is never sent. The site carries ONNX Runtime Web (MIT) and
eSpeak NG (GPL-3.0) in `workers/voice/`, with their licences and sources in
`NOTICE.txt` there; the iPad app has neither. Sizes and checksums: `lib/audio/piper_voices.dart`.

- CC BY 4.0: French (SIWIS database, University of Edinburgh), Arabic
  (ClArTTS), Russian (SOVA TTS dataset, Natasha), Hindi (Rasa, AI4Bharat),
  Telugu (IndicVoices-R, AI4Bharat).
- CC0: English (Joe), Spanish (davefx), Italian (Paola), Portuguese (Cadu),
  Greek (Rapunzelina), Romanian (Mihai).

## License

GPL-3.0, see [LICENSE](LICENSE).
