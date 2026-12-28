# Measured: two hands per script

2026-12-28, with the app's own grader, on **simulated hands** (ink traced from the model fonts, then resized, slanted, shaken and spaced unevenly). No person's handwriting was used, so real rates will be lower. Tests that repeat these: `test/grading/other_hand_test.dart`, `test/grading/hand_words_test.dart`.

## Letters (small letters, 27 Hebrew and 33 Russian)

| | Hebrew cursive | Russian cursive |
|---|---|---|
| Right letters accepted in their own hand | 162 of 162 | 197 of 198 |
| Wrong letters accepted (every pair) | 5 of 702 (ו י ן among themselves) | 5 of 1056 (л>м, а>е, д>у, у>д, л>и) |
| Recognised when the first hand was asked, lead 0.05 | 71 of 73 | 81 of 81 |
| Wrong letters excused as "other hand" (bar: 2%) | 0 of 686 | 0 of 1053 |

"Other hand" is therefore on for both scripts.

## Words

| Right words accepted / words one letter off accepted | Letters apart | Joined |
|---|---|---|
| Hebrew cursive | 93 of 93 / 5 of 85 | does not join |
| Russian cursive | 102 of 102 / 8 of 100 | 81 of 81 / 12 of 106 |
| Russian print, for comparison | 102 of 102 / 5 of 100 | 80 of 81 / 21 of 106 (one shape) |

At the usual limits 30 of 79 wrong joined words passed. Two changes bring it down: look-alikes of the cursive hand, and a stricter fit for every stretch of a joined word (0.76 instead of 0.66). The bar of design D7 is met (at most 15% of right words rejected, no more wrong ones passed than in print), so written Russian cursive words can ship.

## Shape classes

The grader calls a letter "same" only when each hand's letter passes as the other's. It is strict here, because Marck Script is smaller and slanted: ш, ю and а come out as new although a reader sees one shape. The class only decides how much teaching a letter gets, and a "near" letter that fails its first probe is taught anyway, so letters whose shape is one to the eye are set to "near" by hand.

| | Same | Near | New |
|---|---|---|---|
| Hebrew, measured | ס | ו י ר כ ן ה פ | the other 19 |
| Hebrew, used | ס ו י ן ר כ | נ ה ח ת ק ך ד ט פ | א ב ג ז ל מ ם ע צ ץ ף ש |
| Russian, measured | о у ф | к е с х я з ё ж ы ь ъ | the other 19 |
| Russian, used | о с е ё х у | а к м н р л з ы ь ъ э ю ч ш щ ц ж ф я б | т д г и й п в |

"Used" was set by eye from a sheet of both fonts. Nobody who writes Hebrew or Russian has checked it.

## The second hand does not slow the first

Simulated: 30 letters, 8 known, every cursive card failed. Print takes 55 cards alone and 55 beside cursive within one session (76 cards in all). Split into days of 60 cards it takes 62: a new day goes over what was half learned.

## Thin letters in Latin words

Measured while Latin moved from the school hand to print. *país* and *cocinar*, written right, failed in most simulated hands: i and í, one stem wide, match only 0.58 to 0.70 with the slightest slant, and one letter below 0.7 sank the word. Such letters now pass from 0.56 when nothing but their shape is off.

| Right words accepted / one letter off accepted | School hand, before | Print | Print, thin letters allowed |
|---|---|---|---|
| English | 81 of 81 / 30 of 106 | 81 of 81 / 22 of 106 | 81 of 81 / 22 of 106 |
| French | 81 of 81 / 21 of 108 | 81 of 81 / 9 of 108 | 81 of 81 / 8 of 108 |
| Spanish | 77 of 78 / 39 of 101 | 74 of 78 / 21 of 101 | 78 of 78 / 21 of 101 |

Hebrew and Russian words, block, print and cursive, gave the same numbers as before.
