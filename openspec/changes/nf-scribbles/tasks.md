# Tasks

Groups 1 to 4 start after wave 0 of `nf-practice-page`. Groups 5 to 7 wait for `nf-practice-page` and `nf-hint-breathing`. The sentences and the drawings are written by others (`plan/scribbles-content.md`, `docs/research/scribbles/library/`); this change reads them.

## 1. Data and the build step (wave 1)

- [ ] 1.1 `model.dart`: sentence (the record of `plan/scribbles-content.md`), template, art; readers; defaults for missing art fields
- [ ] 1.2 `tool/scribbles/build.lua`: packs, `index.json`, `.ids`, the topics and words into `domains.json`; the eleven failures and the report of design D9, a fixture per failure
- [ ] 1.3 Art packing in the build step: layers, colours, the 4096 grid; `pack_test`
- [ ] 1.4 `templates.json`: 22 detailed and 30 simple by the research catalogue, plus `plain`; `kinds`, `moods`, `free`, `want`; at least 3 per kind

## 2. Topics (wave 1)

- [ ] 2.1 Languages page: topics listed only where a learned language has them; the pencil line; "select all"
- [ ] 2.2 A ticked topic passed over in a language without it
- [ ] 2.3 `precache.sh`: sentence files by language

## 3. Composition (wave 1)

- [ ] 3.1 `mulberry.dart`, `compose.dart` by design D4; `ScribbleSpec`; flags
- [ ] 3.2 `painter.dart` with `RasterizedPaint`; `library.dart` with lazy paths
- [ ] 3.3 `compose_test.dart` (design D18 items 1, 2, 11, 12)

## 4. Shuffle and sound (wave 1)

- [ ] 4.1 `deck.dart`: selection by topics, fill, levels, mixing, epochs; `deck_test.dart` (items 3, 5)
- [ ] 4.2 `riffle_sound.dart`; `page_riffle.dart`

## 5. The page (wave 2)

- [ ] 5.1 `scribble_page.dart`: the composed page, the turned box with `uprightInk`, `RuleClearing(angle:)`, the rail
- [ ] 5.2 `hints.dart`; the three quick-settings rows (next, hints, about)
- [ ] 5.3 `sticker.dart` (hidden without a language); riffle in; the corner; NextScribble timer

## 6. Progress (wave 2)

- [ ] 6.1 `commitScribble`: the table of D6; wrong and abandoned record nothing
- [ ] 6.2 `open.last`, `shownAt`, the 30-minute rule
- [ ] 6.3 Tests items 4, 6 to 10, 13

## 7. Proof (wave 2)

- [ ] 7.1 `settings/scribble_beta.dart`; attributions; size budget test; `expectIdle`
- [ ] 7.2 Screenshots at three sizes into `docs/ux/`
- [ ] 7.3 (owner) Read the English, Spanish and French sentences; listen to the riffle on the iPad
