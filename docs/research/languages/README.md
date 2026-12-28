# Adding a language

The first eight were added on 28 December 2026: Portuguese, Italian, Romanian, Croatian, Nahuatl
(Latin letters), Macedonian (Cyrillic), Greek and Telugu (scripts that were new to the app). They are
marked Beta: off until ticked, with a red warning, because no native writer has read them.

## Steps

1. `lua tool/content/language.lua --new <tag>` writes an empty file. Fill it in as [FORMAT.md](FORMAT.md)
   says, with notes beside it in `<tag>.md` (sources, choices, what is unsure).
2. `lua tool/content/language.lua --check` until it has no errors, then without `--check` to build it.
3. `tool/fonts/subset_one.sh <font dir> NotoSans` when the language brings new characters. It names the
   ones the font lacks.
4. Add the track to `test/grading/beta_letters_test.dart` and `beta_words_test.dart`, and the tag to
   `test/content/beta_languages_test.dart`. Run `flutter test`.
5. When a native writer has read the file: `"beta": false`.

For a writing system the app does not know yet, also:

- a font (open licence, plain school shapes) in `assets/fonts/script`, `SOURCES.txt`, `pubspec.yaml`,
  `tool/fonts/subset.sh` and `test/helpers.dart`;
- an entry in `lib/app/script_info.dart` (font, direction, stroke sets);
- the red stroke demos: `tool/refs/print/README.md`. The script can be learned without them, from the
  grey model alone (Telugu today).

## What it costs

| | Letters | Shared with a language already there | Words | One agent's time |
|---|---|---|---|---|
| Italian | 28 | 26 | 209 | 1 min |
| Portuguese | 38 | 36 | 216 | 3 min |
| Romanian | 31 | 28 | 217 | 3 min |
| Croatian | 27 | 22 | 226 | 4 min |
| Nahuatl | 26 | 14 | 138 | 4 min, plus most of the research |
| Macedonian | 31 | 24 | 222 | 5 min |
| Telugu | 66 | 0 | 184 | 10 min, plus the font |
| Greek | 32 | 0 | 203 | 12 min |

Those are an agent's times for the data file, without the shared set-up (about 2 and 10 minutes) and the
app work of the first time. Stroke demos for a new alphabet of about 50 letters: 5 to 15 minutes more. In
the app: 45 to 80 kB for each language, and 116 kB for the Telugu font.

So the machine part is small. **The real cost is a person who writes the language**, for an hour or so:
reading 200 words and 30 letters, and watching the strokes. Nothing here replaces that.

## What was learned

- **A letter is shared by its state.** `latin.a` is one letter in ten languages: what the hand knows in
  French counts in Portuguese. Only the letters no understood language has are new; these must be marked
  so (`learningItemsFor`), or an English reader is taken to know ã already.
- **Words borrow meanings from the topics** (`food.water`), so a new language needs only its own spelling,
  and "across languages" works with it at once.
- **The 7-letter limit drops the same words everywhere**: chocolate, photo, vitamin. A digraph listed as a
  letter counts as one (Nahuatl tl, Telugu క్క).
- **No voice, no listening, and no dictation.** A Spanish voice reading Nahuatl teaches it wrong (ll, x, h, long vowels), so
  `tts` is null: the app never asks by ear, and a word never seen is copied before it is asked.
- **Choose one spelling and say which.** Nahuatl is Classical, in the spelling of the dictionaries with
  long vowels marked; today's communities write it otherwise (*siwatl, kalli*). Portuguese is Brazilian.
- **The grader needed no tuning.** Letters written by simulated hands: at most 0.4 % refused (Telugu
  1.3 %), no other letter accepted. Of sampled words nearly all are accepted; about 1 in 20 with one wrong
  letter still passes when the letters stand apart, 1 in 7 in Greek and 1 in 3 in Telugu when the word is
  read as one shape. These are drawn hands, not people.
- **Test with pen strokes, not with traced fonts, where strokes exist.** A traced macron falls apart into
  dots, and right words looked refused. And a font that is not loaded in a test draws boxes: look at the
  model's bounds before believing a refusal.
- **Check that a check can fail.** Dictionary look-ups returned "nothing missing" while every request was
  being refused. Wiktionary, INALI, UNAM and most school sites could not be reached; words were compared
  with Wikipedia titles where possible, and each file lists what stayed `unsure`.
- **Stroke order of printed letters has few sources.** What rests on one source or on the general rule is
  marked in `tool/refs/print/*/ductus.json`.

## Where a native writer should look first

- Nahuatl: vowel lengths recalled and not re-read (listed in `nah.json`), and ē/i, ō/o variants.
- Telugu: everyday against formal words; all of them.
- Greek: the strokes of α β ρ δ κ Π Σ Ω Φ Ψ. Russian: Ж И Ф Д Б.
- Croatian and Macedonian: the doubtful words in `unsure`.
