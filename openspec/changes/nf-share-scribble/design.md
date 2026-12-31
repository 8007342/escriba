# Design: Share a scribble

## D1. The icon

- Shown when a Scribble's verdict is `woah`. Not on a plain pass or "good", and not on other cards.
- It appears with the lifted corner (`nf-scribbles` D7), next to it on the inner side: a hand-drawn arrow leaving a small box, 44×44 tap area, spoken label "share this scribble". Drawn still.
- NextScribble: with Slow or Fast the page waits at least 6 s after the icon appears, then turns and the icon goes with it. With Off it stays until the learner turns. A tap on the icon cancels the timer.
- No backoff on the icon: every woah has it. It is quiet, and nothing asks the learner to share.
- Hidden when the browser can neither share, copy nor save a picture.

## D2. The postcard

- PNG, 1080×1350, recomposed for that size from the same `(sentence id, seed)` through `compose.dart`, not a screenshot: no tabs, rail, box border, guidelines, corner, hint notes or verdict tick. The learner's strokes stand in the blank, rendered by the app's own pen in their ink and shimmer.
- Foot band, about 11% of the height: the axolotl from `docs/research/cover-art/engraving.svg`, "Grab a stylus!" in the sharpie hand and `https://escriba.tlatoani.net` below it. "Grab a stylus!" stays English, as the owner wrote it.
- As built: the scribble is composed on a page of 1080×1186 and the foot (164 px) is a strip of its own below it, so drawings may stand on its edge. The paper has the notebook's rules and red margin, kept clear around the ink. A pencil line under the ink says where the gap was, since the box is not drawn. The strokes keep the size they had against their box; ink that ran far over its edges is made smaller, never cut. If a sentence does not fit, use the template `plain`.
- The picture holds no name, date, score or other data about the learner. The PNG keeps only the parts that are pixels and colours (`barePng`); the file is always called `escriba-scribble.png`.
- The picture is made once, in the app: drawn after the sheet is on the screen, then encoded while nothing moves. A browser's own canvas is not used to encode, because Safari's private mode puts noise into it.

## D3. The sheet

A page laid over the notebook: the picture, the one-liner under it, "another line" to swap it, then `share`, `copy picture`, `save picture`, and a close cross. Only the ways the browser supports are shown. Closing returns to the scribble with its corner lifted, and the timer stays off.

**Tap rule.** Safari allows sharing and copying only directly from a tap. The PNG is therefore made when the sheet opens, the buttons are active only once its bytes are ready, and the handler calls the browser with no `await` before it.

| Way | Call | Notes |
|---|---|---|
| share | `navigator.share({files: [png], text})`, offered if `canShare` accepts the file | The address is inside `text`. No separate `url`. Some apps keep only the picture, which is why the address is on it too |
| copy picture | `navigator.clipboard.write([ClipboardItem({'image/png': blob})])` | picture only, then "copied" in pencil |
| save picture | an `<a download>` on a blob | hidden in the installed app on iPad and iPhone, where the share sheet has "Save Image" |

`AbortError` (the learner closed the share sheet) and `InvalidStateError` (it is still open) are silent. Any other error shows one pencil line and leaves the other ways usable.

Not confirmed by documentation: how sharing behaves in the app installed on an iPad's home screen. The owner tests it there.

## D4. One-liners

`assets/content/share_lines.json`, in English, Spanish and French, written for each language and not translated. The app's own words are English only, so the first language under "I understand" that has lines decides, else English. Shuffled, no repeat until all were shown; the shuffle lasts as long as the app runs. The address is appended on its own line.

**en**
- My keyboard is jealous.
- The axolotl approves of my handwriting.
- One small stroke for me, one giant scribble for my notebook.
- I came for one letter. I stayed for the ink.
- Autocorrect had nothing to do with this.
- My pen speaks more languages than I do.
- Doctors hate my handwriting: they can read it.
- He who speaks is a tlatoani. He who scribbles is having more fun.

