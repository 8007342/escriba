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
- The composer keeps the foot band free. If a sentence does not fit, use the template `plain`.
- The picture holds no name, date, score or other data about the learner.

## D3. The sheet

A page laid over the notebook: the picture, the one-liner under it, "another line" to swap it, then `share`, `copy picture`, `save picture`, and a close cross. Only the ways the browser supports are shown. Closing returns to the scribble with its corner lifted, and the timer stays off.

**Tap rule.** Safari allows sharing and copying only directly from a tap. The PNG is therefore made when the sheet opens, the buttons are active only once its bytes are ready, and the handler calls the browser with no `await` before it.

| Way | Call | Notes |
|---|---|---|
| share | `navigator.share({files: [png], text})`, offered if `canShare` accepts the file | The address is inside `text`. No separate `url`. Some apps keep only the picture, which is why the address is on it too |
| copy picture | `navigator.clipboard.write([ClipboardItem({'image/png': Promise})])` | picture only, then "copied" in pencil |
| save picture | an `<a download>` on a blob | hidden in the installed app on iPad and iPhone, where the share sheet has "Save Image" |

`AbortError` (the learner closed the share sheet) is silent. Any other error shows one pencil line and leaves the other ways usable.

Not confirmed by documentation: how sharing behaves in the app installed on an iPad's home screen. The owner tests it there.

## D4. One-liners

`assets/content/share_lines.json`, in English, Spanish and French, written for each language and not translated. The app's language decides, else English. Shuffled, no repeat until all were shown. The address is appended on its own line.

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
