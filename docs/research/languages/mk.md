# Macedonian (mk), track `cyrl-mk`, writing system `cyrl`: notes

## Alphabet and its authority
- 31 letters, one sound each: а б в г д ѓ е ж з ѕ и ј к л љ м н њ о п р с т ќ у ф х ц ч џ ш.
  Codified in 1945 (alphabet commission, adopted 3 May 1945; orthography 7 June 1945); the current
  norm is the Правопис на македонскиот јазик (Institute for Macedonian Language "Krste Misirkov").
- No я ю ё й э ы щ ь ъ. Seven letters are not in Russian: ѓ ќ ѕ џ љ њ ј.
- ѓ and ќ are single code points (U+0453, U+045C); NFC keeps them precomposed, never г/к + U+0301.

## Choices made
- Order: the 24 letters shared with the app's Russian pack come first, in that pack's own order
  (а о к м т е в н р с у х п г л д б з и ф ш ж ц ч), so progress carries over (the checker reports
  "24 shared"); then ј њ љ ќ ѓ ѕ џ by frequency. Groups: "shared with Russian", "Macedonian letters".
- Transliteration: the digraph system of Macedonian passports / BGN-PCGN (gj kj dz dzh lj nj zh ch sh,
  c for ц, h for х, j for ј). Plain ASCII, fully regular, so it is generated letter by letter.
- Verbs in the 3rd person singular present (no infinitive exists), adjectives masculine singular.
- Letter names: the name field holds the letter itself (see `unsure`).

## Where the sound differs from Russian (same letter)
- е is always /ɛ/, never "ye"; и never softens the consonant before it; о is never reduced to a.
- No hard/soft consonant pairs. л is dark, clear before е и ј; the soft ones are own letters љ њ.
- ч is hard (English ch), х is a light h, г is always g (never v as in Russian его).
- р can be a vowel-like syllable: срце, црн, дрво is regular but прст has no vowel.
- Stress is fixed on the third syllable from the end (second-to-last in two-syllable words).

## Sounds that surprise
- ѓ /ɟ/ and ќ /c/: palatal stops, between "gy/dy" and "ky/ty"; nothing equal in English, Spanish or French.
- ѕ /dz/ is one letter that looks like Latin s; џ /dʒ/; ј looks like Latin j but sounds y.

## Cursive (note only, nothing done in the data)
- Macedonian and Serbian italic/cursive lower case differ from Russian: г is a dotless ī-shape with a
  bar above (Russian: mirrored s), п is ū-shaped with a bar (Russian: n), т is ш-shaped with a bar
  (Russian: m); ѓ and ќ follow г and к with the acute; д usually has its loop upward; б has the
  Serbian flag shape. Fonts choose these with OpenType `locl` for language mk/sr: Noto Sans has such
  forms only in its italic. The app's Russian cursive font (Marck Script) shows the Russian shapes,
  so a cursive level for Macedonian needs either `locl` support or a different font, and the grader
  must accept the barred forms.
- Print forms are identical to Russian print for the shared letters; Noto Sans covers all 31 (U+0400-045F),
  but the repo's subset holds only the Russian letters: rerun `tool/fonts/subset.sh`.

## What is unsure
- ветер/ветар and вилушка/виљушка (left out); син "blue" equals син "son" (blue left out).
- Likenesses for ѓ ќ; letter names; whether a device has an mk-MK voice.
- Wiktionary was unreachable; 114 nouns agree exactly with Macedonian Wikipedia titles, the others
  (verbs, adjectives, everyday synonyms) rest on my own knowledge.

## A native speaker should check first
1. другар, кола, стол, рерна, танц, шешир, лек, мирен, жежок: the natural word for the meaning?
2. Verb forms: доаѓа, зборува, гледа (see/look), скока, трча, плете, готви.
3. тенџере, чинија, пенкало, џемпер, ќебе, овошје: spelling.
4. The cursive shapes a school in North Macedonia teaches today for г п т д б.

## Sources
- Wikipedia: Macedonian alphabet, Macedonian phonology, Romanization of Macedonian (CC BY-SA 4.0);
  Macedonian Wikipedia titles through interlanguage links; Unicode Cyrillic chart (Unicode-3.0);
  assets/content/cyrl-ru.json for the shared letters.
