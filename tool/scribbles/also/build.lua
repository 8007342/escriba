#!/usr/bin/env lua
-- Checks the lists of other answers and ships them.
--
--   lua tool/scribbles/also/build.lua [--check] [--tree DIR] [LANG ...]
--
-- Reads   docs/research/scribbles/also/<lang>.txt: `food.3 meal = lunch, dinner ~ other spelling`,
--         or `food.3 meal` alone: looked at, and only that word fits
--         docs/research/scribbles/content/, assets/scribbles/<lang>.<in>.json (of --tree)
-- Writes  assets/scribbles/<lang>.also.json
-- --check writes nothing and fails when the shipped files are out of date.
-- --tree: the sentences of another worktree.
-- Exit status: 0 done, 1 something is wrong (nothing is written then).
-- Gaps nobody has looked at yet are counted and do not stop it.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. package.path
local gaps = require('gaps')
local json, txt = require('json'), require('text')
local root, most = os.getenv('ESCRIBA_ROOT') or gaps.root, 5 -- the test builds in a folder of its own
local check, tree, langs = false, root, {}
do
  local i = 1
  while arg[i] do
    if arg[i] == '--check' then check = true elseif arg[i] == '--tree' then i = i + 1 tree = arg[i] else langs[#langs + 1] = arg[i] end
    i = i + 1
  end
  -- Those somebody has begun a list for.
  if #langs == 0 then for _, l in ipairs { 'en', 'es', 'fr', 'ar', 'ko', 'he', 'ja' } do if gaps.slurp(('%s/docs/research/scribbles/also/%s.txt'):format(root, l)) then langs[#langs + 1] = l end end end
end

local problems = {}
local function plain(s) return table.concat(txt.words(s), ' ') end
local function quote(s) return (json.encode(s):gsub('\n$', '')) end

-- What is shown while the gap is open, by sentence: the words that matter and
-- their meanings.
local function shown(lang, g)
  local out, s = {}, g.sentence
  local function add(t) if type(t) == 'string' then out[plain(t)] = true end end
  for _, w in ipairs(type(s.words) == 'table' and s.words or {}) do
    if plain(w.text) ~= plain(g.seed) then for _, k in ipairs { 'text', 'en', 'es', 'fr' } do add(w[k]) end end
  end
  return out
end
local function helpOf(lang)
  local numbers, out, n = {}, {}, 0
  for line in (gaps.slurp(tree .. '/tool/scribbles/ids/' .. lang .. '.txt') or ''):gmatch('[^\n]+') do
    if line:sub(1, 1) ~= '#' then numbers[n] = line:match('%S+') n = n + 1 end
  end
  for _, within in ipairs { 'en', 'es', 'fr' } do
    local src = within ~= lang and gaps.slurp(('%s/assets/scribbles/%s.%s.json'):format(tree, lang, within))
    if src then
      local ok, j = pcall(json.decode, src)
      for _, r in ipairs(ok and j.help or {}) do
        local id = (numbers[r[1]] or ''):gsub('^' .. lang .. '%.', '')
        out[id] = out[id] or {}
        for _, k in ipairs(r[3] or {}) do
          if (k[3] or 0) % 2 == 0 then out[id][plain(k[1])] = true out[id][plain(k[2])] = true end
        end
      end
    end
  end
  return out
end

-- What stands right before or after the gap and depends on the sound of the
-- word: a and an, an elided article, a Korean particle, the article of Hebrew,
-- what a Japanese word must end in. Nil or what is wrong.
-- Gender and number cannot be seen here.
local vowel = '^[aeiouhAEIOUH\xC3\xC5]'
local sensitive = {}
for c in ('은 는 이 가 을 를 과 와 아 야 으 로 예 였'):gmatch('%S+') do sensitive[c] = true end
local function closed(w)
  local c = utf8.codepoint(w, utf8.offset(w, -1))
  return c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 or 0
end
local function unlike(g, w)
  local before, after = g.text:match('^(.-){}(.*)$')
  if g.lang == 'en' then
    local article = before:match('(%a+) $')
    if article == 'a' and w:find('^[aeiouAEIOU]') then return 'a' end
    if article == 'an' and not w:find('^[aeiouAEIOUhH]') then return 'an' end
  elseif g.lang == 'fr' then
    if before:find('’$') and not w:find(vowel) then return before:match('%S+$') end
    local short = before:match('(%a+) $')
    if short and ('|le|la|de|je|ne|ce|que|ma|ta|sa|'):find('|' .. short:lower() .. '|', 1, true) and w:find('^[aeiouAEIOU]') then return short end
  elseif g.lang == 'ko' and after ~= '' then
    local next_ = after:sub(1, (utf8.offset(after, 2) or #after + 1) - 1)
    if sensitive[next_] then
      local a, b = closed(g.seed), closed(w)
      if next_ == '로' then a, b = a == 8 and 0 or a, b == 8 and 0 or b end
      if (a == 0) ~= (b == 0) then return next_ end
    end
  elseif g.lang == 'he' then
    -- Two articles, or none after the sign of a definite object.
    local joined = before:match('[\xD7\x90-\xAA]*$')
    local article, had = w:find('^ה') ~= nil, g.seed:find('^ה') ~= nil
    if article and not had and (joined == 'ה' or joined == 'וה' or joined == 'שה' or joined == 'ב' or joined == 'ל' or joined == 'כ') then return joined end
    if not article and had and (before .. ' '):find('את +$') then return 'את' end
  elseif g.lang == 'ja' then
    -- One honorific is enough; 本を but 長いな is wrong; 長い本 but 本い is no word.
    local honorific = before:find('お$') or before:find('ご$')
    if honorific and (w:find('^お') or w:find('^ご')) then return before:sub(-3) end
    if after:find('^な[^いか]') and w:find('い$') and not g.seed:find('い$') and not w:find('きれい$') and not w:find('きらい$') then return 'な' end
  end
end
-- How a word is written in its language, wherever it stands.
local final = { ['כ'] = 'ך', ['מ'] = 'ם', ['נ'] = 'ן', ['צ'] = 'ץ' }
-- Harmless in one country and rude in another (tool/i18n/README.md): nobody is
-- told that such a word fits too.
local rude = {
  es = 'cog%a* coj%a* cogí cogió concha conchas capullos? pollas? pijas? cajetas? pinches? culos? mierda coños? vergas? rajas? chup%a*',
  fr = 'chattes? gosses? merde foufounes?',
}
local function misspelt(lang, w)
  for p in (rude[lang] or ''):gmatch('%S+') do if w:lower():find('^' .. p .. '$') then return 'is rude in some countries' end end
  if lang == 'he' then
    for one in w:gmatch('[\xD7\x90-\xAA]+') do
      local last = one:sub(-2)
      if #one > 2 and final[last] then return ('ends in %s, not %s'):format(final[last], last) end
      for _, f in ipairs { 'ך', 'ם', 'ן', 'ף', 'ץ' } do if one:sub(1, -3):find(f, 1, true) then return f .. ' stands only at the end of a word' end end
    end
    for _, c in utf8.codes(w) do if txt.mark(c) then return 'is written without points' end end
  elseif lang == 'ja' then
    for _, c in utf8.codes(w) do
      if c >= 0xFF01 and c <= 0xFF9F then return 'has a sign of another width' end
    end
    if ('っッゃャゅュょョーんン'):find(w:sub(1, 3), 1, true) then return 'cannot begin so' end
  end
end

for _, lang in ipairs(langs) do
  local all, byId = gaps.read(lang, tree .. '/docs/research/scribbles/content')
  local lists, listed, bad = gaps.lists(lang, ('%s/docs/research/scribbles/also/%s.txt'):format(root, lang))
  for _, p in ipairs(bad) do problems[#problems + 1] = p end
  local help, letters = helpOf(lang), {}
  for _, g in ipairs(all) do for _, c in utf8.codes(g.seed .. g.text) do letters[c] = true end end
  local rows, words, spellings, none = {}, 0, 0, 0
  for _, x in ipairs(lists) do
    local g = byId[x.id]
    local function wrong(m) problems[#problems + 1] = ('%s.txt:%d: %s: %s'):format(lang, x.line, x.id, m) end
    if not g then wrong('there is no such gap')
    elseif g.seed ~= x.seed then wrong(('the missing word is now "%s", not "%s"'):format(g.seed, x.seed))
    elseif g.exact and #x.words + #x.spellings > 0 then wrong('a ' .. g.kind .. ' keeps its word')
    else
      if #x.words > most then wrong('more than ' .. most .. ' other words') end
      local seen, before, help1 = { x.seed }, shown(lang, g), help[x.id] or help[x.id:gsub('%l$', '')] or {}
      local said = ' ' .. plain(g.text:gsub('{}', ' ')) .. ' ' .. plain(g.title or '') .. ' '
      local function one(w, isWord)
        local p = plain(w)
        for _, c in utf8.codes(w) do if not letters[c] and not (lang == 'ko' and c >= 0xAC00 and c <= 0xD7A3) then wrong(('"%s" has a letter no sentence has: %s'):format(w, utf8.char(c))) break end end
        if #txt.words(w) > #txt.words(x.seed) + 1 then wrong(('"%s" is too long for the place of "%s"'):format(w, x.seed)) end
        for _, o in ipairs(seen) do if w == o then wrong(('"%s" is there twice'):format(w)) end end
        local odd = misspelt(lang, w)
        if odd then wrong(('"%s" %s'):format(w, odd)) end
        local at = unlike(g, w)
        if at then wrong(('"%s" does not go with "%s" beside the gap'):format(w, at)) end
        if isWord and gaps.alike(lang, w, x.seed) then wrong(('"%s" looks too much like "%s"'):format(w, x.seed)) end
        if isWord and (said:find(' ' .. p .. ' ', 1, true) or ((lang == 'he' or lang == 'ja') and txt.gives(gaps.language[lang], said, w))) then wrong(('"%s" stands in the sentence or its title'):format(w)) end
        if isWord and (before[p] or help1[p]) then wrong(('"%s" is shown as a word or a meaning before the answer'):format(w)) end
        seen[#seen + 1] = w
      end
      for _, w in ipairs(x.words) do one(w, true) end
      for _, w in ipairs(x.spellings) do one(w, false) end
      if #x.words + #x.spellings == 0 then none = none + 1 else
        words, spellings = words + #x.words, spellings + #x.spellings
        local function arr(t) local o = {} for i, w in ipairs(t) do o[i] = quote(w) end return '[' .. table.concat(o, ',') .. ']' end
        rows[#rows + 1] = ('[%s,%s,%s,%s]'):format(quote(lang .. '.' .. x.id), quote(x.seed), arr(x.words), arr(x.spellings))
      end
    end
  end
  local open, exact = 0, 0
  for _, g in ipairs(all) do if g.exact then exact = exact + 1 elseif not listed[g.id] then open = open + 1 end end
  print(('%s: %d gaps with other answers (%d words, %d spellings), %d where only one word fits, %d of kinds that keep their word, %d not looked at'):format(lang, #rows, words, spellings, none, exact, open))
  local out = ('{"schema":1,"lang":"%s","also":[\n%s]}\n'):format(lang, table.concat(rows, ',\n'))
  local path = ('%s/assets/scribbles/%s.also.json'):format(root, lang)
  if check then if gaps.slurp(path) ~= out then problems[#problems + 1] = path .. ' is out of date' end
  elseif #problems == 0 then
    local f = assert(io.open(path, 'w'))
    f:write(out)
    f:close()
  end
end
for _, p in ipairs(problems) do io.stderr:write(p, '\n') end
os.exit(#problems == 0 and 0 or 1)
