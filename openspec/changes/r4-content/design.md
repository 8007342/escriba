# Design

## D1 The writer's file

`docs/research/scribbles/help/<lang>.txt`, one block for each sentence. The full list of marks stands at the top of `tool/scribbles/help.lua`.

    @people_family.3 no
    Hi | hola | salut
    = papá | papa
    !joke "I'm hungry" says how you feel. ... | «I'm hungry» significa ... | « I'm hungry » veut dire ...
    ~ hungry | wanting food | con hambre | qui a faim

Plain text and not JSON: about 2,800 sentences are written by hand, and a line can be read and corrected by the owner. The `words` the sentences already have are key words without being repeated; the tool finds where they stand.

## D2 The shipped file

`assets/scribbles/<lang>.<in>.json`: help with sentences in `<lang>`, in the language `<in>`. A learner loads one of them for each language they practise. `tool/pwa/precache.sh` takes each as a "language" of its own, so the offline copy holds only files this device has asked for. Nothing else had to change for that.

    {"schema":1,"lang":"en","in":"es","help":[
    [number, translation, [[text, meaning, flags, nth], ...], [sort, why, [[word, meaning, reading], ...]]]

- `translation`: 1 the sentence's gloss, 0 none may be shown, or a better text.
- `flags`: 1 only after the answer, 2 the answer itself, 4 it stands in the title. Left out when 0.
- `nth`: how often the same letters stand before it. Left out when 0.
- The note is left out when there is none.

Old sentence files read as before; help is beside them. `en.en.json` has the notes alone, in plain English, for who understands none of the three.

## D3 In the app

`ScribbleLibrary.loadHelp(lang, helpLanguage(lang, understood), sentences)` gives a `ScribbleHelp` by number. `keys` hold their place in `full`, the sentence with its answer. `before(s)` are those that may be seen while the gap is open, also for a wider gap made by `steps.dart` (use the number of the sentence it was made from). `translation` and `note` are always only for after the answer. A small whole sentence (`wholeOf`) has no help.

## D4 What tells the answer

The tool marks a key word "only after" when it is the answer or a form of it, or when its meaning shares a word with the meaning of the answer. The writer can mark more with `>`. A key word inside the gap is an error.

## D5 What is not written

A meaning the writer was not sure of is left out and named in the report. Nothing is copied from a dictionary or a site.

## D6 Other answers that fit

Not part of this format. The builder "open-answers" keeps them in `<lang>.also.json`, by sentence id. A further gap has an id of its own there too (`en.food.3b`). Ids and numbers never change here.

## D7 One sentence, several words to ask for

A sentence is written once. Its line in `content/<lang>.jsonl` may hold, besides the gap in `text` and its `answer`:

    "gaps": [{"id": "b", "answer": "morning"}, {"id": "c", "answer": "never", "nth": 2, "level": 3, "item": "x.y", "avoid": ["sun"]}]

- `id`: a letter, `b` to `z`, written out, so that taking one away renames no other. The gap in `text` is `a`; its id and number are those of the sentence. The others are `en.food.3b`, `en.food.3c`. A letter is never used again for another word.
- `answer`: as it stands in the whole sentence, one word or a few that belong together. Korean particles and the Arabic and Hebrew "and" may stand joined outside the gap, as for the first one. `nth`: which one, when it stands there more than once.
- `level`, when it is not that of the sentence; `item`, the taught word, when the build does not find it (it finds topic words of the sentence's own topics); `avoid`, drawings that would show the word, when the build does not know (it knows topic words, the sentence's `words` and the drawings' names).

The build leaves the sentence out, with the reason, when the word does not stand there whole, when it stands elsewhere in the text or in the title too, or when a letter is missing instead of a word.

What the sentence owns is shared: meanings, translation, kind, note, transliteration, title. The help hides what tells the word now asked for; its meaning is that of the key word at its place, else a line `=b morning | ...` in the help file (an error without either).

Which words: content words that the rest of the sentence, the title or a saying everybody knows makes clear. Not "the", no particles. A joke keeps the word that makes it work, and another one only when it stays funny to read. Two or three further gaps are plenty for most; none is right for some.

Shipped as the 18th field of the sentence: `[number, letter, answer, how often the same letters stand before it, item, level, avoid]`. In the help a fifth field: `[letter, place of its key word or its meaning, places of the key words that tell it]`.

In the app `parseSentences` gives one `ScribbleSentence` for each gap: first all sentences, then the further gaps. `sentence` is the number they share, `gap` the letter. The deck puts other sentences between two gaps of one.

## D8 Transliteration, a word at a time

For Arabic, Hebrew and Korean it is the `reading` the sentences had: a word of it for each between two spaces of the text. Japanese has `"translit"`, in romaji, for each part between two spaces or signs (`。 、 「 」`), with `_` where the part has a space within: `ごはんを たべる。` is `gohan_o taberu.` Any language may have `translit`; it then wins over `reading`. `"title_translit"` does the same for the title. The build refuses a count of words that differs.

One system for each language, that of the word cards: Arabic `ash-shams`, `ḥ`, `ʿ`, `gh`, long vowels with a line, as it is said in the sentence; Hebrew `cheder`, `tsahov`, no marks; Korean the Revised Romanization as pronounced; Japanese Hepburn with `ā ī ū ē ō`, particles `wa`, `e`, `o`.

It is in the sentence file of its language, so nobody loads it for another. `transliterationOf(s)` gives each word with its place in `full` or in the title, without the one asked for; `answered: true` gives all. For a wider gap pass the wider sentence and its `text` decides (Japanese: pass `translit` on).

## D9 More than one file, and numbers that stay

Another writer adds `content/<lang>.<part>.jsonl` and `help/<lang>.<part>.txt` (for example `ar.plenty.jsonl`). All tools read them after the main ones. Ids there begin at `.101` in each topic (`ar.food.101`), so the main files never meet them; an id used twice, in one file or two, is refused.

A number is the place of the id in `tool/scribbles/ids/<lang>.txt`; further gaps have `<lang>.gaps.txt`, from 12288. Both lists only grow at the end, whatever the order of the sources. `ids/released.txt` holds how many were released and a sum of them: the build stops when one of those moved. At a release, write it anew for the lists as they then are.

When two branches added sentences, the lists conflict in a merge. Keep the lines of one side, leave the other's out, and run `lua tool/scribbles/build.lua`: it puts the missing ones at the end. Numbers that no release has shipped may change.

Below 4096 sentences and 4096 further gaps for each language: `steps.dart` adds 4096 and 8192 for the wider gap and the whole sentence.

## D10 Writing a sentence from nothing

One line in `content/<lang>.<part>.jsonl` (fields: `plan/scribbles-content.md`), and a block in `help/<lang>.<part>.txt`:

    {"id":"es.food.101","text":"No hay leche para el {}. Pide una taza a la vecina.","answer":"té","blank":"word","item":null,"kind":"reminder","topics":["food","home"],"level":1,"mood":"calm","title":null,"reading":null,"gloss":{"en":"There is no milk for the tea. Ask the neighbour for a cup.","fr":"Il n'y a pas de lait pour le thé. Demande une tasse à la voisine."},"words":[{"text":"leche","en":"milk","fr":"lait"},{"text":"vecina","en":"neighbour","fr":"voisine"}],"related":{"text":"Hoy no tomo nada.","en":"I am not having anything today.","fr":"Aujourd'hui, je ne prends rien."},"draw":{"tags":["door"],"avoid":["teacup"]},"check":null,"beta":false,"gaps":[{"id":"b","answer":"leche"},{"id":"c","answer":"vecina"}]}

    @food.101
    = tea | thé
    Pide | ask for | demande
    taza | cup | tasse

Then, in this order: `lua docs/research/scribbles/content/check.lua es`, `lua tool/scribbles/build.lua`, `lua tool/scribbles/help.lua es`. The last one writes nothing while anything is wrong, and `--read es 380 400` prints sentences with what they have and lack.
