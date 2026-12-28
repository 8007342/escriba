# Language file: `docs/research/languages/<tag>.json`

One self-contained file per language. `tool/content/language.lua` checks it and
builds `assets/content/lang/<tag>.json`. Nothing else has to change for a
language whose writing system the app already knows.

```json
{
  "tag": "pt", "ownName": "Português",
  "track": "latn-pt",
  "writingSystem": "latn",
  "script": "Latn",
  "direction": "ltr",
  "tts": { "locale": "pt-BR", "fallbacks": ["pt-PT", "pt"] },
  "names": { "en": "Portuguese", "es": "portugués", "fr": "portugais", "ja": "", "ar": "", "zh-Hans": "", "zh-Hant": "", "ru": "", "he": "", "hi": "", "ko": "" },
  "scriptName": { "en": "Greek", "es": "Griego", "fr": "Grec" },
  "letters": [
    { "lower": "ã", "upper": "Ã", "name": "a com til", "sound": "/ɐ̃/", "translit": "ã",
      "like": { "en": "...", "es": "...", "fr": "..." },
      "group": "accented",
      "confusables": ["á"],
      "note": "optional, one short line",
      "examples": [ { "text": "maçã", "translit": "", "meanings": { "en": "apple", "es": "manzana", "fr": "pomme" } } ] }
  ],
  "words": [
    { "id": "food.water", "text": "água" },
    { "text": "saudade", "meanings": { "en": "longing", "es": "añoranza", "fr": "nostalgie" } }
  ],
  "sources": [ { "name": "", "url": "", "license": "" } ],
  "unsure": [ "every letter, sound or word that could not be confirmed, and why" ]
}
```

- `track`: `latn-<tag>` / `cyrl-<tag>`; for a new script its lower-case ISO 15924 code (`grek`, `telu`).
- `letters`: in teaching order: easy, frequent, useful letters first, grouped by `group`. Every letter the
  words need must be listed, and only letters the language uses. No case: `"glyph"` instead of `lower`/`upper`.
  `"kind"`: `letter` (default), `vowel`, `consonant`, `vowel_sign`, `sign`, `conjunct`. Text is NFC.
- `translit`: only for scripts other than Latin. Lower-case Latin letters, one system throughout.
- `like`: how it sounds, for somebody who reads English, Spanish or French; a few words.
- `words[].id`: the id of a word in `assets/content/domains.json` with the same meaning (its meanings are
  used). Dictionary form as a learner writes it: one word, 2 to 7 letters, no article, lower case unless the
  language writes a capital. Leave a word out rather than guess. All of topic `world` should be there when
  the language has the word.
- `words[].translit`: in the letters' system. An alphabet's words get it from their letters; give it where that is
  wrong (Greek ου, μπ), and always for a script with vowel signs.
- `tts`: `null` when no system voice speaks the language: the app then stays silent and never asks by ear.
- Each fact should be seen in a reference; open each source and record its licence. Facts (spellings, sounds)
  may be recorded; do not copy lists or prose from sources whose licence forbids it.