**es**
- Mi teclado está celoso.
- El ajolote aprueba mi letra.
- Vine por una letra y me quedé por la tinta.
- Con esta letra, hasta la lista del súper parece poesía.
- Mi pluma ya habla más idiomas que yo.
- El corrector automático no tuvo nada que ver.
- Se me fue la mano... ¡y qué bonito se fue!

**fr**
- Mon clavier est jaloux.
- L'axolotl valide mon écriture.
- Venu pour une lettre, resté pour l'encre.
- Même ma liste de courses a du style.
- Mon stylo parle plus de langues que moi.
- Le correcteur automatique n'y est pour rien.
- J'ai pris la plume, elle ne veut plus me lâcher.

## D5. The GitHub icon

- `https://github.com/8007342/escriba`, opened with `openInNewTab`, beside the version line in `Signature`.
- Art: "Tillandsias GitHub App.png" from the owner's `8007342/macron.dev` (`assets/`), 1254×1254 on a white square. Cut to its circle with a transparent outside, 96×96 WebP under 8 KB; note the source in `SOURCES.txt`.
- Drawn one text line high. The link above it already has a tall tap area that covers the version line, so that area reaches up over the flourish instead of down, still 44 px high, and the icon gets 44×44 below it. The version moves to a rule of its own; where the rules are too close for both areas (small screens held sideways), one more rule is added. The row of version and icon is centred as one. Spoken label: "Escriba on GitHub, opens in a new tab".

## D6. Checks

1. The icon is there on a woah and absent on pass, good, miss and ordinary cards.
2. The timer waits at least 6 s and stops on a tap.
3. The postcard has the right size, holds the learner's strokes and the address, and is the same for the same seed.
4. Share is called inside the tap with the prepared bytes; cancel is silent; unsupported ways are hidden (fake platform).
5. No network request is made by the sheet.
6. The GitHub icon opens the right address; its tap area and the tlatoani.net one do not overlap, on three sizes.
7. (owner, on the iPad) Share from Safari and from the installed app; copy and paste into a message.

## D7. How the page uses it

`ShareScribble` (`lib/scribbles/share/share_scribble.dart`) is complete in itself: it shows nothing unless the level is `woah` and the device has a way out, asks for its 6 s, stops the turn on a tap, and lays the sheet over the notebook through the app's `Overlay`. It goes beside the lifted corner, on the inner side, once there is an answer: in the `Stack` of `lib/scribbles/sticker.dart`, after `_corner(context)` and under the same condition, in a `Positioned` with `left: atLeft ? page.left + kCornerTap : page.right - kCornerTap - ShareScribble.tap` and `top: page.bottom - ShareScribble.tap`. The page's `keepOut` for the corner grows by `ShareScribble.tap` on that side, so that nothing is drawn under it:

```dart
ShareScribble(
  level: answer.level,
  scribble: WrittenScribble(
    sentence: answer.sentence,
    seed: answer.seed,
    template: answer.template,
    strokes: answer.strokes,
    frame: answer.frame,
    font: c.writing.style.fontFamily,
    brush: pen.brushOn(unit: answer.frame.unit, nibWidth: c.writing.style.nibWidth, nibAngle: c.writing.style.nibAngle),
  ),
  library: c.library!,
  languages: c.s.understood,
  onHold: (least) {
    if (least == null) c.holdTurn();
  },
)
```

`onHold(Duration least)`: do not turn by itself before `least` from now. `onHold(null)`: do not turn by itself any more. The controller already waits `ScribbleConfig.woahStays` after a woah, so only the second needs a line; that time counts from the verdict and the icon comes a little later, so it must be 7 s for the icon to have its 6.

Pictures to look at: `tool/share/sheet_test.dart` (a contact sheet, kept as `docs/ux/nf/postcards.webp`) and `tool/share/share_sheet_shots_test.dart`.
