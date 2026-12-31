# Design: The practice page, rebuilt around the hand

Brief: `plan/notebook-flow.md`. Mockups: `docs/ux/nf/practice-copy-ipad-landscape.svg, `docs/ux/nf/paper-rules.svg``, `practice-memory-ipad-landscape.svg`, `practice-phone-and-portrait.svg`, `paper-rules.svg`. The owner waived approving mockups; every choice below is settled.

Sizes are logical px. `L` is the line spacing of the page (`RuleMetrics.lineSpacing`); today it is about 36 on iPad landscape (1180×820), 57 on iPad portrait (820×1180) and 35 on a phone (390×844). Everything is placed in whole lines so text stays where the rules are.

## D1. The rows of the writing page

The writing page is the right page in landscape and the single page in portrait. Top to bottom:

| Row | Lines | Holds |
|---|---|---|
| title | 1 | theme title in sharpie (D3); at the far end the hand tag, "I know this", "not now" |
| about | 0 in landscape, 2 in portrait | portrait only: one or two pencil lines of what the left page says in landscape (D5) |
| notes strip | 2 | before the check: the movement hint, in pencil. After it: verdict, notes, praise, thumbs. Its first line's margin holds the tally "3/30" in small pencil |
| spot | 2 | what to write (D2) |
| slot | `slotLinesFor(cell·k)`, at least 2 | the writing box, 90% of the slot's height as today |
| lift hint | 2 | one pencil line, on the second of the two lines (D6) |
| rest | what is left | empty paper for the palm. Nothing is drawn, read or tapped here |

On a phone the skips ("I know this", "not now") take a line of their own under the title, as today.

Nothing moves when the verdict appears: every row has its place from the first frame of the card ("The writing box stays put" of `notepad-shell` stands).

Resulting positions, right hand:

| Screen | Page (w×h) | L | Rows above the box | Box, single letter | Box, word | Palm rows left |
|---|---|---|---|---|---|---|
| iPad landscape 1180×820 | 524×748 | 36 | 5 lines (180) | 142×142 at text-left | up to 370 wide, 156 high | 8 lines |
| iPad portrait 820×1180 | 730×1104 | 57 | 7 lines (399) | 142×142 | up to 560 wide, 156 high | 7 lines |
| phone 390×844 | 337×790 | 35 | 8 lines (280) | 208×208 (finger: fills) | 208 wide | 4 lines or more |

`k` is 1.10 when the card has more than one character (`nf-hint-breathing` D8), else 1.

### Horizontal placement

- Text column: from the red margin + 10 to the page's right edge − 20, clear of the pale ends of the section tabs that show on the page. On a phone the skips have a line of their own below the title, so the box starts one line lower.
- Where the page has few lines (a small phone, a phone on its side) the icons would start above the spot. They then go to the far end of the text column, and the notes stop before them.
- On a phone the notes strip gives its second line the whole width, so that the small translation under the praise can be read: the thumbs stand beside the praise, and the pace is said in words only.
- The folded corner that turns to the next section is not drawn on the open card: the palm lies on it. The page number stays; it is print, like the rules.
- **Right hand:** box at the left end of the text column. Rail directly right of it: gap 10, width 44. So the widest box is text width − 54.
- **Left hand** (`PenSettings.leftHanded`): mirrored inside the text column. Box at the right end, rail directly left of it, spot and lift hint right-aligned to the box. The margin, the title and the notes strip do not mirror.
- The spot, the box and the lift hint share one edge: the box's left edge for a right hand, its right edge for a left hand.
- Right-to-left scripts do not move anything; the small "←" start arrow stays beside the box, on the side away from the rail, low.

All of it is one pure function, so tests and the paper clearing use the same numbers:

```dart
// lib/notebook/pages/card/card_layout.dart   (owned here)
class CardLayout {
  static CardLayout of({required Size page, required RuleMetrics m, required double marginX,
      required bool leftHanded, required bool portrait, required int chars, required double? ems,
      required bool square, required double? cellPx, required double reach});
  final Rect title, about, notes, spot, slot, rail, lift;
  final LessonFrame frame;   // the box, from slotFrame() as today
  final Rect box;            // frame as a Rect, page coordinates
  final Rect reading;        // box inflated by 10% of its height: ink read, rules cleared
  final bool mirrored;
}
```

