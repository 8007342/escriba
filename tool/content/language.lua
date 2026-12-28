#!/usr/bin/env lua
-- language.lua: builds the languages that come in a file of their own.
--
--   lua tool/content/language.lua            check docs/research/languages/*.json
--                                            and write assets/content/lang/ and index.json
--   lua tool/content/language.lua --check    check only
--   lua tool/content/language.lua --new TAG  start docs/research/languages/TAG.json
--
-- The format is in docs/research/languages/FORMAT.md, the steps in README.md
-- next to it. Exit status: 0 ok, 1 a file is wrong (nothing is written), 2 usage.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. package.path
local json = require('json')
local lfs = require('lfs')
local arr = json.arr

local SRC, OUT, CONTENT = 'docs/research/languages', 'assets/content/lang', 'assets/content'
local TAGS = { 'en', 'es', 'fr', 'ja', 'ar', 'zh-Hans', 'zh-Hant', 'ru', 'he', 'hi', 'ko' }
local EXPLAINS = { 'en', 'es', 'fr' }
-- The pack whose letters a writing system shares its progress with.
local LETTERS_OF = { latn = 'latin', cyrl = 'cyrl-ru' }
-- What a vowel sign is shown and written on, by writing system.
local CARRIER = { telu = 'క', deva = 'क' }
-- Greek letters written like a Latin one: friend or false friend.
local LOOKALIKE = {
  ['ο'] = { 'o', true }, ['ι'] = { 'i', true }, ['κ'] = { 'k', true }, ['τ'] = { 't', true }, ['α'] = { 'a', true },
  ['ν'] = { 'v' }, ['ρ'] = { 'p' }, ['η'] = { 'n' }, ['υ'] = { 'u' }, ['χ'] = { 'x' }, ['ω'] = { 'w' }, ['γ'] = { 'y' },
}

if arg[1] == '--new' then
  local tag = arg[2]
  if not tag then io.stderr:write('usage: language.lua --new TAG\n') os.exit(2) end
  local path = SRC .. '/' .. tag .. '.json'
  if lfs.attributes(path) then io.stderr:write(path .. ' exists already\n') os.exit(1) end
  local names = {}
  for _, t in ipairs(TAGS) do names[t] = '' end
  json.order({ 'tag', 'ownName', 'track', 'writingSystem', 'script', 'direction', 'tts', 'names', 'letters', 'words', 'sources', 'unsure' })
  json.write(path, {
    tag = tag, ownName = '', track = 'latn-' .. tag, writingSystem = 'latn', script = 'Latn', direction = 'ltr',
    tts = { locale = tag, fallbacks = arr({}) }, names = names,
    letters = arr({ { lower = 'a', upper = 'A', name = '', sound = '', group = 'first', examples = arr({}) } }),
    words = arr({ { id = 'food.water', text = '' } }), sources = arr({ { name = '', url = '', license = '' } }), unsure = arr({}),
  })
  print('wrote ' .. path)
  os.exit(0)
end
local checkOnly = arg[1] == '--check'
if arg[1] and not checkOnly then io.stderr:write('usage: language.lua [--check | --new TAG]\n') os.exit(2) end

local problems = 0
local function bad(file, msg)
  problems = problems + 1
  io.stderr:write('error: ', file, ': ', msg, '\n')
end
local function list(v) return type(v) == 'table' and v or {} end
local function text(v) return type(v) == 'string' and v ~= '' and v or nil end

-- glyph -> item id of the packs letters are shared with, and the topic words.
local shared = {}
for ws, pack in pairs(LETTERS_OF) do
  shared[ws] = {}
  for _, it in ipairs(json.read(CONTENT .. '/' .. pack .. '.json').items) do shared[ws][it.glyph] = it.id end
end
local topic, world = {}, {}
for _, d in ipairs(json.read(CONTENT .. '/domains.json').domains) do
  for _, w in ipairs(d.words) do
    topic[w.id] = w
    if d.id == 'world' then world[#world + 1] = w.id end
  end
end

local function codes(s)
  local t = {}
  for _, c in utf8.codes(s) do t[#t + 1] = ('%04x'):format(c) end
  return 'u' .. table.concat(t, '_')
end
local function isMark(s)
  for _, c in utf8.codes(s) do
    if not (c >= 0x0300 and c <= 0x036F or c >= 0x0900 and c <= 0x0903 or c >= 0x093A and c <= 0x094F and c ~= 0x093D
      or c >= 0x0C00 and c <= 0x0C04 or c >= 0x0C3E and c <= 0x0C56) then return false end
  end
  return true
end

-- Splits text into letters (longest first); nil and the rest when one is unknown.
local function spell(s, glyphs, longest)
  local cs = {}
  for _, c in utf8.codes(s) do cs[#cs + 1] = utf8.char(c) end
  local out, i = {}, 1
  while i <= #cs do
    local hit
    for n = math.min(longest, #cs - i + 1), 1, -1 do
      local g = table.concat(cs, '', i, i + n - 1)
      if glyphs[g] then hit = g i = i + n break end
    end
    if not hit then return nil, table.concat(cs, '', i) end
    out[#out + 1] = hit
  end
  return out
end

local built = {}
local files = {}
for name in lfs.dir(SRC) do
  if name:match('%.json$') then files[#files + 1] = name end
end
table.sort(files)
for _, name in ipairs(files) do
  local okRead, L = pcall(json.read, SRC .. '/' .. name)
  if not okRead then bad(name, tostring(L)) goto continue end
  local tag = text(L.tag)
  if not tag or tag .. '.json' ~= name then bad(name, 'tag does not match the file name') goto continue end
  for _, k in ipairs({ 'ownName', 'track', 'writingSystem', 'script', 'direction' }) do
    if not text(L[k]) then bad(name, k .. ' is missing') end
  end
  for _, t in ipairs(TAGS) do
    if not text(list(L.names)[t]) then bad(name, 'names.' .. t .. ' is missing') end
  end
  local ws = L.writingSystem
  local pool = shared[ws] or {}
  local soundOf, signs = {}, false
  local items, groups, groupAt, glyphs, idOf, longest = arr({}), arr({}), {}, {}, {}, 1
  for i, l in ipairs(list(L.letters)) do
    local g = text(l.lower) or text(l.glyph)
    if not g then bad(name, 'letters[' .. i .. '] has no lower or glyph') goto next end
    if idOf[g] then bad(name, 'letter ' .. g .. ' twice') goto next end
    idOf[g] = tag .. '.' .. codes(g)
    soundOf[g] = text(l.translit)
    signs = signs or l.kind == 'vowel_sign'
    for _, f in ipairs({ g, text(l.upper) or g }) do
      glyphs[f] = g
      longest = math.max(longest, utf8.len(f))
    end
    ::next::
  end
  for i, l in ipairs(list(L.letters)) do
    local g = text(l.lower) or text(l.glyph)
    if not g then goto next end
    local mark = isMark(g)
    if mark and not CARRIER[ws] then bad(name, 'no carrier for signs of ' .. ws) end
    local forms = text(l.lower) and { lower = g, upper = text(l.upper) } or (mark and { display = (CARRIER[ws] or '') .. g }) or nil
    local examples = arr({})
    for _, e in ipairs(list(l.examples)) do
      local parts, rest = spell(e.text, glyphs, longest)
      if not parts then bad(name, 'example ' .. e.text .. ': no letter for ' .. rest) end
      for _, t in ipairs(EXPLAINS) do
        if not text(list(e.meanings)[t]) then bad(name, 'example ' .. e.text .. ': no meaning in ' .. t) end
      end
      examples[#examples + 1] = { text = e.text, translit = text(e.translit), meanings = e.meanings }
    end
    local confusables = arr({})
    for _, c in ipairs(list(l.confusables)) do
      if idOf[c] and idOf[c] ~= idOf[g] then confusables[#confusables + 1] = idOf[c] end
    end
    local like = LOOKALIKE[g]
    -- Letters are named in their own script when they have a name there.
    local own = text(l.name) and ws ~= 'latn' and not l.name:match('^[%a%s%-\'()]+$') and l.name or nil
    items[#items + 1] = {
      id = idOf[g], stateId = pool[g], glyph = g, kind = text(l.kind) or 'letter', order = i, forms = forms,
      names = { [tag] = text(l.name) or g, romanized = text(l.translit) }, sound = text(l.sound), translit = text(l.translit),
      anchors = (l.like or like) and {
        sound = l.like, match = 'approx',
        relation = like and (like[2] and 'true_friend' or 'false_friend') or nil,
        shapeItem = like and 'latin.' .. like[1] or nil,
      } or nil,
      falseFriendOf = like and not like[2] and 'latin.' .. like[1] or nil,
      tts = { name = own, sound = not own and (mark and (CARRIER[ws] or '') .. g or g) or nil, ipa = text(l.sound) },
      confusables = confusables, examples = examples, notes = text(l.note) and arr({ l.note }) or nil,
      extended = false, verify = true,
    }
    local gr = text(l.group) or 'letters'
    if not groupAt[gr] then
      groups[#groups + 1] = { id = tag .. '.g.' .. gr:gsub('[^%w]+', '_'), label = gr, itemIds = arr({}) }
      groupAt[gr] = groups[#groups]
    end
    local ids = groupAt[gr].itemIds
    ids[#ids + 1] = idOf[g]
    ::next::
  end
  if #items < 10 then bad(name, 'fewer than ten letters') end

  local spellings, own, seen, n = {}, arr({}), {}, 0
  for i, w in ipairs(list(L.words)) do
    local where = 'words[' .. i .. '] ' .. tostring(w.text)
    if not text(w.text) then bad(name, where .. ': no text') goto next end
    if seen[w.text] then bad(name, where .. ': twice') goto next end
    seen[w.text] = true
    local parts, rest = spell(w.text, glyphs, longest)
    if not parts then bad(name, where .. ': no letter for ' .. rest) goto next end
    if #parts < 2 or #parts > 7 then bad(name, where .. ': ' .. #parts .. ' letters, 2 to 7 are asked') goto next end
    if ws ~= 'latn' and not text(w.translit) then
      -- An alphabet says it letter by letter; with vowel signs it must be given.
      local t = {}
      for k, g in ipairs(parts) do t[k] = soundOf[g] or '' end
      w.translit = table.concat(t)
      if signs or w.translit == '' then bad(name, where .. ': no translit') end
    end
    n = n + 1
    if text(w.id) then
      if not topic[w.id] then bad(name, where .. ': unknown word ' .. w.id) goto next end
      if spellings[w.id] then bad(name, where .. ': ' .. w.id .. ' twice') goto next end
      spellings[w.id] = { text = w.text, translit = text(w.translit) }
    else
      for _, t in ipairs(EXPLAINS) do
        if not text(list(w.meanings)[t]) then bad(name, where .. ': no meaning in ' .. t) end
      end
      own[#own + 1] = { text = w.text, translit = text(w.translit), meaning = w.meanings }
    end
    ::next::
  end
  if n < 30 then bad(name, 'fewer than thirty words') end
  local sources = arr({ { name = 'escriba, compiled from the sources below', path = SRC .. '/' .. name, license = 'GPL-3.0-only' } })
  for i, s in ipairs(list(L.sources)) do
    if not text(s.name) then bad(name, 'sources[' .. i .. '] has no name') end
    sources[#sources + 1] = { name = s.name, url = text(s.url), license = text(s.license) }
  end
  if #sources < 2 then bad(name, 'no source') end
  local tts = type(L.tts) == 'table' and L.tts ~= json.null and text(L.tts.locale) and L.tts or nil

  local missing = {}
  for _, id in ipairs(world) do
    if not spellings[id] then missing[#missing + 1] = id:match('%.(.*)') end
  end
  local sharing = 0
  for _, it in ipairs(items) do if it.stateId then sharing = sharing + 1 end end
  print(('%-4s %-12s %3d letters (%d shared), %3d words, %d unsure%s%s'):format(tag, L.ownName or '?', #items, sharing, n,
    #list(L.unsure), tts and '' or ', no voice', #missing > 0 and '; no ' .. table.concat(missing, ' ') or ''))
  built[#built + 1] = { tag = tag, data = {
    schema = 1,
    language = {
      tag = tag, ownName = L.ownName, track = L.track, packs = arr({ tag }), writingSystem = ws, direction = L.direction,
      names = L.names, explains = false, beta = L.beta ~= false,
      ttsLocale = tts and tts.locale or nil, ttsFallbacks = arr(tts and list(tts.fallbacks) or {}),
    },
    pack = {
      id = tag, version = 1, role = 'target', scriptId = L.track, script = L.script, lang = tag, direction = L.direction,
      name = L.names, nativeName = L.ownName, scriptName = L.names, scriptNativeName = L.ownName,
      sources = sources, licenses = arr({ 'GPL-3.0-only' }), ttsLocale = tts and tts.locale or nil,
    },
    items = items, teachingGroups = groups, spellings = spellings, ownWords = own,
  } }
  ::continue::
end
if problems > 0 then io.stderr:write(problems, ' problems, nothing written\n') os.exit(1) end
if checkOnly then os.exit(0) end

json.order({ 'schema', 'languages', 'language', 'pack', 'packs', 'items', 'teachingGroups', 'spellings', 'ownWords', 'id', 'kind', 'file', 'tag', 'glyph', 'text' })
lfs.mkdir(OUT)
local index = json.read(CONTENT .. '/index.json')
local packs = arr({})
for _, p in ipairs(index.packs) do if p.kind ~= 'language' then packs[#packs + 1] = p end end
for _, b in ipairs(built) do
  json.write(OUT .. '/' .. b.tag .. '.json', b.data)
  packs[#packs + 1] = { id = b.tag, kind = 'language', file = 'lang/' .. b.tag .. '.json' }
end
index.packs = packs
json.write(CONTENT .. '/index.json', index)
print(#built .. ' languages written; now: tool/fonts/subset.sh, then flutter test')
