#!/usr/bin/env lua
-- languages.lua: builds ../languages.json, the table behind the Languages
-- page: one row per language the learner can tick, with its track.
--
--   lua gen/languages.lua <CLDR dir>
--
-- <CLDR dir> holds the `languages.json` files of the npm package
-- cldr-localenames-full as <locale>.json, one for each tag below, for example
--   curl -o ja.json https://cdn.jsdelivr.net/npm/cldr-localenames-full/main/ja/languages.json
-- Only the 121 names used are kept. Source: Unicode CLDR, Unicode License V3.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/../../../../tool/content/?.lua;' .. package.path
local json = require('json')
local arr = json.arr

local dir = arg[1]
if not dir then io.stderr:write('usage: lua gen/languages.lua <CLDR dir>\n') os.exit(2) end

-- Row order is fixed (design D2). `explains`: the content and the pages can
-- explain things in this language today.
local ROWS = {
  { 'en', 'English', 'latn-en', { 'latin' }, 'latn', 'ltr', 'en-US', { 'en-GB', 'en' }, true },
  { 'es', 'Español', 'latn-es', { 'latin' }, 'latn', 'ltr', 'es-ES', { 'es-MX', 'es' }, true },
  { 'fr', 'Français', 'latn-fr', { 'latin' }, 'latn', 'ltr', 'fr-FR', { 'fr-CA', 'fr' }, true },
  { 'ja', '日本語', 'jpan', { 'hira', 'kana', 'jpan-kanji' }, 'jpan', 'ltr', 'ja-JP', { 'ja' }, false },
  { 'ar', 'العربية', 'arab', { 'arab' }, 'arab', 'rtl', 'ar-SA', { 'ar-EG', 'ar' }, false },
  { 'zh-Hans', '简体中文', 'hans', { 'hans' }, 'hani', 'ltr', 'zh-CN', { 'zh-Hans', 'zh' }, false },
  { 'zh-Hant', '繁體中文', 'hant', { 'hant' }, 'hani', 'ltr', 'zh-TW', { 'zh-Hant', 'zh-CN', 'zh' }, false },
  { 'ru', 'Русский', 'cyrl', { 'cyrl-ru' }, 'cyrl', 'ltr', 'ru-RU', { 'ru' }, false },
  { 'he', 'עברית', 'hebr', { 'hebr' }, 'hebr', 'rtl', 'he-IL', { 'he' }, false },
  { 'hi', 'हिन्दी', 'deva', { 'deva-hi' }, 'deva', 'ltr', 'hi-IN', { 'hi' }, false },
  { 'ko', '한국어', 'hang', { 'hang-ko' }, 'hang', 'ltr', 'ko-KR', { 'ko' }, false },
}

-- CLDR gives Korean no whole name for the two Chinese rows; its composition
-- rule for Korean is language + "(" + script + ")" (localePattern "{0}({1})",
-- script names 간체 and 번체).
local COMPOSED = { ko = { ['zh-Hans'] = '간체', ['zh-Hant'] = '번체' } }

local cldr = {}
for _, r in ipairs(ROWS) do
  local tag = r[1]
  cldr[tag] = json.read(dir .. '/' .. tag .. '.json').main[tag].localeDisplayNames.languages
end

local languages = arr({})
for _, r in ipairs(ROWS) do
  local names = {}
  for _, o in ipairs(ROWS) do
    local into = o[1]
    local script = COMPOSED[into] and COMPOSED[into][r[1]]
    names[into] = cldr[into][r[1]] or (script and cldr[into].zh .. '(' .. script .. ')')
      or error('CLDR has no name of ' .. r[1] .. ' in ' .. into)
  end
  languages[#languages + 1] = {
    tag = r[1], ownName = r[2], track = r[3], packs = arr(r[4]), writingSystem = r[5], direction = r[6],
    ttsLocale = r[7], ttsFallbacks = arr(r[8]), explains = r[9], names = names,
  }
end

json.order({ 'meta', 'languages', 'tag', 'ownName', 'track', 'packs', 'writingSystem', 'direction', 'ttsLocale',
  'ttsFallbacks', 'explains', 'names', 'notes', 'version', 'sources', 'name', 'url', 'license' })
json.write(here .. '/../languages.json', {
  meta = {
    version = 1,
    notes = 'names: the name of the language in each of the eleven languages (key: the language it is written in).',
    sources = arr({ {
      name = 'Unicode CLDR, localised language names', url = 'https://cldr.unicode.org/', license = 'Unicode-3.0',
    } }),
  },
  languages = languages,
})
print('wrote languages.json')