## D2. The spot

One place, one look, on every card.

- Position: the two lines above the slot, starting at the shared edge. Width: the box's width, at least 4·L, at most the text column minus the rail.
- Look: a highlighter swash (the existing swash of `marks.dart`, as under "sit it on the line") in the theme's colour at 70% opacity, 1.25·L high, 6 px wider than its content on each side, ends torn by the `Hand` jitter with the card id as seed. Before it, on the same baseline, the pencil word "write" at small size (`HandStyles.small`). Nothing else on the page uses a swash of this height.
- Content, in ink blue-black, centred on the swash's height:

| Card | Content | Size |
|---|---|---|
| copy (levels demo, trace, copy, cover-write-compare) | the exact letter or word, in the model font of the hand asked | letter 1.5·L; word fitted to the width, between 0.8·L and 1.5·L |
| memory, by sound | "♪" and the romanization in quotes, or "♪" alone on a dictation card | 1.0·L |
| memory, by name | the letter's name ("alif") | 1.0·L |
| memory, by meaning | the meaning in an understood language | 1.0·L |
| memory, by picture | the emoji of `recallCue`, when it is not "?" | 1.4·L |
| first letter | the word with its first letter replaced by "_" | as a word |
| reading | the word in the hand or script to read | as a word |

- A copy card's spot never fades: the box is blank and the spot is the model. On a cover-write-compare card a paper slip covers the spot while ink is on the box and the attempt is unchecked (the existing `cwcCovered`).
- Tapping the spot speaks it (what `practice-speak` and `dictation-replay` do today). When speech is available a small pencil "♪" stands at the swash's end. Keys kept: `practice-speak`, `dictation-replay` on the spot's tap area, which is the spot's rectangle grown to 44 px high.
- The key `target-glyph` moves to the spot on copy cards; `recall-prompt` and `reading-prompt` move to the spot on memory and reading cards. The pencilled "?" (`recall-mark`) is removed.
- The slot's old label line ("write بيت (Arabic, ← right to left)") is removed. The script's name is in the about text.

## D3. Themes

A theme is what the card asks for. It is derived from the card, in `lib/notebook/pages/card/card_theme.dart`; the planner is not changed.

| Theme | Title | Swash and underline | Derived when |
|---|---|---|---|
| `letter` | a letter | yellow `FFEE7A` | not a word, level below recall |
| `word` | a word | lime `C6EE7E` | a word, level below recall |
| `sound` | by ear | blue `9FD8F5` | recall and (dictation, or the clue is the sound) |
| `name` | by name | pink `FFA8C8` | recall of a letter whose clue is its name |
| `meaning` | by meaning | orange `FFC98A` | recall of a word with no picture |
| `picture` | by picture | purple `CDB3F2` | recall of a word whose `recallCue` is not "?" |
| `initial` | first letter | yellow | a letter card whose clue is a word that starts with it |
| `reading` | read it | blue | `isReading` |

Cloze, morph and strip cards keep their own blocks on the left page and take the theme of the piece being written.

**Sharpie title.** The title keeps the page-title size so that it sits on line 1. It is drawn in near-black `16161A` with stroke weight 700, turned −1.5° about its left end, with two overlapping marker strokes under it in the theme colour (the `PageTitle` underline painter with width 5 and opacity 0.8). The same style, with the section's colour, replaces the plain underline of every page title in the notebook ("same fonts and styles everywhere"): `PageTitle` gains the parameter `sharpie`, default true. The level (trace, copy, recall ...) stays as the red margin note beside the title; in landscape the title and its margin note are on the left page as today, and the right page's line 1 holds only the hand tag and the skips.

## D4. The rail

Three icons, top to bottom, each 26 px drawn in a 44×44 tap area, first one starting at the top of the spot rows:

| # | Before the check | After the check | Key (kept) | Colour |
|---|---|---|---|---|
| 1 | check: a tick. The pending-check pencil arc is drawn round it | next: an arrow pointing in the reading direction of the interface | `practice-check`, `practice-next` | ink blue-black |
| 2 | eraser: clears the box | eraser: reopens the attempt, as today | `ink-reset` | pencil |
| 3 | the hint eye: closed eye, open eye, pencil (`nf-hint-breathing` decides which) | compare: open eye shows the model on the attempt, closed eye hides it | `practice-hint`, `practice-model` | pencil; red pen when strokes show |

