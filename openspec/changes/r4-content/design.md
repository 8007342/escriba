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

Not part of this format. The builder "open-answers" keeps them in `<lang>.also.json`, by sentence id; ids and numbers never change here.
