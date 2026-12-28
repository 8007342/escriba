# Romanian (ro): notes for the beta language file

## Alphabet and its authority

- 31 letters: the 26 of the basic Latin alphabet plus ă, â, î, ș, ț. The authority is the Academia Română
  through its DOOM (Dicționarul ortografic, ortoepic și morfologic al limbii române). q, w and y are
  official since the 1982 edition; k, q, w, y occur only in loanwords and names.
- ș and ț carry a COMMA below (U+0219, U+021B and capitals U+0218, U+021A). The cedilla forms
  (U+015F, U+0163) are considered wrong by the Academy; the checker refuses them.
- â and î are one sound, /ɨ/. Since the 1993 decision: î at the start and at the end of a word, â inside
  (înota, câine). Both are taught, each with the other as a confusable.

## Choices made

- Teaching order: the five plain vowels, the frequent consonants (m n t r l s c p d), then ă early because
  most feminine nouns end in it, the other consonants, ș ț â î, and last the group `rare` (x k q w y).
- Groups: `basic`, `accented` (ă ș ț â î), `rare`.
- One letter name per letter (be, ce, haș, je, ka, kü, zet, "î din a", "î din i"); others exist.
- Verbs are the dictionary headword without the particle "a" (mânca, not "a mânca"), to stay one word.
- Nouns have no article (casă, not casa "the house"); adjectives and person nouns are masculine singular.
- Earth is "Terra", because "Pământ" and soil "pământ" would differ only by a capital.
- Month is left out: "lună" is already the moon, and texts may not repeat.
- 217 words, all with an id of domains.json; no words of our own. 24 of the 26 `world` words: "ciocolată"
  (9 letters) and "vitamină" (8) are too long.

## Sounds that surprise

- ă is the neutral vowel /ə/ (English "about", French "le"); Spanish has no such sound.
- â / î is /ɨ/: say "oo" with the lips spread. Neither English, Spanish nor French has it.
- c and g change before e and i: ce, ci = /tʃ/ and ge, gi = /dʒ/ (as in Italian); che, chi, ghe, ghi keep
  /k/ and /ɡ/ (cheie, ochi).
- A final unstressed i after a consonant is not a full vowel; it only softens the consonant (bani, ochi,
  cinci). "copii" has a real /i/, "copiii" two.
- j is /ʒ/ as in French "jour", never the Spanish or English j. h is always sounded.
- e at the start of a few old words (el, este, eu) is said /je/. oa and ea are diphthongs (soare, stea).
- Stress is not written and has to be learnt word by word.

## What is unsure

- dexonline.ro and en.wiktionary.org could not be reached from this forge (connection reset on every
  try), so NO word was seen in a dictionary in this session. The alphabet, the letter names, the comma
  rule and the â/î rule were read on the English and Romanian Wikipedia pages. The words are common
  vocabulary given from knowledge; doubtful ones were left out (see `unsure` in ro.json).
- "kilo" and "foto" are familiar short forms (kilogram, fotografie). "kilo" is the only word with k.
- "cald" for hot (it also means warm), "lână" for yarn (it means wool), "iubire" for love (against
  "dragoste"), "merge" for go (against "duce").
- The sounds given for q, w, y depend on the loanword.

## What a native speaker should check first

1. The verb form: is the bare headword (mânca, scrie, vedea) acceptable to write, or does it look odd
   without "a"?
2. "Terra" against "Pământ"; "kilo" and "foto" as words to teach.
3. The words given from knowledge with ș, ț, â, ă in them: ședință, știință, sămânță, șosetă, mănușă,
   cămașă, pălărie, ceață, rețetă, câștiga.
4. The `like` hints for ă and â/î in English, Spanish and French.
5. Whether x, k, q, w, y should be shown to a learner at all, or only when a word needs them.

## Text to speech

`ro-RO` with fallback `ro`. A Romanian system voice exists on Android and iOS/macOS (Ioana); none was
tested here.
