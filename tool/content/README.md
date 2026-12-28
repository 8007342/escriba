# Content tools

`normalize.lua` turns the research seed in `docs/research/content-seed/*.json`
into the bundled content packs (schema v1) in `assets/content/`:

- one pack per script: `latin`, `cyrl-ru`, `arab`, `hans`, `hant`, `hira`, `kana`, `jpan-kanji`, `hebr`, `deva-hi`, `hang-ko`;
- `domains.json` (interest domains and short words);
- `languages.json` (the rows of the Languages page: names from Unicode CLDR, the
  track each language is practised in, speech locales). Its seed is built by
  `docs/research/content-seed/gen/languages.lua`;
- `index.json` (the list of packs the app loads).

## Run

From the repository root (Lua 5.4, no extra rocks; `json.lua` sits next to the script):

```bash
lua tool/content/normalize.lua            # rebuild assets/content/ ...
lua tool/content/enrich_v2.lua            # ... and add the schema v2 enrichment
lua tool/content/normalize.lua --check    # validate only, write nothing
lua tool/content/normalize.lua --seed DIR --out DIR
```

Exit status: `0` ok, `1` validation failed (nothing is written), `2` bad usage
or an unreadable seed file. Every problem is printed as
`error: <seed file>: <field>: <message>`. Warnings (dropped optional anchors,
items without examples) do not fail the run.

Validation fails on: missing item ids or glyphs, duplicate ids (across all
packs), confusable, false-friend, Han counterpart, kanji `hanziLink` or anchor
references that do not resolve, teaching groups naming unknown items, packs
without a licence or source, and shared Han items that differ between `hans`
and `hant`.

After changing the seed, rerun the tool and commit both the seed and
`assets/content/`. Then run `flutter test test/content`.

## Schema v1 (summary)

```
{ "schema": 1,
  "pack": { id, version, role (reference|target), scriptId (latn|cyrl|arab|hans|hant|jpan|hebr|deva|hang),
            script (ISO 15924), lang, direction (ltr|rtl), name{en,fr,es}, nativeName,
            scriptName{en,fr,es}, scriptNativeName, sources[{name, url?, path?, license?}], licenses[] },
  "items": [ { id "<pack>.<local>", sharedId?, kind, glyph, forms{...}?, names{...}, meanings{en,fr,es}?,
               translit?, translitSystems{...}?, sound?, anchors{sound{en,fr,es}?, match?, relation?,
               shapeItem?, soundItem?}?, falseFriendOf?, finalFormOf?, counterpart?, hanziLink?,
               confusables[], order, strokeCount?, strokeCounts{simplified,traditional}?, extended,
               examples[{text, translit?, reading?, vocalized?, lang?, script?, meanings{en,fr,es}}],
               variants[{glyph, label?, translit?, sound?, forms?}]?, verify, notes[]?, extra{...}? } ],
  "teachingGroups": [ { id "<pack>.g.<name>", label, itemIds[] } ] }
```

- `forms`: Latin/Cyrillic `{lower, upper}`; Arabic `{isolated, initial, medial, final}`
  as contextual strings (base letter + ZWJ), absent for forms a letter does not have;
  Han `{simplified, traditional}`; Devanagari vowels `{independent, matra, withKa}`,
  consonants `{full, half}`.
- Han (design D8): a character identical in both sets appears in `hans` and `hant`
  with ids `hans.uXXXX` / `hant.uXXXX` and the same `sharedId` `han.uXXXX`; the catalog
  merges them into one item. A character that differs is two items linked by
  `counterpart`. Kanji link to the Han item with the same form via `hanziLink`.
- Reference ids (`confusables`, `falseFriendOf`, `hanziLink`, anchors) use the
  canonical id: the `sharedId` when there is one.
- `extra` carries script-specific data (Arabic `connectsLeft`, `dots`, `shapeFamily`;
  Han `radical`, `strokeSequence`, `stage`; kana `row`, `base`, `diacritic`; kanji
  `readings`; Devanagari `varga`, `shapeGroup`, `components`; Hangul `stage`, `layout`,
  `consonantKind`, syllable `jamo{initial, medial, final}`). Hangul packs jamo (`consonant`,
  `vowel`) and the syllable blocks (`syllable`) of the Korean short words; words are spelled
  with blocks.