- Icons are drawn with `Hand` (`lib/notebook_ui/sketch.dart`) in `lib/notebook/pages/card/rail_icons.dart`: one painter per icon, no text. Disabled: 35% opacity. Each has a semantics label ("check", "next", "erase", "show a hint", "compare with the model").
- The rail's lowest tap area ends at `spot.top + 132`. With the smallest box (142 high, starting 81 under the spot's top) that is 36% down the box. Rule for every screen: no tap area reaches below `box.top + 0.75·box.height`; when it would, the rail starts higher, on the notes strip's second line.
- The two eraser buttons in the margin ("blank" and "trace") become the one eraser: the hint eye now brings the model. `ResetInkButtons` is removed from the practice page and stays on the calligraphy page.
- "show me", "hint" and "compare with model" as words are removed. "hear it" is the spot (D2).
- The ✓ or ✗ on the attempt (`attempt-mark`) sits at the box's top corner away from the rail.

## D5. The left page (landscape) and the about lines (portrait)

Landscape, left page, unchanged in structure: title with the level, the known letter block, the target block (shown at display size only on copy themes; on memory themes the block shows the clue at body size), "hear it", the style vote, enrichment. Nothing on it is highlighted with a swash.

Portrait: the about rows hold at most two pencil lines, each fitted on one line: `Arabic · "bayt" = house` (parts hidden as the card hides them), and the twin-hand line when there is one. The big compact prompt of today is removed; the spot replaces it.

## D6. The lift hint

One pencil line at 60% opacity on the second line under the slot, starting at the shared edge, no wider than the box. No label. It is there from the first frame and does not count as help.

| Theme | Lift hint |
|---|---|
| letter | name and romanization: "alif · ā" |
| word | meaning, and the emoji when there is one |
| sound | the meaning |
| name | a word that uses it, in the understood script: "as in bayt" |
| meaning, picture | the first letters, then one "_" per letter left: first ⌈n/3⌉ letters ("WO___"), in the target script and hand |
| initial | the meaning of the word |
| reading | nothing |

After the check the line stays.

## D7. Tags on the tab edge

The four run notes (start, so far, now, calligraphy) leave the bottom edge. The top edge is unchanged.

With `H` the height of the tab page and `P` = `layout.tabProtrude`:

- Section tabs: five slots in `[0.05·H, 0.62·H]`; a tab is 0.78 of its slot high, as today.
- Tags: four slots in `[0.66·H, 0.97·H]`, top to bottom: start, so far, now, calligraphy. A tag is 0.70 of its slot high and sticks out `0.72·P` (active: `0.82·P`), at least 18. Colours and labels as today, the slip on "calligraphy" kept. Label size 0.8× the section tabs' label size, at least 11; vertical where the section tabs' labels are vertical.
- Tap area: the whole slot, from the tag's outer end to 12 px inside the page. Slot heights: 61 (iPad landscape), 91 (iPad portrait), 65 (phone); all above 44.
- **Left hand, landscape:** the tags are on the left edge of the left page, at the same heights. `NotebookLayout.of(size, leftHanded:)` then keeps a strip of `0.82·P + 4` free at the left and makes both pages that much narrower. **Left hand, portrait:** the spiral is on the left edge, so the tags stay on the right edge; a left palm lies toward the spiral and does not reach them.
- Outside Practice the two decorative bottom notes are no longer drawn; two unlabelled tags in lime and blue are drawn in the first and third tag slots instead.
- Geometry in `lib/notebook/edge_tags.dart`: `List<EdgeTag> edgeTags(NotebookLayout, {required bool leftHanded})`. `notebook.dart` calls it where `_notes` built the bottom row. `lib/scribbles/sticker.dart` (`nf-scribbles`) is called from the same place for the top-left sticker.

## D8. Paper rules

### Colour

`NotebookPalette.rule` goes from `A9C8EC` to `BFD6F1`. Against the paper `FFFEFB` that still reads as ruled paper (contrast 1.5:1; today 1.7:1), and handwriting sits on it more quietly. `PaperBackPainter` is unchanged.

### Clearing

