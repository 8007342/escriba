# Checking the translations

Local models read every translation the app ships and point at the ones that look wrong. They are often mistaken, so a person decides. The app and its tests never need a model.

```
lua tool/i18n/check.lua en-es en-fr        # asks, prints what nobody has looked at yet
lua tool/i18n/check.lua all                # every language
lua tool/i18n/check.lua --accept "both are used" en-es   # what is still printed is right: not asked again
lua tool/i18n/conflicts.lua en es          # one word with two meanings, without a model
lua tool/i18n/measure.lua en-es            # how good the judges are, on gold.txt
```

Needs Ollama (`OLLAMA=http://host:11434`, qwen2.5:14b). Every answer is kept in `build/i18n/`, so a stopped run goes on where it was. `ROOT=dir` checks another checkout, `--sentences` adds the Scribbles.

- `gold.txt`: pairs known to be right or wrong. Add to it what a judge gets wrong.
- `reviewed.txt`: accused pairs that a person found right. `--accept` writes them there.

## How good the judges are

Measured on `gold.txt` with qwen2.5:14b: errors found, and good pairs accused.

| Judge | en-es found | accused | en-fr found | accused | 9 others into en found | accused |
|---|---|---|---|---|---|---|
| asked straight out | 40/50 | 3/45 | 44/50 | 4/43 | 87/90 | 9/90 |
| the same, backwards | 33/50 | 1/45 | 35/50 | 3/43 | 87/90 | 8/90 |
| **both of these** | 45/50 | 4/45 | 47/50 | 6/43 | 89/90 | 14/90 |
| says the meanings first | 44/50 | 9/45 | 43/50 | 7/43 | 88/90 | 7/90 |
| translates without seeing ours | 37/50 | 1/45 | 39/50 | 3/43 | 87/90 | 4/90 |
| all six questions, any | 49/50 | 11/45 | 48/50 | 14/43 | 90/90 | 34/90 |
| bge-m3 nearer than .6 | 21/50 | 13/45 | 15/50 | 14/43 | 49/90 | 24/90 |

Others: it pt ru ar he hi ko ja zh. Their errors in the set are coarser than the Spanish and French ones, so the numbers flatter.

- On our own data the judges are weaker than on the set: of the 103 Spanish and French pairs that were changed, they had pointed at 31. They say nothing when a translation is right but fits two words, and they passed "mañana (madrugada)" for morning. Read the list as well.
- Do not trust them for Telugu: 5 of 8 good pairs are accused. Nahuatl is weak, and Croatian, Romanian and Macedonian were not measured.
- Embeddings are of no use here.

The help words, one sentence in a request and only the wrong ones named (`gold-help.txt`): 54 of 60 found, 49 of 292 good ones accused, 2.4 s a sentence. Asked for a verdict on each word: 55 of 60 and 42 of 292, in four times the time. On the real help in English, Spanish and French 2,428 of 16,053 words were accused, and a person who read them all found none wrong.

## Words that are rude somewhere

Keep out of Spanish what is harmless in one country and rude in another: coger (tomar, agarrar), concha alone (concha de mar, caracola), capullo, raja, chupar; out of French chatte and gosse. `translations_test.dart` holds the short list.

## Correcting one

Never change an id. A note in brackets ("pièce (de monnaie)") is safe everywhere. Changing the word itself is not, where it is a word to write in English, Spanish or French.

Correct the source, then build:

| What | Source | Build |
|---|---|---|
| Words of the topics | `docs/research/content-seed/gen/domains.txt`, `domains.lua` | `gen/domains.lua` |
| Example words of a script | `docs/research/content-seed/gen/<script>.lua` | the same file |
| Examples of Latin letters | `docs/research/content-seed/latin.json`, by hand | |
| Later languages | `docs/research/languages/<tag>.json` | `tool/content/language.lua` |
| The ten later topics | `docs/research/scribbles/content/words-en.jsonl` (`note`: the sense, shown behind the English) | `tool/scribbles/build.lua` |
| Praise, phrases, gap sentences | `assets/content/praise.json`, `enrichment.json`, by hand | |

After the first three come `tool/content/normalize.lua`, `enrich_v2.lua` and `tool/scribbles/build.lua`. Beware: for ar, hi, ja, ko, ru and zh they now pick other example words than the ones that ship, and `gen/latin.lua` would lose the meanings added by hand. So build twice in a copy, from the old and from the new sources, and apply only the difference to `assets/content/` (`diff -ru`, `patch`).
