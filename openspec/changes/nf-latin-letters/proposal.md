# Proposal: Latin letters judged against real hands

## Why

Latin handwriting is compared with the outline of one print font. On real letters by 60 adults that rejects 66% of right ones, while the project's own tests say 0%, because their test hands are traced from the font they are judged against. Research and measurements: `docs/research/latin-recognition/README.md` (L), `measurements.txt`.

## What changes

- Real ink in the test harness first: the UJI Pen Characters letters (CC BY 4.0), and the harness's blind spot for i and l closed.
- Single Latin letters are judged by elastic matching against real people's letters: the letter asked must be nearly the nearest letter, and near enough.
- Today's comparison with the model stays for the correction marks and the quality scores; when it disagrees with a pass, no error marks are shown.
- How quality is scored for a right letter that does not look like the model font.

## What this replaces in other changes

`design-learning-runtime` handwriting-assessment "Legibility gate" for single Latin letters; `writing-hands` hand-grading "Right, other hand or not legible" for Latin. See design.md, "Replaces".

## Out of scope

Words (`nf-latin-words`). Other scripts. A classifier trained by us. The iPad's own recognition (not reachable from a web page, L §3).

## Capabilities

### New capabilities
- `latin-letters`: the real-ink harness, the elastic judge, quality for one's own shapes.

## Impact

New `lib/grading/elastic.dart`, `lib/grading/latin_judge.dart`, `assets/grading/latn-uji.bin` (about 170 KB) with its notice, `tool/uji/`, test data under `test/grading/data/uji/`. One call in `lib/grading/pipeline.dart`. The attributions page gains one entry.
