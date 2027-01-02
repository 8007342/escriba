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
