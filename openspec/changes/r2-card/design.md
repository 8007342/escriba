# Design

## D1. What broke the card

Every row of the paper has a fixed height (`RuleMetrics.lineSpacing`), and text sizes come from it. Flutter then multiplied each text by the system's text size (iPadOS: Settings, Display, Text Size; browsers: the root font size). At 1.3 the title and the left page leave their rules, the word in the write spot runs over its swash, the note sign and the box, and lines are cut off. No test or screenshot set a text size. The iPad simulator shows the same faults from 1.12 up and none at 1.0. Whether the owner has a larger size set is not known.

At 1.0 the test of D3 found smaller faults: the ✓ and ✗ of a left hand under the coloured tabs, long names and meanings cut off, icons on the thumbs at low windows, a last row cut in half on the left page.

`EscribaApp` stops the scale from reaching the texts and hands it to the paper (`PaperScale`). `RuleMetrics.forPage` multiplies the rules by it, up to the cap where a card fits. Sizes that get no larger text are listed in D2. Bold Text still reaches the texts.

## D2. The cap

A page keeps a least number of rules in its height and of rule heights in its width; measured by the test of D3, not guessed: 16 rules and 9.5 rule heights (`RuleMetrics.leastLines`, `leastWidth`). That gives every iPad window from 590 px wide up to about 1.3 times its usual text (1.30 to 1.33; larger system sizes stay there), and phones and windows of 375 to 390 px no larger text at all: their page is at the least width already. Tabs and tags are sized by the screen and do not grow. On a left page with fewer than 17 rows the known letter gets one line instead of a block, no row stays blank, and the notes on examples and echoes come last: only they may need scrolling.

## D3. The measuring test

`test/notebook/card_overlap_test.dart` walks the render tree of the open page and collects what is painted: each text by its ink-carrying boxes, each icon, mark, swash and the box, in screen coordinates. It fails when two of them overlap that are not made to (a word on its own swash is), when one leaves the page or crosses the red margin, when text is cut off by an ellipsis, a fade or a clip, and when a text shrinks under 8 px. The teacher's note is fitted by its own part and has its own test. Runs over screens, safe areas, text sizes, Bold Text, scripts, longest contents, stages, hands and writing sizes, and after a rotation.

## D4. Start again over the shape

Until d9de71b the margin had two erasers: blank and trace. The trace eraser comes back as the third icon of the rail: check, eraser, shape, eye. It is the eraser followed by the step `full` of `HintSequence`: the model is there when the pen comes down, so `reached` is `full` and `creditFor` counts the answer as a copy. No new rule. After a recorded check it starts a retry, as the eraser does. When the box is too low for four icons in a column they stand two by two.

## D5. What counts as rubbing out

Judged when the pen lifts, never while it moves. The zigzag's turning points along its main axis cut it into legs. All of these must hold, sizes in letter heights (`LessonFrame.unit`):

| | why |
|---|---|
| enough legs | w has 4, m 5, ш 6 |
| legs long enough | dots and teeth (س) are small |
| legs straight | loops (eee, lll) are not |
| legs back over each other: small step between legs, measured over two, against their length | mmm goes back over itself and then moves on |
| the patch is wider than a line | going over one line to thicken it is writing |
| quick | care is not haste |
| at least three legs, and a quarter of all, cross older ink | writing lies beside the older ink; along a lone stem few legs can cross it |

The numbers are in `ScribbleEraseConfig`; the false alarm rate is measured in `test/ink/scribble_erase_test.dart`. In doubt the ink stays: the zigzag is then a stroke like any other, and the eraser is there.

Gone is every stroke the zigzag touches, whole, and the zigzag.

Measured, with speed never counting against a scribble. Judged as it is written, against the older strokes of the same attempt: 0 of 8,949 strokes (715 by 20 real writers and Hebrew written on an iPad, 2,480 of every letter the app has strokes for, 5,754 in words of all scripts). Writing the same thing again over old ink: 1 of 10,036; with a pen that goes back over its own line instead of lifting: 21 of 2,318, nearly all Han. Scribbles seen: 81% with 6 passes, over 99% with 7 or more. The scribbles are simulated.

## D6. Bringing back

A back arrow (44 px) stands in the red margin beside the box, below its ✓, and in place of the ← of a right-to-left script, from the moment ink is rubbed out until the next stroke is written. One tap puts everything back, in its old order. The erased ink fades in 200 ms (at once with reduced motion).

## D7. What is recorded

- Before the check, rubbing out is the learner's own correction: the attempt goes on, its clock too, and the first check is the first attempt.
- After the check the word goes back to being written with what is left. The verdict that was shown counts, once: if it still waited for its grace, it is stored at that moment. What is written next is a retry, stored and not counted. The one exception is a check that ran out while the word was unfinished: that verdict was the app's haste, and is dropped as when the learner writes on.
- A scribble that was right stays right, with one record.
- After rubbing out, the automatic check waits at least as long as after an undo; the next pen-down stops it. A card about to turn by itself waits while the pen is down.
- Bringing back is no new attempt either: what is checked again is a retry.

## D8. Apple Pencil double tap and squeeze

Not built. Web: Safari gives pages pointer events (pressure, tilt, hover, `pointerType: pen`) and nothing for double tap or squeeze; no Apple page says so outright, several projects found it so. iOS: the gestures reach an app through UIKit's `UIPencilInteraction` (double tap: iPadOS 12.1, Pencil 2 and Pro; squeeze: iPadOS 17.5, Pencil Pro only). Flutter has no event for them: `lib/ink/` could get them from a `UIPencilInteraction` on the Flutter view in the runner and a channel like `SpeechChannel.swift`, or from the package `flutter_apple_pencil`. The learner's choice in iPadOS (`preferredTapAction`: eraser, last tool, palette) should be respected.
Sources: developer.apple.com/documentation/uikit/apple-pencil-interactions, pub.dev/packages/flutter_apple_pencil.

## D9. The hint under the palm

`CardLayout.lift` is worked out from the pen, not from the box's edge: the middle of a resting hand lies about 3.5 cm to the side and 5.5 cm below the pen's tip (`CardLayout.palmAt`, 185 and 285 px at an iPad's 52 px a cm), to the right for a right hand, to the left for a left one. The line is centred there, at least one rule below the box, never below the page's last rule (the number stands under it) and never past the text's edges, so it stays off the tabs. On a phone the page ends earlier and the line goes as far as it can. The 3.5 and 5.5 cm are a usual adult writing grip; only a hand on an iPad can confirm them.

`CardLayout.drawing` is the free room beyond the icons, for the small drawing of a card's kind; null where there is none.
