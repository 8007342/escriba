# Croatian (hr), beta: research notes

## Alphabet and its authority

- Gaj's Latin alphabet (abeceda): 30 letters. The norm is the *Hrvatski pravopis* of the Institut za
  hrvatski jezik i jezikoslovlje (pravopis.hr); the site could not be reached from this machine, so the
  facts were read at Wikipedia (en: Gaj's Latin alphabet, Serbo-Croatian phonology; hr: Hrvatska abeceda).
- `hr.json` lists the 27 letters written with one sign: a b c č ć d đ e f g h i j k l m n o p r s š t u v z ž.
- The other three letters, **dž, lj, nj**, are written with two signs (dvoslovi). They are explained in the
  notes of d, ž, l, n and j and are not letters of the file. Capitals: Dž Lj Nj at the start of a word,
  DŽ LJ NJ in all capitals. In the alphabet they follow d, l and n.
- q, w, x, y are not in the alphabet; they appear only in foreign names. None is listed.

## Choices made

- Standard Croatian, ijekavian: mlijeko, vrijeme, cvijet, snijeg; kruh, tjedan, vlak, glazba, nogomet,
  juha, žlica, rajčica, kava (the Croatian words, not their Serbian or Bosnian counterparts).
- Teaching order: five vowels, then consonants by frequency and ease (m n t k s j l r d p v b g z h c f),
  then the five marked letters š č ž ć đ, with the more frequent first.
- Letter names as in the sources: a, be, ce, če, će, de, đe, e, ef, ge, ha, i, je, ka, el, em, en, o, pe,
  er, es, eš, te, u, ve, ze, že.
- 226 words: 221 from `domains.json`, and 5 of our own (đak, anđeo, džep, ljeto, hvala) so that đ, dž and
  lj are practised; no word of the domain list within 7 letters contains đ.
- Planets take a capital in Croatian: Zemlja, Mars.
- Adjectives in the short dictionary form (crven, sretan); verbs in the infinitive.
- Built by a Lua script from a compact list and checked by another: valid JSON, NFC (no combining marks;
  confirmed with Python's unicodedata), every letter of every word and example is a listed letter, every
  id exists, no duplicate texts, lengths 2 to 7.

## Sounds that surprise

- c is always /ts/ (crta, ovca), never k or s. j is the y of "yes". h is /x/, always sounded.
- r can be the vowel of a syllable: srce, crn, vrt, trčati.
- č (hard) and ć (soft) are different letters, as are dž and đ. Most Croatians pronounce each pair alike,
  so the difference is mainly one of spelling, and the one learners (and natives) get wrong most often.
- đ is d with a stroke (U+0111, capital U+0110), not the Icelandic eth and not d followed by j.
- v is soft, between English v and w. Vowel length and pitch accent exist but are never written.
- Spelling is close to one letter per sound; no silent letters.

## What is unsure

- No word was seen in a dictionary: Wiktionary, pravopis.hr and Hrvatski jezični portal all reset the
  connection. The words come from the author's knowledge; the common ones are safe, the list in
  `unsure` names the doubtful ones.
- meni (menu) against jelovnik; pizza against pica; lampa against svjetiljka; momčad against ekipa;
  posao against rad; drvo against stablo; kukica and vuna as craft terms.
- Left out because the same spelling would occur twice: month (mjesec, same as moon) and ticket (karta,
  same as map). Left out for length: fotografija, čokolada, prijatelj, zvijezda, računalo, kalendar.
- Missing from topic `world`: photo and chocolate only.
- Text-to-speech `hr-HR`: voices exist but are not on every device; accent is unwritten and may be misread.

## What a native speaker should check first

1. The words in the "unsure" list above, above all meni, pizza, kukica, lampa.
2. Every č and ć in the word list (mačka, kuća, noć, voće, povrće, pećnica, šećer, vruć, hlače, čarapa,
   rajčica, momčad, trčati, ključ, učitelj, učenik, četiri, čitati, ići, doći).
3. The ije/je spellings: mlijeko, dijete, cvijet, rijeka, bijel, snijeg, vrijeme, korijen, lijek against
   mjesec, medvjed, vjetar, sjeme, pjesma, pjevati, vidjeti.
4. The likeness hints for ć and đ, which are hard to describe for English, Spanish and French readers.
5. Whether the short adjective forms are what a learner should write first.
