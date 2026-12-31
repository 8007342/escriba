#!/usr/bin/env lua
-- Turns the writers' sentences and the artist's drawings into what the app
-- ships. Run it again whenever one of them changed; the same input gives the
-- same files.
--
--   lua tool/scribbles/build.lua [--check] [--strict] [--content DIR] [--library DIR]
--                                [--out DIR] [--domains FILE] [--ids DIR]
--
-- Reads   docs/research/scribbles/content/<lang>.jsonl, words-<lang>.jsonl, concepts.json
--         docs/research/scribbles/library/art.json and its SVGs
--         assets/scribbles/templates.json (checked, not written)
-- Writes  assets/scribbles/<lang>.json, art.bin, art.json, index.json
--         assets/content/domains.json (the ten topics and their words)
--         tool/scribbles/ids/<lang>.txt (a sentence's number; never reused)
--
-- A sentence or a drawing that fails a check is left out and named in the
-- report, so one bad line cannot stop a release. --strict makes that an error;
-- --check writes nothing and fails when the shipped files are out of date.
-- Exit status: 0 done, 1 out of date or (--strict) something left out, 2 the
-- input cannot be used at all.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
local root = here .. '/../..'
package.path = here .. '/?.lua;' .. root .. '/tool/content/?.lua;' .. package.path
local json, svg, vocab, cmap = require('json'), require('svg'), require('vocab'), require('cmap')
local null = json.null

local opt = {
  content = root .. '/docs/research/scribbles/content', library = root .. '/docs/research/scribbles/library',
  out = root .. '/assets/scribbles', domains = root .. '/assets/content/domains.json', ids = here .. '/ids',
}
do
  local i = 1
  while arg[i] do
    local k = arg[i]:match('^%-%-(%a+)$')
    if k == 'check' or k == 'strict' then opt[k] = true
    elseif k and opt[k] and arg[i + 1] then i = i + 1 opt[k] = arg[i]
    else io.stderr:write('unknown argument: ' .. arg[i] .. '\n') os.exit(2) end
    i = i + 1
  end
end

local function die(m) io.stderr:write('build.lua: ' .. m .. '\n') os.exit(2) end
local function slurp(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local s = f:read('a')
  f:close()
  return s
end
local function read(path)
  local ok, v = pcall(json.read, path)
  return ok and v or die(tostring(v))
end
local function set(l) local t = {} for _, v in ipairs(l) do t[v] = true end return t end
local function sorted(t) local l = {} for k in pairs(t) do l[#l + 1] = k end table.sort(l) return l end
local function text(v) return type(v) == 'string' and v:find('%S') ~= nil end

---------------------------------------------------------------- what is written
local files = {}
local function emit(path, s) files[#files + 1] = { path, s } end

-- One line per element of the outer list, so a change reads as a change.
local function compact(v)
  if v == null then return 'null' end
  local t = type(v)
  if t == 'table' then
    local out = {}
    if json.isarray(v) then
      for i, x in ipairs(v) do out[i] = compact(x) end
      return '[' .. table.concat(out, ',') .. ']'
    end
    for i, k in ipairs(sorted(v)) do out[i] = compact(k) .. ':' .. compact(v[k]) end
    return '{' .. table.concat(out, ',') .. '}'
  elseif t == 'number' then
    return math.type(v) == 'integer' and tostring(v) or (('%.4f'):format(v):gsub('0+$', ''):gsub('%.$', ''))
  elseif t == 'string' then return (json.encode(v):gsub('\n$', ''))
  else return tostring(v) end
end
local function rows(list)
  local out = {}
  for i, v in ipairs(list) do out[i] = compact(v) end
  return '[\n' .. table.concat(out, ',\n') .. '\n]'
end

---------------------------------------------------------------- the report
local left, notes, amounts = {}, {}, {}
local function leave(where, why) left[#left + 1] = where .. ': ' .. why end
local function note(m) notes[#notes + 1] = m end

---------------------------------------------------------------- text
local folded = {}
do
  local up, lo = {}, {}
  for _, c in utf8.codes('ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖØÙÚÛÜÝŒŸ') do up[#up + 1] = c end
  for _, c in utf8.codes('àáâãäåæçèéêëìíîïñòóôõöøùúûüýœÿ') do lo[#lo + 1] = c end
  for i = 1, #up do folded[up[i]] = lo[i] end
end
local function low(c) return c >= 65 and c <= 90 and c + 32 or folded[c] or c end
local function mark(c) -- vowel points and joiners
  return c >= 0x0591 and c <= 0x05C7 and c ~= 0x05BE or c >= 0x064B and c <= 0x065F or c == 0x0670 or c == 0x0640
    or c >= 0x200B and c <= 0x200F or c >= 0x0300 and c <= 0x036F
end
local function letter(c)
  if c < 0x80 then return c >= 48 and c <= 57 or c >= 97 and c <= 122 end
  if c < 0xC0 or c == 0xD7 or c == 0xF7 or c >= 0x1F000 then return false end
  if c >= 0x2000 and c <= 0x2BFF or c >= 0x3000 and c <= 0x3004 or c >= 0x3008 and c <= 0x303F then return false end
  if c == 0x060C or c == 0x061B or c == 0x061F or c == 0x05BE or c == 0x05F3 or c == 0x05F4 then return false end
  return not (c == 0x30FB or c >= 0xFF00 and c <= 0xFF0F or c >= 0xFF1A and c <= 0xFF20)
end
local function words(s)
  local out, cur = {}, {}
  for _, c in utf8.codes(s) do
    c = low(c)
    if letter(c) then cur[#cur + 1] = utf8.char(c)
    elseif not mark(c) and #cur > 0 then out[#out + 1] = table.concat(cur) cur = {} end
  end
  if #cur > 0 then out[#out + 1] = table.concat(cur) end
  return out
end
local function letters(s)
  local n = 0
  for _, c in utf8.codes(s) do if not mark(c) then n = n + 1 end end
  return n
end

local prefixes = {
  ar = { '', 'ال', 'و', 'ف', 'ب', 'ك', 'ل', 'وال', 'بال', 'لل', 'فال', 'كال' },
  he = { '', 'ה', 'ו', 'ב', 'ל', 'מ', 'ש', 'כ', 'וה', 'שה', 'מה', 'כש' },
}
-- Whether `s` holds the word or words `answer`, also behind a joined article.
local function gives(lang, s, answer)
  local a = words(answer)
  if #a == 0 then return false end
  if lang == 'ja' then
    local w = table.concat(a)
    if letters(w) == 1 and utf8.codepoint(w) >= 0x3040 and utf8.codepoint(w) <= 0x30FF then return false end
    return table.concat(words(s)):find(w, 1, true) ~= nil
  end
  local t = words(s)
  for i = 1, #t - #a + 1 do
    local first = false
    for _, p in ipairs(prefixes[lang] or { '' }) do first = first or t[i] == p .. a[1] end
    if not prefixes[lang] and #a == 1 then first = first or t[i] == a[1] .. 's' or t[i] == a[1] .. 'es' end
    for j = 2, #a do first = first and t[i + j - 1] == a[j] end
    if first then return true end
  end
  return false
end

-- The whole word around a letter's gap.
local function whole(s, a, b, answer)
  local first
  for p, c in utf8.codes(s:sub(1, a - 1)) do
    if letter(low(c)) or mark(c) then first = first or p else first = nil end
  end
  local tail = ''
  for _, c in utf8.codes(s:sub(b + 1)) do
    if not (letter(low(c)) or mark(c)) then break end
    tail = tail .. utf8.char(c)
  end
  local head = first and s:sub(first, a - 1) or ''
  return head .. answer .. tail, a - #head, b + #tail
end

---------------------------------------------------------------- the packs
local domains = read(opt.domains)
do -- without what an earlier run added
  local new, keep = {}, json.arr({})
  for _, t in ipairs(vocab.topics) do new[t[1]] = true end
  for _, d in ipairs(domains.domains) do if not new[d.id] then keep[#keep + 1] = d end end
  domains.domains = keep
end
local topics = {}
for _, d in ipairs(domains.domains) do topics[d.id] = true end
for _, t in ipairs(vocab.topics) do topics[t[1]] = true end

-- The ten topics and their words.
local wordRows = {} -- lang → { [topic/en] = row }
for _, l in ipairs(vocab.languages) do
  local lang, name = l[1], 'words-' .. l[1] .. '.jsonl'
  local s = slurp(opt.content .. '/' .. name)
  if s then
    wordRows[lang] = {}
    local n = 0
    for line in s:gmatch('[^\r\n]+') do
      n = n + 1
      local ok, w = pcall(json.decode, line)
      if not ok or type(w) ~= 'table' or not (text(w.word) and text(w.en) and text(w.es) and text(w.fr)) then
        leave(name .. ':' .. n, 'a word or one of its meanings is missing')
      else wordRows[lang][tostring(w.topic) .. '/' .. w.en] = w end
    end
  else note(name .. ' is not there yet') end
end
local function slug(s) return (s:lower():gsub("[^%w]+", '_'):gsub('^_+', ''):gsub('_+$', '')) end
local function kanaCount(s) return utf8.len(s) end
if next(wordRows) then
  local concepts = read(opt.content .. '/concepts.json')
  for _, t in ipairs(vocab.topics) do
    local list = json.arr({})
    for _, en in ipairs(concepts[t[1]] or {}) do
      local key, spell, count, first = t[1] .. '/' .. en, {}, {}, nil
      for _, l in ipairs(vocab.languages) do
        local w = (wordRows[l[1]] or {})[key]
        if w then
          first = first or w
          local skip = (vocab.untaught[l[1]] or {})[t[1] .. '.' .. slug(en)]
          if not skip and #l.packs > 0 and l.packs[1] ~= 'latin' then
            local r = text(w.reading) and w.reading or nil
            if l[1] == 'ja' then
              spell.ja = { text = w.word, kana = r }
              count.ja_kana = kanaCount(r or w.word)
            else
              spell[l[1]] = { text = w.word, translit = r }
              count[l[1]] = letters(w.word)
            end
          end
        end
      end
      if first then
        list[#list + 1] = { id = t[1] .. '.' .. slug(en), letters = count, spellings = spell,
          meanings = { en = first.en, es = first.es, fr = first.fr } }
      end
    end
    if #list > 0 then
      domains.domains[#domains.domains + 1] = { id = t[1], kind = 'generic', name = { en = t[2], es = t[3], fr = t[4] }, words = list }
    end
  end
end

-- What a letter's or a word's item writes, by language.
local letterItems, wordItems = {}, {}
do
  local packs = {}
  for _, l in ipairs(vocab.languages) do
    local lang = l[1]
    letterItems[lang], wordItems[lang] = {}, {}
    for _, p in ipairs(l.packs) do
      packs[p] = packs[p] or read(root .. '/assets/content/' .. p .. '.json')
      for _, it in ipairs(packs[p].items) do
        local g = { it.glyph }
        for _, f in pairs(type(it.forms) == 'table' and it.forms or {}) do g[#g + 1] = f end
        for _, f in ipairs(type(it.variants) == 'table' and it.variants or {}) do g[#g + 1] = f.glyph or f end
        letterItems[lang][it.id] = g
      end
    end
    for _, d in ipairs(domains.domains) do
      for _, w in ipairs(d.words) do
        local own = l.packs[1] == 'latin' and w.meanings[lang] or w.spellings[lang] and w.spellings[lang].text
        if own then wordItems[lang][w.id] = { own, w.spellings.ja and lang == 'ja' and w.spellings.ja.kana or nil, topic = d.id } end
      end
    end
  end
end
local english = {}
for _, d in ipairs(domains.domains) do for _, w in ipairs(d.words) do english[w.id] = w.meanings.en end end

---------------------------------------------------------------- the drawings
local function plain(t) return (t:lower():gsub('%-', ' '):gsub('^the ', '')) end
local function single(t) return #t > 3 and t:match('[^s]s$') and t:sub(1, -2) or t end
local tagOf, artTags = {}, {} -- any way to write a tag → the tag
local function know(t)
  artTags[t] = true
  tagOf[plain(t)] = t
  tagOf[single(plain(t))] = tagOf[single(plain(t))] or t
end
for _, p in ipairs(vocab.props) do know(p) end

local art, blob, spoilt, at = json.arr({}), {}, {}, 0
local kept = { 'id', 'role', 'kind', 'tags', 'spoils', 'mood', 'weight', 'anchor', 'corners', 'cut', 'size', 'minSize', 'maxSize',
  'rotate', 'mirror', 'overlap', 'bleed', 'colour', 'inks', 'country', 'licence', 'source' }
local defaults = { role = 'main', kind = 'main', mood = json.arr(vocab.moods), anchor = 'any', minSize = 0.08, maxSize = 0.40,
  colour = 'ink', mirror = false, weight = 0.12, rotate = 8, overlap = true, bleed = false, spoils = json.arr({}),
  corners = json.arr({}), cut = json.arr({}), inks = json.arr({}) }
do
  local seen = {}
  for _, a in ipairs(read(opt.library .. '/art.json').art or die('art.json has no list "art"')) do
    local id = text(a.id) and a.id or '?'
    local ok, err = pcall(function()
      if id == '?' or seen[id] then error('no id, or one used twice', 0) end
      if type(a.tags) ~= 'table' or #a.tags == 0 then error('no tags', 0) end
      if not text(a.licence) then error('no licence', 0) end
      if not text(a.source) then error('no source', 0) end
      local s = slurp(opt.library .. '/' .. tostring(a.file)) or error('no file ' .. tostring(a.file), 0)
      local d = svg.read(s)
      if a.colour ~= 'full' and #d.layers > 1 and d.layers[1].colour ~= 0 then error('one ink, but its fills have colours', 0) end
      local packed = svg.pack(d)
      local e = { at = json.arr({ at, #packed }), box = json.arr(d.box) }
      for _, k in ipairs(kept) do
        if a[k] ~= nil and a[k] ~= null then e[k] = a[k] else e[k] = defaults[k] end
      end
      e.size = e.size or (e.minSize + e.maxSize) / 2
      if e.kind == 'flag' then e.rotate, e.mirror, e.overlap = math.min(5, e.rotate), false, false end
      seen[id] = true
      at = at + #packed
      blob[#blob + 1] = packed
      art[#art + 1] = e
      for _, t in ipairs(a.tags) do know(t) end
      for _, x in ipairs(e.spoils) do
        spoilt[x] = true
      end
    end)
    if not ok then leave('drawing ' .. id, err) end
  end
end
if #art == 0 then die('no drawing could be read from ' .. opt.library) end

-- words.json: the taught words a tag shows, as each script writes them.
local shows = {}
do
  local ok, w = pcall(json.read, opt.library .. '/words.json')
  if not ok then note('words.json cannot be read: answers are checked against "spoils" alone') end
  for tag, v in pairs(ok and w.tags or {}) do
    for _, id in ipairs(v.items or {}) do
      local script, word = id:match('^word%.([^.]+)%.(.+)$')
      if script and artTags[tag] then
        local k = script .. '/' .. table.concat(words(word), ' ')
        shows[k] = shows[k] or {}
        table.insert(shows[k], tag)
      end
    end
  end
end

-- The library's tags for a writer's word.
local function resolve(t)
  local p = plain(t)
  local out = {}
  local hit = tagOf[p] or tagOf[single(p)]
  if hit then out[1] = hit end
  for _, x in ipairs(vocab.alias[p] or vocab.alias[single(p)] or {}) do
    if tagOf[plain(x)] and tagOf[plain(x)] ~= hit then out[#out + 1] = tagOf[plain(x)] end
  end
  return out
end

---------------------------------------------------------------- the sentences
local kinds, moods = set(vocab.kinds), set(vocab.moods)
local noteFonts = {}
for _, f in ipairs(vocab.notes) do for c in pairs(cmap(root .. '/' .. f)) do noteFonts[c] = true end end
local function lacks(fonts, ...)
  local miss = {}
  for _, s in ipairs { ... } do
    if type(s) == 'string' then
      for _, c in utf8.codes(s) do if c > 0x20 and not fonts[c] then miss[utf8.char(c)] = true end end
    end
  end
  local l = sorted(miss)
  return #l > 0 and table.concat(l, ' ') or nil
end

local countryNames = {}
for tag, by in pairs(vocab.countries) do if tagOf[plain(tag)] then countryNames[tag] = by end end

local big = set { 'food', 'travel_places', 'business', 'countries', 'chemistry', 'animals' }
local index = { schema = 1, languages = {} }

for _, l in ipairs(vocab.languages) do
  local lang = l[1]
  local source = slurp(opt.content .. '/' .. lang .. '.jsonl')
  if not source then note(lang .. '.jsonl is not there yet') goto next end
  local fonts = {}
  for _, f in ipairs(l.fonts) do for c in pairs(cmap(root .. '/' .. f)) do fonts[c] = true end end
  -- A page falls back on the note fonts for Latin letters and marks.
  if l.packs[1] ~= 'latin' then for c in pairs(noteFonts) do if c < 0x250 or c >= 0x2010 and c < 0x2040 then fonts[c] = true end end end
  local allFonts = setmetatable({}, { __index = function(_, c) return noteFonts[c] or fonts[c] end })
  local meanings = {}
  for _, g in ipairs(vocab.glosses) do if g ~= lang then meanings[#meanings + 1] = g end end
  local beta = not set(vocab.glosses)[lang]

  -- A sentence keeps its number for ever: the learner's "done" bits count on it.
  local order, number = {}, {}
  for id in (slurp(opt.ids .. '/' .. lang .. '.txt') or ''):gmatch('[^\n]+') do order[#order + 1] = id number[id] = #order - 1 end

  local function check(s)
    local function no(m) error(m, 0) end
    local dot = '\u{2022}'
    if not text(s.text) or not text(s.answer) then no('the text or the answer is empty') end
    local _, blanks = s.text:gsub('{}', '')
    if blanks ~= 1 then no(blanks .. ' blanks, not 1') end
    if type(s.topics) ~= 'table' or #s.topics == 0 then no('no topics') end
    for _, t in ipairs(s.topics) do if not topics[t] then no("the topic '" .. tostring(t) .. "' is not known") end end
    local il, it, num = tostring(s.id):match('^([%a-]+)%.([%w_]+)%.(%d+)$')
    if il ~= lang or it ~= s.topics[1] or not num then no('the id is not ' .. lang .. '.' .. s.topics[1] .. '.<number>') end
    if not kinds[s.kind] then no("the kind '" .. tostring(s.kind) .. "' is not known") end
    if not moods[s.mood] then no("the mood '" .. tostring(s.mood) .. "' is not known") end
    if math.type(s.level) ~= 'integer' or s.level < 1 or s.level > 5 then no('the level is not 1 to 5') end
    if s.blank ~= 'letter' and s.blank ~= 'word' then no("the blank is '" .. tostring(s.blank) .. "'") end
    if s.beta ~= beta then no('beta must be ' .. tostring(beta)) end
    if s.kind == 'fact' and not text(s.check) then no('a fact without check') end

    local a, b = s.text:find('{}', 1, true)
    local full, from, to = s.answer, a, b
    if s.blank == 'letter' then
      if letters(s.answer) ~= 1 and not (lang == 'ja' and letters(s.answer) == 2) then no('a letter blank with the answer ' .. s.answer) end
      full, from, to = whole(s.text, a, b, s.answer)
    end
    local hidden = not (s.blank == 'letter' and lang == 'ja') -- there a word's ends are not marked
    local title = s.title ~= null and s.title or nil
    if title and not text(title) then no('an empty title') end
    if hidden then
      if gives(lang, s.text:sub(1, from - 1) .. ' ' .. dot .. ' ' .. s.text:sub(to + 1), full) then no("the text gives '" .. full .. "' away") end
      if title and gives(lang, title, full) then no("the title gives '" .. full .. "' away") end
    end

    local function means(t, what)
      if type(t) ~= 'table' then no(what .. ' is missing') end
      local out = json.arr({})
      for i, g in ipairs(meanings) do
        if not text(t[g]) then no(what .. ' has no ' .. g) end
        out[i] = t[g]
      end
      return out
    end
    local gloss = means(s.gloss, 'the gloss')
    if type(s.words) ~= 'table' or #s.words < 2 or #s.words > 5 then no('2 to 5 context words are needed') end
    local ws, latinText = json.arr({}), { table.unpack(gloss) }
    local own = { s.text, s.answer, title }
    for i, w in ipairs(s.words) do
      if not text(w.text) then no('a context word without text') end
      local m = means(w, "the word '" .. w.text .. "'")
      if hidden and gives(lang, w.text, full) then no("the word '" .. w.text .. "' gives the answer away") end
      ws[i] = json.arr({ w.text, table.unpack(m) })
      own[#own + 1] = w.text
      for _, x in ipairs(m) do latinText[#latinText + 1] = x end
    end
    if type(s.related) ~= 'table' or not text(s.related.text) then no('no related sentence') end
    local rm = means(s.related, 'the related sentence')
    if hidden and gives(lang, s.related.text, full) then no("the related sentence gives '" .. full .. "' away") end
    own[#own + 1] = s.related.text
    for _, x in ipairs(rm) do latinText[#latinText + 1] = x end
    local reading = s.reading ~= null and s.reading or nil
    if l.reading and not text(reading) then note(s.id .. ': no reading') end

    -- A missing character would send the app to the network for a font.
    local miss = lacks(fonts, table.unpack(own))
    if miss then no('not in the fonts of the page: ' .. miss) end
    -- A gloss may quote the language it explains.
    miss = lacks(allFonts, table.unpack(latinText))
    if miss then no('not in the fonts of the notes: ' .. miss) end
    if reading and lacks(noteFonts, reading) and lacks(fonts, reading) then
      no('not in the fonts of the reading: ' .. (lacks(fonts, reading)))
    end

    -- The item, and what the answer means in English.
    local item, concept, asked = s.item ~= null and s.item or nil, {}, {}
    if item then
      local g = letterItems[lang][item]
      if g then
        local same = false
        for _, x in ipairs(g) do same = same or x == s.answer end
        if not same then no('the item ' .. item .. " is not written '" .. s.answer .. "'") end
      elseif wordItems[lang][item] then concept[english[item]] = true asked[item] = true
      else no("the item '" .. tostring(item) .. "' is not taught in this language") end
    end
    local bare = table.concat(words(full), ' ')
    for id, w in pairs(wordItems[lang]) do
      for _, x in ipairs(w) do
        if table.concat(words(x), ' ') == bare then
          concept[english[id]] = true
          asked[id] = true
          -- Topic words came after the sentences: the writers could not name them.
          if not item and s.blank == 'word' then
            for _, t in ipairs(s.topics) do if t == w.topic and (not s.found or id < s.found) then s.found = id end end
          end
        end
      end
    end
    if lang == 'en' then concept[full] = true end
    item = item or s.found

    -- The drawings: the writers' tags as the artist writes them.
    if type(s.draw) ~= 'table' or type(s.draw.tags) ~= 'table' or type(s.draw.avoid) ~= 'table' then no('no drawings named') end
    local avoid, tags = {}, json.arr({})
    for _, t in ipairs(s.draw.avoid) do
      for _, x in ipairs(resolve(t)) do avoid[x] = true end
      -- "tree-stump" also rules out "tree" when no stump is drawn.
      if #resolve(t) == 0 then for w in plain(t):gmatch('%w+') do for _, x in ipairs(resolve(w)) do avoid[x] = true end end end
    end
    for _, t in ipairs(s.draw.tags) do for _, x in ipairs(s.draw.avoid) do
      if t == x then no("'" .. t .. "' is both drawn and avoided") end
    end end
    local added = {}
    for name in pairs(concept) do
      local c = name:gsub('%s*%b()', ''):gsub('^to ', ''):lower()
      local hits = resolve(c)
      for t in pairs(artTags) do for w in plain(t):gmatch('%w+') do if single(w) == single(c) then hits[#hits + 1] = t end end end
      for _, x in ipairs(hits) do
        -- A letter's word may be drawn when its writer wants it: "br_ad" beside a loaf.
        if not avoid[x] then avoid[x] = true added[x] = true end
      end
    end
    for _, script in ipairs { l.track, (l.track:gsub('%-.*', '')) } do
      for _, t in ipairs(shows[script .. '/' .. bare] or {}) do
        if not avoid[t] then avoid[t] = true added[t] = true end
      end
    end
    -- Not only by tag: whatever a drawing `spoils` by its topic word.
    for id in pairs(asked) do if spoilt[id] then avoid[id] = true end end
    -- An untaught answer: its meaning is somewhere in the English gloss.
    if s.blank == 'word' and not next(concept) and s.gloss.en then
      local met = {}
      for _, w in ipairs(s.words) do for _, x in ipairs(words(w.en or '')) do met[single(x)] = true end end
      local wanted = {}
      for _, t in ipairs(s.draw.tags) do wanted[plain(t)] = true wanted[single(plain(t))] = true end
      for _, x in ipairs(words(s.gloss.en)) do
        x = single(x)
        if #x > 2 and not met[x] and not wanted[x] and tagOf[x] and not topics[tagOf[x]] and tagOf[x] ~= 'any' then
          avoid[tagOf[x]] = true
        end
      end
    end
    local seen = {}
    local function draws(t) if not avoid[t] and not seen[t] then seen[t] = true tags[#tags + 1] = t end end
    for _, t in ipairs(s.draw.tags) do
      local r = resolve(t)
      if r[1] and not avoid[r[1]] then draws(r[1]) end
    end
    for _, t in ipairs(s.draw.tags) do for _, x in ipairs(resolve(t)) do draws(x) end end
    -- A named country brings its flag; one that is asked for never does.
    for _, c in ipairs(sorted(countryNames)) do
      local name = countryNames[c][lang]
      if table.concat(words(name), ' ') == bare then avoid[c] = true
      elseif gives(lang, s.text, name) then draws(c) end
    end
    if next(added) then s.added = sorted(added) end

    return json.arr({ s.text, s.answer, s.blank == 'letter' and 1 or 0, item or null, s.kind, json.arr(s.topics), s.level, s.mood,
      title or null, reading or null, gloss, ws, json.arr({ s.related.text, table.unpack(rm) }), tags, json.arr(sorted(avoid)) })
  end

  local out, seen, count, total = {}, {}, {}, { letter = 0, item = 0, addedTags = 0, art = 0 }
  local main, levels, n = {}, { 0, 0, 0, 0, 0 }, 0
  for line in source:gmatch('[^\r\n]+') do
    n = n + 1
    local where = lang .. '.jsonl:' .. n
    local ok, s = pcall(json.decode, line)
    if not ok or type(s) ~= 'table' then leave(where, 'not a JSON object')
    else
      if text(s.id) then where = where .. ' ' .. s.id end
      if s.id and seen[s.id] then leave(where, 'the id is used twice')
      else
        seen[s.id or ''] = true
        local good, row = pcall(check, s)
        if not good then leave(where, tostring(row))
        else
          if not number[s.id] then order[#order + 1] = s.id number[s.id] = #order - 1 end
          table.insert(row, 1, s.id)
          table.insert(row, 1, number[s.id])
          out[#out + 1] = row
          for _, t in ipairs(s.topics) do count[t] = (count[t] or 0) + 1 end
          main[s.topics[1]] = (main[s.topics[1]] or 0) + 1
          levels[s.level] = levels[s.level] + 1
          if s.blank == 'letter' then total.letter = total.letter + 1 end
          if row[6] ~= null then total.item = total.item + 1 end
          if s.added then total.addedTags = total.addedTags + 1 end
          if #row[16] > 0 then total.art = total.art + 1 end
        end
      end
    end
  end
  table.sort(out, function(x, y) return x[1] < y[1] end)
  local pct = function(x) return #out == 0 and 0 or math.floor(100 * x / #out + 0.5) end
  amounts[#amounts + 1] = ('%-3s %4d of %4d sentences; levels 1-2 %d%%, 3 %d%%, 4-5 %d%%; letters %d%%; taught answers %d%%; with a drawing named %d%%; %d got a missing "avoid"')
    :format(lang, #out, n, pct(levels[1] + levels[2]), pct(levels[3]), pct(levels[4] + levels[5]), pct(total.letter), pct(total.item), pct(total.art), total.addedTags)
  if #out < 320 then note(('%s: %d of 320 sentences'):format(lang, #out)) end
  for _, t in ipairs(sorted(topics)) do
    local want = big[t] and 20 or 10
    if t ~= 'none' and (main[t] or 0) < want then note(('%s.%s: %d of %d sentences'):format(lang, t, main[t] or 0, want)) end
  end
  emit(opt.ids .. '/' .. lang .. '.txt', table.concat(order, '\n') .. '\n')
  if #out < 40 then note(lang .. ': under 40 sentences, so the language has no scribbles') goto next end
  index.languages[lang] = { track = l.track, beta = beta, sentences = #out, numbers = #order, topics = count }
  emit(opt.out .. '/' .. lang .. '.json', '{"schema":1,"lang":"' .. lang .. '","glosses":' .. compact(json.arr(meanings))
    .. ',\n"sentences":' .. rows(out) .. '}\n')
  ::next::
end

---------------------------------------------------------------- the templates
do
  local t = read(opt.out .. '/templates.json')
  local per, ids = {}, {}
  for _, x in ipairs(t.templates or {}) do
    if not text(x.id) or ids[x.id] then die('templates.json: no id, or one used twice: ' .. tostring(x.id)) end
    ids[x.id] = true
    for _, k in ipairs(x.kinds or {}) do
      if not kinds[k] then die('templates.json: ' .. x.id .. ": the kind '" .. tostring(k) .. "'") end
      per[k] = (per[k] or 0) + 1
    end
    for _, m in ipairs(x.moods or {}) do if not moods[m] then die('templates.json: ' .. x.id .. ": the mood '" .. tostring(m) .. "'") end end
  end
  if not ids.plain then die('templates.json: no template "plain"') end
  for _, k in ipairs(vocab.kinds) do if (per[k] or 0) < 3 then die('templates.json: fewer than 3 templates for ' .. k) end end
end

---------------------------------------------------------------- write
emit(opt.out .. '/art.bin', table.concat(blob))
emit(opt.out .. '/art.json', '{"schema":1,"grid":' .. svg.GRID .. ',"art":' .. rows(art) .. '}\n')
do
  local langs = {}
  for _, k in ipairs(sorted(index.languages)) do langs[#langs + 1] = json.encode(k):gsub('\n', '') .. ':' .. compact(index.languages[k]) end
  emit(opt.out .. '/index.json', '{"schema":1,"languages":{\n' .. table.concat(langs, ',\n') .. '\n}}\n')
end
json.order({ -- as tool/content/normalize.lua writes it
  'schema', 'pack', 'id', 'sharedId', 'kind', 'version', 'role', 'scriptId', 'script', 'lang', 'languages', 'direction',
  'name', 'nativeName', 'scriptName', 'scriptNativeName', 'sources', 'licenses', 'glyph', 'forms', 'names', 'meanings',
  'translit', 'translitSystems', 'sound', 'anchors', 'falseFriendOf', 'finalFormOf', 'counterpart', 'hanziLink', 'confusables',
  'order', 'strokeCount', 'strokeCounts', 'extended', 'examples', 'text', 'reading', 'vocalized', 'variants', 'verify',
  'notes', 'extra', 'tag', 'ownName', 'track', 'packs', 'writingSystem', 'ttsLocale', 'ttsFallbacks', 'explains',
  'items', 'teachingGroups', 'label', 'itemIds', 'domains', 'words', 'spellings', 'shortWords',
})
emit(opt.domains, json.encode(domains))

local stale = {}
for _, f in ipairs(files) do
  if slurp(f[1]) ~= f[2] then
    stale[#stale + 1] = f[1]
    if not opt.check then
      os.execute("mkdir -p '" .. f[1]:match('^(.*)/') .. "'")
      local h = assert(io.open(f[1], 'wb'))
      h:write(f[2])
      h:close()
    end
  end
end

---------------------------------------------------------------- report
print('drawings: ' .. #art)
for _, a in ipairs(amounts) do print(a) end
if #notes > 0 then print('\nworth a look (' .. #notes .. ')') for _, m in ipairs(notes) do print('  ' .. m) end end
if #left > 0 then print('\nWARNING, left out (' .. #left .. ')') for _, m in ipairs(left) do print('  ' .. m) end end
print(('\n%d files, %s'):format(#files, #stale == 0 and 'all up to date' or (opt.check and 'out of date:' or 'written:')))
for _, p in ipairs(stale) do print('  ' .. p) end
if opt.check and #stale > 0 or opt.strict and #left > 0 then os.exit(1) end
