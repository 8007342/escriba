# Design: Stroke order for whole words

## D1. Letters placed as the font places them

`composeWord` lays the word out with `TextPainter` in the model font and moves each letter's strokes to its place. The strokes of a letter lie in an em box centred on its own advance, so the letter's centre is its box's writing-side edge plus half that advance: kerning shortens a box at its far edge only. Right to left the same from the right edge. Hangul files are in cell space and are brought to the em box first (`(x - 0.1) / 0.8`).

Done at run time and not in assets: the letters' files are already fitted to the font, and any word of any text can be shown, Scribble answers included.

A word is shown only when every letter has strokes. Latin, Cyrillic, Greek and Hebrew strokes are never judged; Hangul syllables made for words lie in a set of their own (`hangul_words`) that the grader does not read, so a word's verdict stays what it was. That set has every syllable of the font, those of the letter pack too: each jamo is moved freely until it lies on the ink, closer than the pack's layout does. The pack's set stays as it is, because it is judged.

**Proof.** A test draws every word of every language and checks that the strokes stay on the ink of the model and that no ink is left without a stroke.

## D2. Arabic

Words stay composed at build time (`tool/refs/arabic`). Added:

- the hamza of أ إ ؤ ئ: carrier first, the hamza with the marks after the word (Wightwick and Gaafar, `ductus.md`), its own strokes those of ء;
- a stroke whose end stops short of the end of the centreline runs on to it (the roof of ح, the curl of ر after ع);
- waypoints for final س;
- the words the Arabic scribbles ask for.

Held as before: medial and final م, ه and ج ح خ, medial and final ع غ.

## D3. Devanagari

Composed at build time by `deva-words` into `assets/refs/deva_words`, glyph by glyph as the shaper places them. Each letter's strokes without its headline, then its signs, and **the headline once at the end of the word**, from left to right, lifted where a letter keeps its top open (ध भ थ अ). Source: J. W. Stone, *An Introduction to Written Hindi* (FSI, 1965): "the letters are first written without the top line. After all the letters of a word have been written, the top line is drawn straight across, joining them all in one." Snell and McGregor let beginners finish each syllable with its own line first; both are taught (`words.md`). The word-long line is taken because it is the rule of the letter cards (headline last) carried to the word.

Signs: ा ी ु ू े ो and the anusvara, after the body of their syllable (Lambert, McGregor, FSI), on the glyphs of the font (`tool/refs/print/deva-marks.json`). Shown as beta.

Left out, and every word that has one: letters the research does not settle (त प य ल ह ट ड च श ज and others: one source, or two that differ), ि (its hook before or after the consonant), ै ौ (which upper stroke first), candrabindu, nukta and conjuncts (no drawing compared).

## D4. Pace

A word plays at the pace of a letter up to 6 s; what is longer is played faster, and no word takes more than 12 s. The letter being written is in full red; finished ones step back to a lighter red and lose their numbers. At the end all are in full red again.

## D5. Scribbles

The strokes are the last step of the hint sequence there too. The whole model stands longer before them (2.4 s instead of 1.2, doubling as on a card). When the pen comes down the strokes go at once; a rest of the pen brings them back. They count as help through `HintStep.strokes`, as on a card. Any answer whose letters have strokes has a demo, whether or not the app teaches the word.

An idle page draws nothing: the demo's controller ends, and the layer asks for frames only while something fades.
