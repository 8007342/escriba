# Design

- **The models point, a person decides.** Each judge is measured first on a handmade set (`tool/i18n/gold.txt`) of right and wrong pairs: errors found, good pairs accused.
- **Judges**: qwen2.5 asked directly in both directions, asked to write both meanings first, asked to translate without seeing our answer, and embeddings. `measure.lua` compares them alone and combined.
- **Resumable**: every answer is kept in `build/i18n/`, and only missing ones are asked. One request at a time, with a context of 4096.
- **Ids stay**: notes in brackets are stripped wherever an id or a written word is made from a meaning. The word itself may change only where no id comes from it.
- **Same examples as before**: some packs no longer build to exactly what ships, because topic words were added after them. The corrections are therefore built from the old and the new sources, and only the difference is applied.
