# Tasks

## 1. Seams (wave 0: merge before any other nf-* builder starts)

- [ ] 1.1 Create every file of design D11 as a stub that keeps today's behaviour; add the getters to `PracticeViewModel`, the controller and the mock
- [ ] 1.2 Move `_loadDemo`'s body to `lib/app/demo_loader.dart`; replace the `assisted`/`level` lines with `creditFor`; add the `Rewards` call lines
- [ ] 1.3 `slotLayers` in `PracticeSlotView`; call lines in Settings, Quick Settings, Progress, `NotebookState.build`; `PracticeLeaf.scribble`; `Notebook(initial:)`
- [ ] 1.4 Comment lines in `pubspec.yaml` under which each change adds its assets; `guide` field in `ScriptInfo`
- [ ] 1.5 The fields and stubs listed under "Wave 0 also adds" in the build plan (`fullShown`, `met`, `bestBeauty`, `charStarts`, `Notebook(reveal:)`, `commitScribble`, `Assessment.letters`)
- [ ] 1.6 The whole suite is green and behaviour is unchanged; merge

## 2. Layout

- [ ] 2.1 `CardLayout.of` with the rows of D1 and the mirroring; `test/notebook/card_layout_test.dart` (D15 items 1, 3, 4, 5)
- [ ] 2.2 `_WritingPage` built from `CardLayout`; the label line, the margin copy-model and `ResetInkButtons` leave the practice page

## 3. Spot, themes, lift hint

- [ ] 3.1 `card_theme.dart`: derivation and the table of D3; sharpie `PageTitle`
- [ ] 3.2 `spot.dart`: swash, content per card, tap to speak, the cover slip
- [ ] 3.3 `lift_hint.dart`: the table of D6
- [ ] 3.4 Left page and portrait about lines (D5)

## 4. Rail

- [ ] 4.1 `rail_icons.dart`: tick, arrow, eraser, closed eye, open eye, pencil, drawn with `Hand`
- [ ] 4.2 `rail.dart`: states before and after the check, the pending arc, keys and spoken labels
- [ ] 4.3 Notes strip: movement hint before, `_Feedback` after, tally in the margin; the attempt mark at the corner away from the rail

## 5. Tags

- [ ] 5.1 `edge_tags.dart` and `NotebookLayout.of(size, leftHanded:)`; section tabs in the upper part
- [ ] 5.2 Tap areas and semantics; the decorative tags outside Practice

## 6. Paper rules

- [ ] 6.1 `NotebookPalette.rule`; `RuleClearing` and the fading segments in `RulesPainter`; `clearings` on `RuledSheet` and `RuledPage`
- [ ] 6.2 Clearings on the practice page (one and two slots) and on the calligraphy try-out page
- [ ] 6.3 `GuideKind.fourLine`, `baselineHeights`, `headline`, `tianZiGe`; `tool/guides/measure_guides.dart` and `guide_heights.g.dart`

## 7. Proof

- [ ] 7.1 `test/app/practice_page_layout_test.dart`: D15 items 2, 6, 7, 8, 10 at three sizes and both hands
- [ ] 7.2 Idle frames (D15 item 9); the old tests rewritten (item 11)
- [ ] 7.3 Screenshots of a copy card and a memory card at three sizes into `docs/ux/`