- Around every writing box the rules stop. The cleared area is `CardLayout.reading`: the box grown by 10% of its **height** on every side (the same area whose ink is read).
- Edge: a rule fades from full to nothing over 12 px before it reaches the cleared area's left and right ends. Rules above and below are not shortened: a rule is either wholly outside the cleared area's vertical span or cut at it. A hard cut looked like a white sticker on this paper; the 12 px fade looks like the ruling was never printed there.
- The red margin line is painted by `PaperPainter`, under the rules, and is never touched. If a cleared area reaches over it, the red line shows through unbroken.
- Text keeps its place. The spot's lower rule and the lift hint's first rule usually fall in the cleared area; that is intended.

```dart
// lib/notebook_ui/ruled.dart
class RuleClearing { const RuleClearing(this.rect, {this.angle = 0}); final Rect rect; final double angle; } // radians about rect.center
class RulesPainter { const RulesPainter({required spacing, color, this.clearings = const []}); ... }
// RuledSheet and RuledPage take `clearings` and pass them on.
```

For each rule the painter intersects the line with each clearing (in the clearing's rotated frame when `angle` is not 0), draws the segments left over, and ends each segment with a 12 px linear gradient to transparent. `shouldRepaint` compares the lists. The page computes its clearings in the same `build` that places the box, from the same `CardLayout`, so the clearing can never lag behind a resized or moved box, and no listener, ticker or post-frame callback is involved: an idle page schedules nothing.

### Every place with a box

| Place | Clearing |
|---|---|
| single letter, word | `CardLayout.reading` |
| two slots (known and target, during calibration) | one clearing per slot; where they overlap the rules are simply gone |
| calligraphy try-out page (`pen_page.dart`) | its box grown by 10% of its height |
| Scribbles (`nf-scribbles`) | the blank's box, with its angle |
| fluency strips | none: a strip is written on the rules on purpose |

### Guidelines inside the box

Standing alone they need a little more contrast than today's 33% blue, and less than ink. Colour `3E6FB0` for all; alpha and width below. `GuideKind` grows; `ScriptInfo` gets `guide` per script.

| Scripts | `GuideKind` | Lines |
|---|---|---|
| Latin, Cyrillic, Greek | `fourLine` | box outline 1 px at 22%; baseline 1.5 px at 45%; x-height 1 px dashed (6 on, 5 off) at 30%; ascender and descender lines 1 px dotted (1 on, 5 off) at 22% |
| Arabic | `baselineHeights` | outline at 22%; baseline 1.5 px at 45%; alif height and tail depth dotted at 22% |
| Hebrew | `baselineHeights` | outline; baseline 1.5 px at 45%; letter height (top of ב) dashed at 30%; lamed's top and the final letters' depth dotted at 22% |
| Devanagari, Telugu | `headline` | outline; the headline 1.5 px at 45% (Telugu: none, baseline at 45%); baseline 1 px dashed at 30% |
| Chinese | `miZiGe` | outline 1.5 px at 40%; centre cross and diagonals dashed at 22% |
| Japanese, Korean | `tianZiGe` | outline 1.5 px at 40%; centre cross dashed at 22%; no diagonals |

The heights are not typed in by hand. `tool/guides/guides.lua` is not possible without a font parser, so a Dart test-time tool (`tool/guides/measure_guides.dart`, run with `flutter test`) measures, in each script's model font, the outline tops and bottoms of the letters named below, and writes `lib/app/guide_heights.g.dart` (em fractions from the baseline). A test fails when the file is stale.

| Script | x-height from | Ascender from | Descender from |
|---|---|---|---|
| Latin | x | h | p |
| Cyrillic | х | б | р |
| Greek | α | δ | ρ |
| Arabic | – | ا | ع |
| Hebrew | ב (letter height) | ל | ך |
| Devanagari | headline: top of क | – | – |

For a second hand (cursive) the same letters are measured in that hand's font.

## D9. States and transitions

| Change | Duration, curve | Reduced motion |
|---|---|---|
| check icon becomes next | cross-fade 120 ms, linear | at once |
| hint eye changes icon | cross-fade 120 ms | at once |
| cover slip over the spot (cover-write-compare) | slides in from the swash's start, 160 ms, easeOut | at once |
| notes strip: hint to verdict | the hint fades out 100 ms, the verdict is written at once | at once |
| tag active or not | none (as the stickers today) | – |
| rules clearing | none; it is painted where the box is | – |

None of these leaves a ticker running; each is a `TweenAnimationBuilder` or an implicit animation that ends.

## D10. Data

Nothing new is stored. `PenSettings.leftHanded` (in `profile.settings['pen']`) mirrors the page.

## D11. Seams for the other changes

Task group 1 of this change creates these, as stubs that keep today's behaviour, and merges before any other builder starts. After that, **no other change edits a file it does not own, except at the call lines listed here, which already exist.**

| Seam | File (owner) | Shape | Called from |
|---|---|---|---|
| Hint sequence | `lib/app/hint_sequence.dart` (`nf-hint-breathing`) | `class HintSequence extends ChangeNotifier { HintStep get step; HintStep get reached; double get model; double get sweep; bool get strokes; HintIcon get icon; void start(HintInputs i); void restart(); void stop(); void setShown(bool); void strokesReady(); void tap(); void penDown(Offset? at); void penRest(); Future<void> finish(); String? get help; bool get startCounts; }` | `PracticeViewModel.hint`; every event of the controller; the rail's third icon; `breathLayer` |
| Hint timing | `lib/learning/hint_timing.dart` (`nf-hint-breathing`) | `enum HintStep { blank, flash, blankAgain, fadeIn, full, strokes }`, `HintWaits hintWaits(HintInputs)` | `HintSequence` |
| Credit | `lib/app/help_credit.dart` (`nf-hint-breathing`) | `HelpCredit creditFor(Assistance cardLevel, HintStep reached, {required bool known})`, `int fullShownAfter(...)` | `_commitAttempt`, replacing the two lines that compute `assisted` and `level`; `record()` |
| Reading margin | `lib/app/reading_margin.dart` (`nf-hint-breathing`) | `List<InkStroke> readInk(strokes, frame)`, never empty for ink | `_commitAttempt`, `_estimateThen` |
| Heat | `lib/learning/heat.dart` (`nf-pace-and-hands`) | `class Heat { bool get hot; Duration pause(Duration); void startRound(); }`, held by `SessionPlanner.heat` | `_scheduleAutoAdvance`, `record()` |
| Slot layers | `lib/notebook/pages/card/slot_layers.dart` (here) | `class SlotGeometry { LessonFrame frame; Rect box, emRect, reading; double unit, baselineY; TextDirection direction; InkController ink; Brush brush; String text; TextStyle glyphStyle; bool square, leftHanded; }`; `const layersUnderInk = [fireLayer, breathLayer]; const layersOverInk = [wipeLayer, blingLayer];` each `Widget? Function(BuildContext, SlotGeometry, PracticeViewModel)` | `PracticeSlotView`'s `Stack`, before and after the canvas |
| Breath, wipe | `card/breath_layer.dart`, `card/wipe_layer.dart` (`nf-hint-breathing`) | as above | the layer lists |
| Bling, fire | `card/bling_layer.dart`, `card/fire_layer.dart` (`nf-ink-and-bling`) | as above | the layer lists |
| Rewards | `lib/app/rewards.dart` (`nf-ink-and-bling`) | `class Rewards { RewardView? decide(AttemptFacts f); void recorded(f, shown, {hot}); Map metaOf(shown); double? bestBeautyAfter(before, a); bool get fire; void cardShown(); void roundStarted(); }`; `PracticeViewModel.reward`, `PracticeViewModel.fire` | after `_feedback =` in `_commitAttempt`; `record()`; `_opened`; `_newRound` |
| Praise in the notes strip | `card/praise_note.dart` (`nf-ink-and-bling`) | `Widget? praiseNote(BuildContext, RewardView)` | `_Feedback`, first child |
| Demo loading | `lib/app/demo_loader.dart` (`nf-strokes`) | `Future<void> loadDemo(AppServices s, Card c, {Item? item, WordEntry? word, isCurrent, show})` (the body of `_loadDemo`, moved) | the two `_loadDemo(` call sites |
| Tags and sticker | `lib/notebook/edge_tags.dart` (here), `lib/scribbles/sticker.dart` (`nf-scribbles`) | `List<Widget> scribbleSticker(NotebookLayout, NotebookState)` | `NotebookState.build` |
| Scribble leaf | `lib/app/section.dart` | `PracticeLeaf.scribble` (no tag of its own); `lib/notebook/pages/scribble_page.dart` (`nf-scribbles`) | `NotebookState._page` |
| Opening | `lib/notebook/opening/` (`nf-opening`) | `Notebook(initial: NotebookPlace?, reveal: Animation<double>?)`, both also on `Desk`; `PracticeViewModel.openLeaf` and `noteLeaf`, over `AppServices.openLeaf` and `saveOpenLeaf`; `EscribaBootstrap` wraps the app in `CoverOpening` | `bootstrap.dart`, `app.dart` (both owned by `nf-opening`) |
| Settings rows | `lib/notebook/pages/settings/drive_draft.dart` (`nf-drive-draft`), `settings/shine.dart` (`nf-ink-and-bling`), `settings/scribble_beta.dart` (`nf-scribbles`), `settings/latin_words.dart` (`nf-latin-words`) | each `List<Widget> rows(BuildContext, SettingsViewModel)` | `settings_page.dart`, four call lines: shine after the calligraphy note, the draft at the end of "My data", the other two under "What is beta" |
| Quick settings row | `lib/notebook/pages/quick/next_scribble.dart` (`nf-scribbles`) | `List<Widget> rows(BuildContext, PracticeViewModel)` | `quick_settings_sheet.dart`, last |
| Thermometer | `lib/notebook/pages/progress/thermometer.dart` (`nf-ink-and-bling`) | `List<Widget> thermometer(BuildContext, ProgressViewModel)` | `progress_page.dart`, top of the right page |
| Config | each change keeps its numbers in its own class (`HintTimingConfig`, `RewardConfig`, `ScribbleConfig`). `lib/learning/pacing_config.dart` and `lib/learning/session_planner.dart` are edited only by `nf-pace-and-hands` | | |
| Ink colours | `lib/ink/render/pen.dart`, `lib/notebook/pages/pen_page.dart`: `nf-ink-and-bling` owns the `InkColor` enum and the "Ink" rows; this change edits only the try-out box's clearing in `pen_page.dart` | | |

### Choices made in wave 0

Where two designs disagreed, or a seam could not work as written:

- **Credit** takes `known`, as `nf-hint-breathing` D5 has it, and `finish()` returns a future. `penDown` is given where the pen came down, because the race compares it with the sweep.
- **Slot layers** are two lists and not one: the canvas is one widget, so a layer lies before or after it. The wipe layer, which draws the red strokes, lies over the ink as today's demo does.
- **`loadDemo`** reports through `show` instead of returning a view: today a demo appears at once and is fitted to the font afterwards, and the data the grader may judge by comes with it.
- **Fire.** `nf-pace-and-hands` D6 and `nf-ink-and-bling` D6 both set `PracticeViewModel.fire`. It is `Rewards.fire` (heat and the backoff); heat alone is `SessionPlanner.heat.hot`.
- **`Rewards.decide` stores nothing**, since a verdict can be reopened within the grace window; `Rewards.recorded` counts the first try.
- **`Assessment.letters` already existed**, as each letter's legibility. The letters' quality of `nf-ink-and-bling` D2 is `Assessment.letterQualities` (null). `Assessment.judge` and `ownShape` are there for `nf-latin-letters` D8.
- **Help reaches the planner** as `AttemptOutcome.hinted` and `scheduled` (`HelpCredit` lives in `lib/app`); `AttemptRecord.hinted` is stored. `SessionPlanner.amend` changes `fullShown` and `bestBeauty`.
- **The track** goes to `gradeWord` and `estimateWord` as `track:`, for `nf-strokes` D4: their signature is in `services.dart`, which that change does not own.
- **Settings of a feature's own** go through `setting(key)` and `setSetting(key, value)` on the practice and settings view models.
- **`Notebook(reveal:)`** works already: it slides the tabs out and holds the card back until it completes. `NotebookLayout.of(leftHanded:)` exists and does nothing yet. `goTo` and `openPracticeLeaf` take `flip: false` for the riffle.
- **`StrokeDemoView.charStarts`** is empty until `nf-strokes` fills it, also for a letter.
- **`commitScribble`** takes a `ScribbleAnswer` and is on `PracticeViewModel`, which is all a page has.

## D12. Files

**Owned:** `lib/notebook/pages/practice_page.dart`, `lib/notebook/pages/card/card_layout.dart`, `card_theme.dart`, `spot.dart`, `rail.dart`, `rail_icons.dart`, `lift_hint.dart`, `slot_layers.dart`, `lib/notebook/edge_tags.dart`, `lib/notebook/notebook.dart` (layout and tags), `lib/notebook_ui/ruled.dart`, `lib/notebook_ui/theme.dart` (`rule`), `lib/ink/render/ink_painters.dart` (`GuideKind`, `GuidePainter`), `lib/app/guide_heights.g.dart`, `tool/guides/`, `lib/notebook/pages/common.dart` (`PageTitle`), `lib/notebook/pages/recall_cue.dart`.

**Touched at a seam only:** `lib/app/view_models.dart`, `lib/app/practice_controller.dart`, `lib/app/mock_view_models.dart` (getters of D11, in group 1); `lib/app/script_info.dart` (`guide` per script: one field per entry); `lib/notebook/pages/pen_page.dart` (clearing); `lib/app/section.dart` (`PracticeLeaf.scribble`); `settings_page.dart`, `quick_settings_sheet.dart`, `progress_page.dart` (call lines).

## D13. Replaces

| Change, capability | Requirement | What happens |
|---|---|---|
| `practice-modes`, practice-modes | "Stickers on the Practice page" | The bottom-edge half is replaced by "Run tags on the tab edge". The top-edge half stands |
| `practice-modes`, practice-modes | "Sticker tap areas" | Stands for the top edge; the tags follow "Tag tap areas" |
| `design-learning-runtime`, notepad-shell | "Practice bookmarks", "Bookmarks in portrait", "Bookmarks outside Practice" | Already replaced in part; the rest is replaced by `edge-tags` |
| `design-learning-runtime`, practice-session | "Prompt card" | "at the top of the notepad page" is replaced by "One spot says what to write" and D5 |
| same | "Recall from memory" | The pencilled "?" and the slot label "write it from memory" are replaced by the spot showing the clue. What is hidden is unchanged |
| same | "Prompt stays in the text area" | Stands; the margin copy-model is removed (the spot is the model) |
| same | "Check tick as \"check now\"" | Stands; the tick is the rail's first icon |
| same | "Immediate feedback", "Model on the attempt" | Stand; their place is the notes strip and the rail's third icon |
| same | "Assistance ladder" | "The current level SHALL be visible on the card" stands (margin note) |
| `fluid-learning-tts-and-ml`, notepad-shell | "Slots on the rules around the cell" | "spare lines stay ruled" is replaced by "Rules stop around a writing box" |
| `fluid-learning-tts-and-ml`, quick-settings-and-exploration | "Portrait prompt layout hygiene and multi-hand visual invariance" | The portrait prompt is replaced by the about lines and the spot |
| `fluid-learning-tts-and-ml`, fluid-practice-flow | "Known-script slot auto-collapse and reference fading" | The "hint" button is the hint eye; the rest stands |
| `calligraphy-pens`, calligraphy-pens | "Left hand" | "erasers at the right of the slot and the actions at its right end" is replaced by "The page mirrors for a left hand". The nib rule stands |
| `writing-hands`, writing-hands | "The card names its hand" | "on the slot's label line" becomes the title line; sizes stand |
| `design-learning-runtime`, notepad-shell | "Handwritten text on the rules" | Stands; the rule colour changes |

## D14. Reduced motion

D9's right column. The layout is the same. The clearing has no motion.

## D15. Tests

New file `test/notebook/card_layout_test.dart` (pure geometry) and `test/app/practice_page_layout_test.dart` (widgets), at 1180×820, 820×1180 and 390×844, each for a right and a left hand, with a letter, a 2-character Chinese word, an 8-letter Latin word and an Arabic word:

1. The spot, the rail and the box do not overlap; the spot's edge equals the box's edge (left for right hand, right for left hand).
2. No widget with a tap handler and no `Text` lies below `box.bottom` inside the page, except the lift hint (one `Text`, no handler). No tap area reaches below `box.top + 0.75·box.height`.
3. Every rail tap area is at least 44×44 and none overlaps another or a tag's.
4. The spot's rectangle is the same for a copy card and a memory card of the same length.
5. The box's rectangle is the same before and after the check, and after a hint step.
6. Each theme is derived for its card kind; the title text and swash colour match D3.
7. Tags: four, in the lower third of the tab edge, each tap area ≥ 44×44; left hand landscape: on the left edge and the pages are narrower by the strip; left hand portrait: on the right.
8. Rules: with a clearing, no rule pixel inside `reading` (read from a rendered image at five points per rule); the red margin pixel at the margin inside a cleared band is still red; outside, rules are `BFD6F1`. Resizing the box (writing size setting) moves the clearing in the same frame.
9. `test/perf/idle_frames_test.dart` extended: idle on a copy card, a memory card, after a check, and on the calligraphy page with its clearing.
10. Guide heights: the generated file is current; the Latin x-height line lies within 1 px of the rendered top of "x" in the model font.
11. Existing tests that look for `practice-check`, `practice-next`, `practice-hint`, `practice-model`, `practice-speak`, `dictation-replay`, `hand-tag`, `slot-target`, `attempt-mark`, `feedback` still find them. Tests for the removed label line, `copy-model`, `recall-mark`, `practice-demo` and the bottom-edge notes are rewritten here.

## Build plan

Sizes: XS under 1 h, S 1–2 h, M 2–4 h, L 4–8 h of an agent's work.

**Wave 0, alone, first (S–M).** `nf-practice-page` task group 1: the seams of D11 as stubs with today's behaviour; the whole suite stays green. Merge to `work/notebook-flow`. Everybody else branches from that commit.

**Wave 1, all at once, each in its own worktree:**

| Change | Size | Touches outside its own files |
|---|---|---|
| `nf-practice-page` groups 2–7 | L | nothing beyond D12 |
| `nf-hint-breathing` | L | nothing (fills its stubs) |
| `nf-ink-and-bling` | L | `pen.dart`, `pen_page.dart` ink rows |
| `nf-opening` | M | `web/index.html`, `web/sw.js`, `bootstrap.dart`, `app.dart` |
| `nf-strokes` | M | `script_info.dart` (entries `hant`, `hebr`, `jpan`), `adapters.dart`, `word_grader.dart` |
| `nf-pace-and-hands` | L | `pacing_config.dart`, `session_planner.dart`, `hand_path.dart`, `mastery.dart`, packs `hans.json`, `hant.json`; `script_info.dart` (entry `latn`) |
| `nf-latin-letters` | M | `lib/grading/` (new files, one call in `pipeline.dart`) |
| `nf-drive-draft` | XS | nothing |
| `nf-scribbles` groups 1–4 (build step, topics, composition, shuffle, sound) | L | `pubspec.yaml` assets, `languages_page.dart` (topics listed), `tool/pwa/precache.sh`, `domains.json` |

`script_info.dart` is edited by three changes, each in a different map entry, plus the `guide` field added in wave 0. `pubspec.yaml` is edited by `nf-strokes`, `nf-scribbles`, `nf-opening`, `nf-pace-and-hands` and `nf-latin-letters`, each adding asset lines under its own comment line, which wave 0 writes.

`web/sw.js` is edited by `nf-opening` (cover rule) and, in wave 2, `nf-latin-words` (models rule). `tool/pwa/precache.sh` is edited by `nf-scribbles` (sentence files by language) and `nf-latin-words` (skip `models/`). `adapters.dart` `toneFeedback` is edited by `nf-ink-and-bling` (levels), `nf-pace-and-hands` (the amber verdict) and `nf-latin-words` (the neutral verdict): each adds one branch; merge in that order.

**Wave 0 also adds**, because later designs count on them: `ItemState.fullShown`, `ItemState.met` and `ItemState.bestBeauty` in `lib/learning/item_state.dart` (stored, unused); `StrokeDemoView.charStarts` (empty); `Notebook(reveal:)` for the opening; `PracticeController.commitScribble` (a stub that throws); `Assessment.letterQualities` (null); the three rows of the quick-settings seam file.

**Wave 2, after wave 1 is merged:**

| Change | Size | Waits for |
|---|---|---|
| `nf-scribbles` groups 5–7 (the page, riffle, corner, quick setting) | L | practice page, hint breathing, paper rules |
| `nf-latin-words` | L | `nf-latin-letters` (its harness and its verdict seam). May be dropped from the release without touching anything else |
| `nf-ink-and-bling` group 6 (effects on words) | S | `nf-pace-and-hands` and `nf-latin-letters` merged |

**Wave 3, one agent (M).** New screenshots in `docs/ux/`, the whole suite, the idle-frame tests on all three sizes, then the merge to `main`.
