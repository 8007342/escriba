#!/usr/bin/env lua
-- normalize.lua: convert the research content seed into content-pack schema v1.
--
--   lua tool/content/normalize.lua [--seed DIR] [--out DIR] [--check]
--
-- Defaults: --seed docs/research/content-seed, --out assets/content (both
-- relative to the repository root, which is found from this script's path).
-- --check validates without writing anything.
-- Exit status: 0 ok, 1 validation failed (every problem is printed as
-- "<file>: <field>: <message>"), 2 bad usage or unreadable input.

local script_dir = (arg[0]:match('^(.*)/[^/]*$') or '.')
package.path = script_dir .. '/?.lua;' .. package.path
local json = require('json')
local null, arr = json.null, json.arr

local repo = script_dir .. '/../..'
local seed_dir = repo .. '/docs/research/content-seed'
local out_dir = repo .. '/assets/content'
local check_only = false

do
  local i = 1
  while i <= #arg do
    local a = arg[i]
    if a == '--seed' then seed_dir = arg[i + 1]; i = i + 2
    elseif a == '--out' then out_dir = arg[i + 1]; i = i + 2
    elseif a == '--check' then check_only = true; i = i + 1
    elseif a == '-h' or a == '--help' then
      print('usage: lua tool/content/normalize.lua [--seed DIR] [--out DIR] [--check]')
      os.exit(0)
    else
      io.stderr:write('unknown argument: ' .. a .. '\n'); os.exit(2)
    end
    if not seed_dir or not out_dir then io.stderr:write('missing value for option\n') os.exit(2) end
  end
end

local SCHEMA = 1

---------------------------------------------------------------- diagnostics
local errors, warnings = {}, {}
local function err(file, field, msg) errors[#errors + 1] = string.format('%s: %s: %s', file, field, msg) end
local function warn(file, field, msg) warnings[#warnings + 1] = string.format('%s: %s: %s', file, field, msg) end

---------------------------------------------------------------- helpers
local function v(x) if x == null then return nil end return x end -- json null -> nil

local function slug(s)
  s = s:lower():gsub('%b()', ''):gsub('[’\'`]', '')
  s = s:gsub('[^%w]+', '_'):gsub('^_+', ''):gsub('_+$', '')
  return s
end

local function cp_id(ch) -- "人" -> "u4eba"; multi-code-point strings join with "_"
  local parts = {}
  for _, c in utf8.codes(ch) do parts[#parts + 1] = string.format('u%04x', c) end
  return table.concat(parts, '_')
end

local function first_token(s)
  if not s then return nil end
  return (s:match('^%s*([^%s/%(]+)'))
end

local function meanings(m)
  m = v(m)
  if not m then return nil end
  local out = {}
  for _, l in ipairs({ 'en', 'fr', 'es' }) do if v(m[l]) then out[l] = m[l] end end
  return out
end

local function compact(t) -- drop nil/empty-string fields recursively at top level only
  for k, x in pairs(t) do if x == '' then t[k] = nil end end
  return t
end

local function read_seed(name)
  local path = seed_dir .. '/' .. name
  local ok, data = pcall(json.read, path)
  if not ok then
    io.stderr:write('cannot read seed ' .. name .. ': ' .. tostring(data) .. '\n')
    os.exit(2)
  end
  return data, name
end

---------------------------------------------------------------- shared metadata
local SOURCES = {
  { name = 'escriba research content seed (original compilation)', path = 'docs/research/content-seed', license = 'GPL-3.0-only' },
  { name = 'Unicode Character Database 16.0 (code points and names)', url = 'https://www.unicode.org/ucd/', license = 'Unicode-3.0' },
}
local LICENSES = { 'GPL-3.0-only', 'Unicode-3.0' }

local function with_standards(extra)
  local s = {}
  for _, x in ipairs(SOURCES) do s[#s + 1] = x end
  for _, x in ipairs(extra or {}) do s[#s + 1] = { name = x } end
  return arr(s)
end

local function pack_meta(t)
  t.version = t.version or 1
  t.sources = with_standards(t.standards)
  t.standards = nil
  t.licenses = arr({ table.unpack(LICENSES) })
  return t
end

---------------------------------------------------------------- pack building
local packs = {}      -- ordered list of { file, data, pack, items, groups, pending }
local by_pack = {}    -- pack id -> pack record

local function new_pack(file, meta)
  local p = { file = file, meta = pack_meta(meta), items = {}, groups = {}, by_glyph = {}, pending = {} }
  packs[#packs + 1] = p
  by_pack[meta.id] = p
  return p
end

local function add_item(p, item)
  item.confusables = item.confusables or arr({})
  item.examples = item.examples or arr({})
  item.extended = item.extended or false
  item.verify = item.verify or false
  p.items[#p.items + 1] = item
  if item.glyph and not p.by_glyph[item.glyph] then p.by_glyph[item.glyph] = item end
  local up = item.forms and item.forms.upper
  if up and not p.by_glyph[up] then p.by_glyph[up] = item end
  return item
end

local function add_group(p, gid, label, ids)
  p.groups[#p.groups + 1] = { id = p.meta.id .. '.g.' .. gid, label = label, itemIds = arr(ids) }
end

-- Deferred references, resolved once every pack exists:
-- kind = 'confusable' | 'falseFriendOf' | 'shapeItem' | 'soundItem'; target = { pack, glyph }
local function defer(p, item, kind, target_pack, glyph, optional)
  p.pending[#p.pending + 1] = { item = item, kind = kind, pack = target_pack, glyph = glyph, optional = optional }
end

local function confusable_sets(p, sets, target_pack_of)
  for _, set in ipairs(sets) do
    for _, a in ipairs(set) do
      local ia = p.by_glyph[a]
      if ia then
        for _, b in ipairs(set) do
          if b ~= a and utf8.len(b) > 1 and not p.by_glyph[b] and not target_pack_of then
            warn(p.file, ia.id .. '.confusable', 'look-alike sequence ' .. b .. ' is not an item (kept as a note only)')
          elseif b ~= a then defer(p, ia, 'confusable', target_pack_of and target_pack_of(b) or p.meta.id, b, target_pack_of ~= nil) end
        end
      end
    end
  end
end

local function sorted_ids(p, glyphs, file, field)
  local ids = {}
  for _, g in ipairs(glyphs) do
    local it = p.by_glyph[g]
    if it then ids[#ids + 1] = it.id else err(file, field, 'unknown glyph ' .. g) end
  end
  return ids
end

local function chunk(list, n)
  local out, cur = {}, {}
  for _, x in ipairs(list) do
    cur[#cur + 1] = x
    if #cur == n then out[#out + 1] = cur; cur = {} end
  end
  if #cur > 0 then
    if #cur < 3 and #out > 0 then for _, x in ipairs(cur) do table.insert(out[#out], x) end
    else out[#out + 1] = cur end
  end
  return out
end

---------------------------------------------------------------- Latin
-- What the speech engine reads for a letter, per language: the letter's name
-- there, without a second name or a hint ("zee (US) / zed (UK)" -> "zee").
local function letter_name_cue(lang, name, lower, upper)
  if lang == 'fr' and lower == 'q' then return 'ku' end
  local s = name:gsub('%b()', ''):gsub('%s*/.*$', ''):gsub('%s+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
  -- English engines read a lone "a" as the article.
  if lang == 'en' and s == lower then return upper end
  return s
end

do
  local d, file = read_seed('latin.json')
  local p = new_pack(file, {
    id = 'latin', scriptId = 'latn', script = 'Latn', lang = 'mul', languages = arr({ 'en', 'fr', 'es' }),
    direction = 'ltr', role = 'reference',
    name = { en = 'Latin alphabet', fr = 'Alphabet latin', es = 'Alfabeto latino' },
    nativeName = 'Latin', scriptName = { en = 'Latin', fr = 'Latin', es = 'Latino' }, scriptNativeName = 'Latin',
  })
  for _, l in ipairs(d.letters) do
    local nm = v(l.name) or {}
    local base = l.extended and slug(v(nm.en) or v(nm.fr) or v(nm.es) or cp_id(l.lower)) or l.lower
    local names = {}
    for _, lang in ipairs({ 'en', 'fr', 'es' }) do if v(nm[lang]) then names[lang] = nm[lang] end end
    local ex = arr({})
    for _, lang in ipairs({ 'en', 'fr', 'es' }) do
      local e = v(l.example) and v(l.example[lang])
      if e then ex[#ex + 1] = { text = e.word, lang = lang, meanings = { en = e.meaning_en, fr = e.meaning_fr, es = e.meaning_es } } end
    end
    -- Base letters belong to every language of the pack, the others to the
    -- languages that write them.
    local cues = {}
    for _, lang in ipairs(v(l.languages) or d.meta.languages) do
      if not names[lang] then err(file, 'latin.' .. base .. '.name.' .. lang, 'missing name for a language that uses the letter')
      else cues[lang] = { name = letter_name_cue(lang, names[lang], l.lower, l.upper) } end
    end
    add_item(p, compact({
      id = 'latin.' .. base, kind = 'letter', glyph = l.lower,
      forms = { lower = l.lower, upper = l.upper }, names = names, translit = l.lower, ttsByLang = cues,
      order = l.order, extended = l.extended, languages = v(l.languages) and arr(l.languages) or nil,
      examples = ex, notes = v(l.note) and arr({ l.note }) or nil,
    }))
  end
  local cfo = d.child_formation_order
  for _, f in ipairs(cfo.families) do
    add_group(p, f.id, f.label, sorted_ids(p, f.members, file, 'child_formation_order.families[' .. f.id .. ']'))
  end
  local ext = {}
  for _, it in ipairs(p.items) do if it.extended then ext[#ext + 1] = it.id end end
  add_group(p, 'accented', 'Accented letters and ligatures (fr, es)', ext)
end

---------------------------------------------------------------- Cyrillic (Russian)
do
  local d, file = read_seed('cyrillic_ru.json')
  local p = new_pack(file, {
    id = 'cyrl-ru', scriptId = 'cyrl', script = 'Cyrl', lang = 'ru', direction = 'ltr', role = 'target',
    name = { en = 'Russian (Cyrillic)', fr = 'Russe (cyrillique)', es = 'Ruso (cirílico)' }, nativeName = 'Русский',
    scriptName = { en = 'Cyrillic', fr = 'Cyrillique', es = 'Cirílico' }, scriptNativeName = 'Кириллица',
    standards = { 'BGN/PCGN 1947 romanization', 'ISO 9:1995' },
  })
  local lower_of = {}
  for _, l in ipairs(d.letters) do
    lower_of[l.upper] = l.lower
    local ex = v(l.example)
    local it = add_item(p, compact({
      id = 'cyrl-ru.' .. slug(l.name.romanized), kind = (l.kind == 'sign') and 'sign' or 'letter',
      glyph = l.lower, forms = { lower = l.lower, upper = l.upper },
      names = { ru = l.name.ru, romanized = l.name.romanized },
      translit = l.translit.bgn_pcgn, translitSystems = { bgn_pcgn = l.translit.bgn_pcgn, iso9 = l.translit.iso9 },
      sound = l.sound_ipa, order = l.order,
      anchors = { sound = meanings(l.sound_anchor), relation = l.kind },
      examples = ex and arr({ { text = ex.ru, translit = ex.bgn_pcgn, meanings = meanings(ex.meaning) } }) or nil,
      notes = v(l.note) and arr({ l.note }) or nil,
      extra = { alphabetIndex = l.alphabet_index },
    }))
    local shape = v(l.latin_shape_anchor)
    if shape then
      defer(p, it, 'shapeItem', 'latin', shape, true)
      if l.false_friend then defer(p, it, 'falseFriendOf', 'latin', shape) end
    end
    local t = first_token(l.translit.bgn_pcgn)
    if t and t:match('^%a$') then defer(p, it, 'soundItem', 'latin', t, true) end
  end
  for i, s in ipairs(d.teaching_stages) do
    local g = {}
    for _, u in ipairs(s.letters_in_stage) do g[#g + 1] = lower_of[u] or u end
    add_group(p, 'stage' .. i, s.stage, sorted_ids(p, g, file, 'teaching_stages[' .. i .. ']'))
  end
end

---------------------------------------------------------------- Arabic
local ARABIC_IDS = {
  ['ا'] = 'alef', ['ب'] = 'beh', ['ت'] = 'teh', ['ث'] = 'theh', ['ج'] = 'jeem', ['ح'] = 'hah', ['خ'] = 'khah',
  ['د'] = 'dal', ['ذ'] = 'thal', ['ر'] = 'reh', ['ز'] = 'zain', ['س'] = 'seen', ['ش'] = 'sheen', ['ص'] = 'sad',
  ['ض'] = 'dad', ['ط'] = 'tah', ['ظ'] = 'zah', ['ع'] = 'ain', ['غ'] = 'ghain', ['ف'] = 'feh', ['ق'] = 'qaf',
  ['ك'] = 'kaf', ['ل'] = 'lam', ['م'] = 'meem', ['ن'] = 'noon', ['ه'] = 'heh', ['و'] = 'waw', ['ي'] = 'yeh',
}
local function arabic_forms(f)
  local out = {}
  for _, k in ipairs({ 'isolated', 'initial', 'medial', 'final' }) do
    local x = v(f[k])
    if x then out[k] = x.contextual end
  end
  return out
end
do
  local d, file = read_seed('arabic.json')
  local p = new_pack(file, {
    id = 'arab', scriptId = 'arab', script = 'Arab', lang = 'ar', direction = 'rtl', role = 'target',
    name = { en = 'Arabic', fr = 'Arabe', es = 'Árabe' }, nativeName = 'العربية',
    scriptName = { en = 'Arabic', fr = 'Arabe', es = 'Árabe' }, scriptNativeName = 'العربية',
    standards = { 'DIN 31635' },
  })
  local function build(l, id, kind)
    local ex = v(l.example)
    local la = v(l.latin_anchor) or {}
    local variants
    if v(l.seats) then
      variants = arr({})
      for _, s in ipairs(l.seats) do
        variants[#variants + 1] = compact({ glyph = s.char, label = s.name, forms = arabic_forms(s.forms), connectsLeft = s.connects_left, notes = v(s.note) and arr({ s.note }) or nil })
      end
    elseif v(l.variants) then
      variants = arr({})
      for _, s in ipairs(l.variants) do variants[#variants + 1] = { glyph = s.seq, forms = arabic_forms(s.forms) } end
    end
    local it = add_item(p, compact({
      id = 'arab.' .. id, kind = kind, glyph = l.char, forms = arabic_forms(l.forms),
      names = { ar = l.name.ar, romanized = l.name.romanized },
      translit = l.translit.simple, translitSystems = { simple = l.translit.simple, din31635 = l.translit.din31635 },
      sound = l.sound_ipa, order = l.order, extended = v(l.extended) or false,
      anchors = { sound = meanings(la), match = v(la.match) },
      examples = ex and arr({ { text = ex.ar, translit = ex.translit, vocalized = ex.vocalized, meanings = meanings(ex.meaning) } }) or nil,
      variants = variants, notes = v(l.note) and arr({ l.note }) or nil,
      extra = { connectsLeft = l.connects_left, dots = l.dots, shapeFamily = l.shape_family, alphabetIndex = v(l.alphabet_index) },
    }))
    local t = first_token(l.translit.simple)
    if t and t:match('^%a$') then defer(p, it, 'soundItem', 'latin', t, true) end
    return it
  end
  for _, l in ipairs(d.letters) do
    local id = ARABIC_IDS[l.char]
    if not id then err(file, 'letters[' .. tostring(l.order) .. '].char', 'no id for ' .. tostring(l.char)) id = cp_id(l.char) end
    build(l, id, 'letter')
  end
  for _, l in ipairs(d.extras) do
    if not v(l.id) then err(file, 'extras[].id', 'missing id for ' .. tostring(l.char)) else build(l, l.id:gsub('_', '-'), 'extra') end
  end
  local sets = {}
  for _, f in ipairs(d.shape_families) do if #f.members > 1 then sets[#sets + 1] = f.members end end
  confusable_sets(p, sets)
  -- teaching groups: shape families in order of first appearance in teaching_order
  local fam_of, seen, fam_list = {}, {}, {}
  for _, f in ipairs(d.shape_families) do for _, m in ipairs(f.members) do fam_of[m] = f end end
  for _, c in ipairs(d.teaching_order) do
    local f = fam_of[c]
    if not f then err(file, 'teaching_order', 'letter ' .. c .. ' has no shape family')
    elseif not seen[f.id] then seen[f.id] = true; fam_list[#fam_list + 1] = f end
  end
  -- merge single-letter families with their neighbour so groups hold 2-6 letters
  local merged, cur = {}, nil
  for _, f in ipairs(fam_list) do
    if cur and (#cur.members + #f.members <= 3 or #cur.members == 1) then
      cur.id = cur.id .. '-' .. f.id
      for _, m in ipairs(f.members) do cur.members[#cur.members + 1] = m end
    else
      cur = { id = f.id, members = { table.unpack(f.members) } }
      merged[#merged + 1] = cur
    end
  end
  for _, g in ipairs(merged) do
    add_group(p, g.id, 'Letters ' .. table.concat(g.members, ' '), sorted_ids(p, g.members, file, 'shape_families'))
  end
  local ext = {}
  for _, it in ipairs(p.items) do if it.extended then ext[#ext + 1] = it.id end end
  add_group(p, 'extras', 'Hamza, tāʾ marbūṭa, alif maqṣūra, lām-alif', ext)
end

---------------------------------------------------------------- Han (Simplified + Traditional)
do
  local d, file = read_seed('hanzi_starter.json')
  local function meta(id, script, lang, name, native)
    return {
      id = id, scriptId = id, script = script, lang = lang, direction = 'ltr', role = 'target',
      name = name, nativeName = native, scriptName = name, scriptNativeName = native,
      standards = { 'Hanyu Pinyin', 'HSK 1 vocabulary' },
    }
  end
  local hans = new_pack(file, meta('hans', 'Hans', 'zh-Hans', { en = 'Simplified Chinese', fr = 'Chinois simplifié', es = 'Chino simplificado' }, '简体中文'))
  local hant = new_pack(file, meta('hant', 'Hant', 'zh-Hant', { en = 'Traditional Chinese', fr = 'Chinois traditionnel', es = 'Chino tradicional' }, '繁體中文'))
  local n_strokes = #d.basic_strokes
  local core, other = { hans = {}, hant = {} }, { hans = {}, hant = {} }
  for _, s in ipairs(d.basic_strokes) do
    local sid = 'stroke-' .. s.code:lower()
    for _, p in ipairs({ hans, hant }) do
      local it = add_item(p, {
        id = p.meta.id .. '.' .. sid, sharedId = 'han.' .. sid, kind = 'stroke', glyph = s.char,
        names = { ['zh-Hans'] = s.name.zh_hans, ['zh-Hant'] = s.name.zh_hant, pinyin = s.name.pinyin, en = s.name.en },
        translit = s.name.pinyin, order = s.order, strokeCount = 1, extended = not s.core,
        extra = { strokeCode = s.code },
      })
      local bucket = s.core and core or other
      bucket[p.meta.id][#bucket[p.meta.id] + 1] = it.id
    end
  end
  local stages = { hans = {}, hant = {} }
  for _, c in ipairs(d.characters) do
    local m = meanings(c.meaning)
    local w = v(c.word)
    local function ex(script)
      if not w then return nil end
      return { text = w[script == 'Hans' and 'simplified' or 'traditional'], translit = w.pinyin, meanings = meanings(w.meaning), script = script }
    end
    local common = {
      kind = 'character', translit = c.pinyin, names = { pinyin = c.pinyin }, meanings = m,
      order = n_strokes + c.order, strokeCounts = { simplified = c.strokes.simplified, traditional = c.strokes.traditional },
      verify = v(c.verify) or false,
    }
    local function mk(p, glyph, extra_fields)
      local it = {}
      for k, x in pairs(common) do it[k] = x end
      for k, x in pairs(extra_fields) do it[k] = x end
      it.glyph = glyph
      it.forms = { simplified = c.simplified, traditional = c.traditional }
      return add_item(p, compact(it))
    end
    local radical = { kangxi = c.radical.kangxi, simplifiedForm = v(c.radical.simplified_form), note = v(c.radical.note) }
    local ids = {}
    if c.identical then
      local cid = cp_id(c.simplified)
      local examples = arr({ ex('Hans') })
      if w and w.simplified ~= w.traditional then examples[#examples + 1] = ex('Hant')
      elseif w then examples[1].script = nil end
      for _, p in ipairs({ hans, hant }) do
        local it = mk(p, c.simplified, {
          id = p.meta.id .. '.' .. cid, sharedId = 'han.' .. cid, strokeCount = c.strokes.simplified,
          examples = examples,
          extra = { radical = radical, strokeSequence = arr(c.stroke_sequence), stage = c.stage },
        })
        ids[p.meta.id] = it.id
      end
    else
      local s_id, t_id = 'hans.' .. cp_id(c.simplified), 'hant.' .. cp_id(c.traditional)
      mk(hans, c.simplified, {
        id = s_id, counterpart = t_id, strokeCount = c.strokes.simplified, examples = arr({ ex('Hans') }),
        extra = { radical = radical, strokeSequence = arr(c.stroke_sequence), stage = c.stage },
      })
      mk(hant, c.traditional, {
        id = t_id, counterpart = s_id, strokeCount = c.strokes.traditional, examples = arr({ ex('Hant') }),
        extra = { radical = radical, stage = c.stage },
      })
      ids.hans, ids.hant = s_id, t_id
    end
    for _, pid in ipairs({ 'hans', 'hant' }) do
      stages[pid][c.stage] = stages[pid][c.stage] or {}
      table.insert(stages[pid][c.stage], ids[pid])
    end
  end
  local stage_label = { '1–2 strokes', '3 strokes', '4 strokes', '5–6 strokes', '7+ strokes' }
  for _, p in ipairs({ hans, hant }) do
    local pid = p.meta.id
    add_group(p, 'strokes-core', 'Core basic strokes', core[pid])
    add_group(p, 'strokes-more', 'More basic strokes', other[pid])
    for st = 1, 5 do
      if stages[pid][st] then add_group(p, 'stage' .. st, 'Starter characters: ' .. stage_label[st], stages[pid][st]) end
    end
  end
end

---------------------------------------------------------------- Kana
local function kana_pack(seed, id, prefix, name, native)
  local d, file = read_seed(seed)
  local p = new_pack(file, {
    id = id, scriptId = 'jpan', script = (id == 'hira') and 'Hira' or 'Kana', lang = 'ja', direction = 'ltr', role = 'target',
    name = name, nativeName = native,
    scriptName = { en = 'Japanese', fr = 'Japonais', es = 'Japonés' }, scriptNativeName = '日本語',
    standards = { 'Modified Hepburn romanization' },
  })
  local rows, row_order, ext_groups = {}, {}, { dakuten = {}, small = {}, yoon = {} }
  for _, k in ipairs(d.kana_list) do
    if not v(k.id) then err(file, 'kana_list[' .. tostring(k.order) .. '].id', 'missing id') end
    local local_id = (v(k.id) or ''):gsub('^' .. prefix .. '_', ''):gsub('_', '-')
    local ex = v(k.example)
    local it = add_item(p, compact({
      id = id .. '.' .. local_id, kind = v(k.yoon) and 'yoon' or 'kana', glyph = k.char,
      names = { romaji = k.romaji }, translit = k.romaji,
      translitSystems = v(k.romaji_alt) and { hepburn = k.romaji, alt = k.romaji_alt } or nil,
      order = k.order, strokeCount = v(k.stroke_count), extended = k.extended,
      anchors = { sound = meanings(k.ref_sound) },
      examples = ex and arr({ { text = v(ex.kanji) or ex.kana, reading = ex.kana, translit = ex.romaji, meanings = meanings(ex.meaning) } }) or nil,
      verify = v(k.verify) or (ex and v(ex.verify)) or false,
      notes = v(k.note) and arr({ k.note }) or nil,
      extra = {
        row = v(k.row), base = v(k.base), diacritic = v(k.diacritic),
        components = v(k.components) and arr(k.components) or nil,
        strokeCountIsSum = v(k.stroke_count_is_sum), strokeCountVariant = v(k.stroke_count_variant),
      },
    }))
    if not k.extended then
      local r = v(k.row) or 'n'
      if not rows[r] then rows[r] = {}; row_order[#row_order + 1] = r end
      table.insert(rows[r], it.id)
    elseif v(k.yoon) then table.insert(ext_groups.yoon, it.id)
    elseif v(k.diacritic) then table.insert(ext_groups.dakuten, it.id)
    else table.insert(ext_groups.small, it.id) end
    for _, c in ipairs(v(k.confusable_with) or {}) do defer(p, it, 'confusable', id, c) end
  end
  for _, r in ipairs(row_order) do
    add_group(p, 'row-' .. r, (r == 'n') and 'ん / ン' or (r .. ' row'), rows[r])
  end
  add_group(p, 'dakuten', 'Dakuten and handakuten', ext_groups.dakuten)
  add_group(p, 'small', 'Small and special marks', ext_groups.small)
  add_group(p, 'yoon', 'Yōon (combined sounds)', ext_groups.yoon)
  return p, d, file
end

local hira, hira_d = kana_pack('hiragana.json', 'hira', 'hiragana', { en = 'Hiragana', fr = 'Hiragana', es = 'Hiragana' }, 'ひらがな')
local kana, kana_d = kana_pack('katakana.json', 'kana', 'katakana', { en = 'Katakana', fr = 'Katakana', es = 'Katakana' }, 'カタカナ')

---------------------------------------------------------------- Kanji
do
  local d, file = read_seed('kanji_starter.json')
  local hanzi = read_seed('hanzi_starter.json')
  local hz_simpl, hz_trad = {}, {}
  for _, c in ipairs(hanzi.characters) do hz_simpl[c.simplified] = c; hz_trad[c.traditional] = c end
  local p = new_pack(file, {
    id = 'jpan-kanji', scriptId = 'jpan', script = 'Jpan', lang = 'ja', direction = 'ltr', role = 'target',
    name = { en = 'Kanji (starter)', fr = 'Kanji (débutant)', es = 'Kanji (inicial)' }, nativeName = '漢字',
    scriptName = { en = 'Japanese', fr = 'Japonais', es = 'Japonés' }, scriptNativeName = '日本語',
    standards = { 'Modified Hepburn romanization', 'JLPT N5 (unofficial lists)' },
  })
  local ids = {}
  for _, k in ipairs(d.kanji_list) do
    if not v(k.kanji) then err(file, 'kanji_list[' .. tostring(k.order) .. '].kanji', 'missing glyph') goto continue end
    do
      local readings = { on = arr({}), kun = arr({}) }
      for _, kind in ipairs({ 'on', 'kun' }) do
        for _, r in ipairs(v(k.readings[kind]) or {}) do readings[kind][#readings[kind] + 1] = { kana = r.kana, romaji = r.romaji } end
      end
      local first = readings.kun[1] or readings.on[1]
      local ex = v(k.example)
      local link
      local c = hz_simpl[k.kanji]
      if c then link = (c.identical and 'han.' or 'hans.') .. cp_id(c.simplified)
      else
        c = hz_trad[k.kanji]
        if c then link = 'hant.' .. cp_id(c.traditional) end
      end
      local hl = v(k.hanzi_link) or {}
      local it = add_item(p, compact({
        id = 'jpan-kanji.' .. cp_id(k.kanji), kind = 'character', glyph = k.kanji,
        names = { kana = first and (first.kana:gsub('%.', '')) or nil, romaji = first and (first.romaji:gsub('[()]', '')) or nil },
        meanings = meanings(k.meaning), translit = first and (first.romaji:gsub('[()]', '')) or nil,
        order = k.order, strokeCount = k.stroke_count, hanziLink = link,
        examples = ex and arr({ { text = ex.kanji, reading = ex.kana, translit = ex.romaji, meanings = meanings(ex.meaning) } }) or nil,
        extra = {
          readings = readings, jlpt = v(k.jlpt),
          hanzi = { simplified = v(hl.simplified), traditional = v(hl.traditional), shinjitaiDiffers = v(hl.shinjitai_differs), note = v(hl.note) },
        },
      }))
      ids[#ids + 1] = it.id
    end
    ::continue::
  end
  for i, g in ipairs(chunk(ids, 10)) do add_group(p, 'set' .. i, 'Starter kanji ' .. i, g) end
end

-- kana confusables (within and across scripts, incl. kanji look-alikes)
do
  local function pack_of(ch)
    local cp = utf8.codepoint(ch)
    if cp >= 0x3040 and cp <= 0x309F then return 'hira' end
    if cp >= 0x30A0 and cp <= 0x30FF then return 'kana' end
    return 'jpan-kanji'
  end
  for _, pair in ipairs({ { hira, hira_d }, { kana, kana_d } }) do
    local p, d = pair[1], pair[2]
    local sets = {}
    for _, s in ipairs(d.confusables.within_script or {}) do sets[#sets + 1] = s.set end
    confusable_sets(p, sets)
    sets = {}
    for _, s in ipairs(d.confusables.cross_script or {}) do sets[#sets + 1] = s.set end
    confusable_sets(p, sets, pack_of)
  end
end

---------------------------------------------------------------- Hebrew
do
  local d, file = read_seed('hebrew.json')
  local p = new_pack(file, {
    id = 'hebr', scriptId = 'hebr', script = 'Hebr', lang = 'he', direction = 'rtl', role = 'target',
    name = { en = 'Hebrew', fr = 'Hébreu', es = 'Hebreo' }, nativeName = 'עברית',
    scriptName = { en = 'Hebrew', fr = 'Hébreu', es = 'Hebreo' }, scriptNativeName = 'עברית',
    standards = { 'Academy of the Hebrew Language 2006 simplified romanization', 'SBL academic transliteration' },
  })
  local base_of = {}
  for _, l in ipairs(d.letters) do base_of[l.char] = l end
  local function build(l, kind)
    local base = (kind == 'final') and base_of[l.final_form_of] or l
    if kind == 'final' and not base then err(file, 'final_forms[].final_form_of', 'unknown base letter ' .. tostring(l.final_form_of)) base = l end
    if not v(l.unicode_name) then err(file, 'unicode_name', 'missing for ' .. tostring(l.char)) end
    local ex = v(l.example)
    local la = v(base.latin_anchor) or {}
    local tr = v(base.translit) or {}
    local variants
    if v(l.variants) then
      variants = arr({})
      for _, x in ipairs(l.variants) do variants[#variants + 1] = { glyph = x.char, label = x.label, translit = x.translit, sound = x.sound_ipa } end
    end
    local cursive = v(l.cursive) or {}
    local it = add_item(p, compact({
      id = 'hebr.' .. slug((v(l.unicode_name) or cp_id(l.char)):gsub('^HEBREW LETTER ', '')),
      kind = kind, glyph = l.char, names = { he = l.name.he, romanized = l.name.romanized },
      translit = tr.academy_2006, translitSystems = { academy_2006 = tr.academy_2006, scholarly = tr.scholarly },
      sound = v(base.sound_ipa), order = l.order, extended = v(l.extended) or false,
      anchors = { sound = meanings(la), match = v(la.match) },
      examples = ex and arr({ { text = ex.he, translit = ex.translit, vocalized = v(ex.vocalized), meanings = meanings(ex.meaning) } }) or nil,
      variants = variants, verify = v(cursive.verify) or (ex and v(ex.verify)) or false,
      notes = v(l.note) and arr({ l.note }) or nil,
      extra = { cursive = v(cursive.note), alphabetIndex = v(l.alphabet_index) },
    }))
    if kind == 'final' then defer(p, it, 'finalFormOf', 'hebr', l.final_form_of) end
    local t = first_token(tr.academy_2006)
    if t and t:match('^%a$') then defer(p, it, 'soundItem', 'latin', t, true) end
  end
  for _, l in ipairs(d.letters) do build(l, 'letter') end
  for _, l in ipairs(d.final_forms) do build(l, 'final') end
  local sets = {}
  for _, g in ipairs(d.confusable_groups) do sets[#sets + 1] = g.letters end
  confusable_sets(p, sets)
  -- groups of about five from teaching_order; a final form stays with its base letter
  local groups, cur = {}, {}
  for i, c in ipairs(d.teaching_order) do
    cur[#cur + 1] = c
    local nxt = d.teaching_order[i + 1]
    local next_is_final = nxt and base_of[nxt] == nil
    if #cur >= 5 and not next_is_final then groups[#groups + 1] = cur; cur = {} end
  end
  if #cur > 0 then
    if #cur < 3 and #groups > 0 then
      for _, c in ipairs(cur) do table.insert(groups[#groups], c) end
    else groups[#groups + 1] = cur end
  end
  for i, g in ipairs(groups) do add_group(p, 'set' .. i, table.concat(g, ' '), sorted_ids(p, g, file, 'teaching_order')) end
end

---------------------------------------------------------------- Devanagari (Hindi)
do
  local d, file = read_seed('devanagari_hi.json')
  local p = new_pack(file, {
    id = 'deva-hi', scriptId = 'deva', script = 'Deva', lang = 'hi', direction = 'ltr', role = 'target',
    name = { en = 'Hindi (Devanagari)', fr = 'Hindi (devanagari)', es = 'Hindi (devanagari)' }, nativeName = 'हिन्दी',
    scriptName = { en = 'Devanagari', fr = 'Devanagari', es = 'Devanagari' }, scriptNativeName = 'देवनागरी',
    standards = { 'IAST' },
  })
  local function build(l, id, kind, forms, extra)
    local ex = v(l.example)
    local la = v(l.latin_anchor) or {}
    extra = extra or {}
    extra.iast = l.iast
    add_item(p, compact({
      id = 'deva-hi.' .. id, kind = kind, glyph = l.char, forms = forms,
      names = { iast = l.iast, romanized = l.hindi_rom }, translit = l.hindi_rom,
      translitSystems = { iast = l.iast, hindi_rom = l.hindi_rom },
      sound = v(l.sound_ipa), order = l.order, extended = v(l.extended) or false,
      anchors = next(la) and { sound = meanings(la), match = v(la.match) } or nil,
      examples = ex and arr({ { text = ex.hi, translit = ex.romanized, meanings = meanings(ex.meaning) } }) or nil,
      notes = v(l.note) and arr({ l.note }) or nil, verify = v(l.verify) or false, extra = extra,
    }))
  end
  local function uname(l, prefix)
    if not v(l.unicode_name) then err(file, 'unicode_name', 'missing for ' .. tostring(l.char)) return cp_id(l.char) end
    return slug((l.unicode_name:gsub('^' .. prefix, '')))
  end
  for _, l in ipairs(d.vowels) do
    local m = v(l.matra)
    build(l, uname(l, 'DEVANAGARI LETTER '), 'vowel',
      { independent = l.char, matra = m and m.char or nil, withKa = m and m.with_ka or nil })
  end
  for _, l in ipairs(d.consonants) do
    build(l, uname(l, 'DEVANAGARI LETTER '), 'consonant', { full = l.char, half = v(l.half_form) },
      { varga = v(l.varga), shapeGroup = v(l.shape_group), alphabetIndex = v(l.alphabet_index) })
  end
  for _, l in ipairs(d.extras) do
    if not v(l.id) then err(file, 'extras[].id', 'missing id for ' .. tostring(l.char)) end
    build(l, (v(l.id) or ''):gsub('_', '-'), 'extra', v(l.display) and { display = l.display } or nil)
  end
  for _, l in ipairs(d.conjuncts) do
    build(l, 'conj-' .. slug((l.hindi_rom:gsub('[()]', ' '))):gsub('_', '-'), 'conjunct', nil, { components = arr(l.components) })
  end
  local sets = {}
  for _, g in ipairs(d.confusables) do sets[#sets + 1] = g.letters end
  confusable_sets(p, sets)
  local vowels = {}
  for _, it in ipairs(p.items) do if it.kind == 'vowel' then vowels[#vowels + 1] = it.id end end
  add_group(p, 'vowels', 'Vowels (svar)', vowels)
  for i, g in ipairs(chunk(d.teaching_order, 6)) do
    add_group(p, 'consonants' .. i, 'Consonants: ' .. table.concat(g, ' '), sorted_ids(p, g, file, 'teaching_order'))
  end
  local ex, cj = {}, {}
  for _, it in ipairs(p.items) do
    if it.kind == 'extra' then ex[#ex + 1] = it.id elseif it.kind == 'conjunct' then cj[#cj + 1] = it.id end
  end
  add_group(p, 'marks', 'Signs and nukta letters', ex)
  add_group(p, 'conjuncts', 'Common conjuncts', cj)
end

---------------------------------------------------------------- Hangul (Korean)
do
  local d, file = read_seed('hangul_ko.json')
  local p = new_pack(file, {
    id = 'hang-ko', scriptId = 'hang', script = 'Hang', lang = 'ko', direction = 'ltr', role = 'target',
    name = { en = 'Korean (Hangul)', fr = 'Coréen (hangeul)', es = 'Coreano (hangul)' }, nativeName = '한국어',
    scriptName = { en = 'Hangul', fr = 'Hangeul', es = 'Hangul' }, scriptNativeName = '한글',
    standards = { 'Revised Romanization of Korean (2000)' },
  })
  local id_of = {}
  local function example(ex)
    ex = v(ex)
    return ex and arr({ { text = ex.ko, translit = ex.rr, meanings = meanings(ex.meaning) } }) or nil
  end
  local function jamo(l, kind, translit, systems, extra)
    local la = v(l.latin_anchor) or {}
    local it = add_item(p, compact({
      id = 'hang-ko.' .. slug(l.name.romanized ~= '' and (kind == 'vowel' and l.rr or l.name.romanized) or cp_id(l.char)),
      kind = kind, glyph = l.char, names = { ko = l.name.ko, romanized = l.name.romanized },
      translit = translit, translitSystems = systems, sound = v(l.sound_ipa), order = l.order,
      strokeCount = l.stroke_count,
      anchors = { sound = meanings(la), match = v(la.match) },
      examples = example(l.example), verify = v(l.verify) or false,
      notes = v(l.note) and arr({ l.note }) or nil, extra = extra,
    }))
    id_of[l.char] = it.id
    if v(l.latin_sound) then defer(p, it, 'soundItem', 'latin', l.latin_sound, true) end
    for _, c in ipairs(v(l.confusable_with) or {}) do defer(p, it, 'confusable', 'hang-ko', c) end
    return it
  end
  for _, c in ipairs(d.consonants) do
    local fin = v(c.rr.final)
    local tr = (c.rr.initial == '' and '–' or c.rr.initial) .. ((fin and fin ~= c.rr.initial) and (' / ' .. fin) or '')
    local it = jamo(c, 'consonant', tr, { rr_initial = c.rr.initial, rr_final = fin },
      { alphabetIndex = c.alphabet_index, consonantKind = c.kind, stage = c.stage })
    if c.char == 'ㅇ' then -- looks like Latin o, but is silent / ng
      it.anchors.relation = 'false_friend'
      defer(p, it, 'shapeItem', 'latin', 'o', true)
      defer(p, it, 'falseFriendOf', 'latin', 'o')
    end
  end
  for _, c in ipairs(d.vowels) do
    jamo(c, 'vowel', c.rr, nil, {
      alphabetIndex = c.alphabet_index, layout = c.layout, stage = c.stage,
      components = v(c.components) and arr(c.components) or nil,
    })
  end
  for _, s in ipairs(d.syllables) do
    local j = s.jamo
    local it = add_item(p, compact({
      id = 'hang-ko.' .. cp_id(s.char), kind = 'syllable', glyph = s.char,
      names = { ko = s.char, romanized = s.rr }, translit = s.rr, order = s.order, strokeCount = s.stroke_count,
      examples = example(s.example), verify = false,
      extra = { layout = s.layout, stage = s.stage,
        jamo = { initial = j.initial, medial = j.medial, final = v(j.final) } },
    }))
    id_of[s.char] = it.id
    for _, c in ipairs(s.confusable_with) do defer(p, it, 'confusable', 'hang-ko', c) end
    for _, x in ipairs({ j.initial, j.medial, v(j.final) }) do
      if x and not id_of[x] then err(file, it.id .. '.jamo', 'unknown jamo ' .. x) end
    end
  end
  for _, g in ipairs(d.teaching_order) do
    local ids = {}
    for _, c in ipairs(g.items) do
      if id_of[c] then ids[#ids + 1] = id_of[c] else err(file, 'teaching_order.' .. g.id, 'unknown glyph ' .. c) end
    end
    if g.kind == 'syllables' then
      local parts = chunk(ids, 6)
      for i, part in ipairs(parts) do
        local glyphs = {}
        for _, id in ipairs(part) do for ch, x in pairs(id_of) do if x == id then glyphs[#glyphs + 1] = ch end end end
        table.sort(glyphs, function(a, b) return p.by_glyph[a].order < p.by_glyph[b].order end)
        add_group(p, g.id .. (#parts > 1 and ('-' .. i) or ''), 'Syllable blocks: ' .. table.concat(glyphs, ' '), part)
      end
    else
      add_group(p, g.id, g.label.en .. ': ' .. table.concat(g.items, ' '), ids)
    end
  end
end

---------------------------------------------------------------- reference resolution
local all_ids, shared_ids = {}, {}
for _, p in ipairs(packs) do
  for i, it in ipairs(p.items) do
    local where = string.format('items[%d].id', i)
    if type(it.id) ~= 'string' or it.id == '' or it.id:match('%.$') then
      err(p.file, where, 'missing id (glyph ' .. tostring(it.glyph) .. ')')
    elseif all_ids[it.id] then
      err(p.file, where, 'duplicate id ' .. it.id .. ' (first in ' .. all_ids[it.id] .. ')')
    else
      all_ids[it.id] = p.file
    end
    if it.sharedId then shared_ids[it.sharedId] = true end
  end
end

for _, p in ipairs(packs) do
  for _, r in ipairs(p.pending) do
    local tp = by_pack[r.pack]
    local target = tp and tp.by_glyph[r.glyph]
    local field = r.item.id .. '.' .. r.kind
    if not target then
      if r.optional then warn(p.file, field, 'no item for ' .. r.glyph .. ' in pack ' .. r.pack .. ' (dropped)')
      else err(p.file, field, 'unknown reference ' .. r.glyph .. ' in pack ' .. r.pack) end
    else
      local tid = target.sharedId or target.id
      if r.kind == 'confusable' then
        local dup = false
        for _, c in ipairs(r.item.confusables) do if c == tid then dup = true end end
        if not dup and tid ~= r.item.id then table.insert(r.item.confusables, tid) end
      elseif r.kind == 'falseFriendOf' or r.kind == 'finalFormOf' then
        r.item[r.kind] = tid
      else
        r.item.anchors = r.item.anchors or {}
        r.item.anchors[r.kind] = tid
      end
    end
  end
end

---------------------------------------------------------------- validation
local function known(id) return all_ids[id] ~= nil or shared_ids[id] == true end

for _, p in ipairs(packs) do
  local f, m = p.file, p.meta
  for _, k in ipairs({ 'id', 'script', 'scriptId', 'lang', 'direction' }) do
    if type(m[k]) ~= 'string' or m[k] == '' then err(f, 'pack.' .. k, 'missing') end
  end
  if m.direction ~= 'ltr' and m.direction ~= 'rtl' then err(f, 'pack.direction', 'must be ltr or rtl') end
  if #m.licenses == 0 then err(f, 'pack.licenses', 'at least one licence required') end
  if #m.sources == 0 then err(f, 'pack.sources', 'at least one source required') end
  local in_pack = {}
  for i, it in ipairs(p.items) do
    local where = string.format('items[%d] (%s)', i, tostring(it.id))
    in_pack[it.id] = true
    if type(it.glyph) ~= 'string' or it.glyph == '' then err(f, where .. '.glyph', 'missing') end
    if math.type(it.order) ~= 'integer' then err(f, where .. '.order', 'missing or not an integer') end
    if type(it.names) ~= 'table' or next(it.names) == nil then err(f, where .. '.names', 'missing') end
    if it.id and not it.id:find('^' .. m.id:gsub('%-', '%%-') .. '%.') then err(f, where .. '.id', 'must start with "' .. m.id .. '."') end
    for j, c in ipairs(it.confusables) do
      if not known(c) then err(f, where .. '.confusables[' .. j .. ']', 'unknown item ' .. tostring(c)) end
    end
    for _, k in ipairs({ 'falseFriendOf', 'hanziLink', 'counterpart', 'finalFormOf' }) do
      if it[k] and not known(it[k]) then err(f, where .. '.' .. k, 'unknown item ' .. tostring(it[k])) end
    end
    if it.anchors then
      for _, k in ipairs({ 'shapeItem', 'soundItem' }) do
        if it.anchors[k] and not known(it.anchors[k]) then err(f, where .. '.anchors.' .. k, 'unknown item ' .. it.anchors[k]) end
      end
    end
    if #it.examples == 0 and m.role == 'target' and it.kind ~= 'stroke' then
      warn(f, where .. '.examples', 'no example')
    end
    for j, e in ipairs(it.examples) do
      if type(e.text) ~= 'string' or e.text == '' then err(f, where .. '.examples[' .. j .. '].text', 'missing') end
    end
  end
  local seen_g = {}
  for i, g in ipairs(p.groups) do
    local where = string.format('teachingGroups[%d] (%s)', i, g.id)
    if seen_g[g.id] then err(f, where .. '.id', 'duplicate group id') end
    seen_g[g.id] = true
    if #g.itemIds == 0 then err(f, where .. '.itemIds', 'empty group') end
    for _, id in ipairs(g.itemIds) do
      if not in_pack[id] then err(f, where .. '.itemIds', 'unknown item ' .. tostring(id)) end
    end
  end
end

-- shared Han items must be identical in both packs (apart from id)
do
  local first = {}
  for _, pid in ipairs({ 'hans', 'hant' }) do
    for _, it in ipairs(by_pack[pid].items) do
      if it.sharedId then
        local copy = {}
        for k, x in pairs(it) do if k ~= 'id' then copy[k] = x end end
        local enc = json.encode(copy)
        if first[it.sharedId] and first[it.sharedId] ~= enc then err('hanzi_starter.json', it.sharedId, 'shared item differs between hans and hant') end
        first[it.sharedId] = enc
      end
    end
  end
end

---------------------------------------------------------------- domains pack
local domains_out
do
  local d, file = read_seed('domains.json')
  local out = {
    schema = SCHEMA,
    pack = pack_meta({
      id = 'domains', kind = 'domains', lang = 'mul', languages = arr(d.meta.languages),
      name = { en = 'Interest domains', fr = "Domaines d'intérêt", es = 'Temas de interés' },
    }),
    domains = arr({}),
    shortWords = {},
  }
  local seen = {}
  for i, dm in ipairs(d.domains) do
    if not v(dm.id) then err(file, 'domains[' .. i .. '].id', 'missing') end
    if seen[dm.id] then err(file, 'domains[' .. i .. '].id', 'duplicate id ' .. dm.id) end
    seen[dm.id] = true
    local words = arr({})
    for j, w in ipairs(dm.words) do
      local where = string.format('domains[%d].words[%d]', i, j)
      if not v(w.id) then err(file, where .. '.id', 'missing')
      elseif seen[w.id] then err(file, where .. '.id', 'duplicate id ' .. w.id) end
      seen[w.id or ''] = true
      local sp = {}
      for k, x in pairs(w) do
        if type(x) == 'table' and k ~= 'letters' then sp[k] = x end
      end
      words[#words + 1] = { id = w.id, meanings = { en = w.en, fr = w.fr, es = w.es }, spellings = sp, letters = w.letters }
    end
    out.domains[#out.domains + 1] = { id = dm.id, kind = dm.kind, name = meanings(dm.name), words = words }
  end
  for k, list in pairs(d.short_words) do out.shortWords[k] = list end
  domains_out = out
end

---------------------------------------------------------------- languages and tracks
local languages_out
do
  local d, file = read_seed('languages.json')
  local ALLOWED = { latn = true, cyrl = true, arab = true, hani = true, jpan = true, hebr = true, deva = true, hang = true }
  local list = arr({})
  local tags, tracks = {}, {}
  for i, l in ipairs(d.languages) do if v(l.tag) then tags[l.tag] = i end end
  local seen = {}
  for i, l in ipairs(d.languages) do
    local where = string.format('languages[%d] (%s)', i, tostring(v(l.tag)))
    if not v(l.tag) then err(file, where .. '.tag', 'missing')
    elseif seen[l.tag] then err(file, where .. '.tag', 'duplicate tag ' .. l.tag) end
    seen[v(l.tag) or ''] = true
    if not v(l.ownName) or l.ownName == '' then err(file, where .. '.ownName', 'missing') end
    if not v(l.track) or l.track == '' then err(file, where .. '.track', 'missing track')
    elseif tracks[l.track] then err(file, where .. '.track', 'duplicate track ' .. l.track) end
    tracks[v(l.track) or ''] = true
    if not ALLOWED[v(l.writingSystem) or ''] then err(file, where .. '.writingSystem', 'unknown writing system ' .. tostring(l.writingSystem)) end
    if not v(l.ttsLocale) then err(file, where .. '.ttsLocale', 'missing') end
    if #(v(l.packs) or {}) == 0 then err(file, where .. '.packs', 'at least one pack required') end
    for j, pid in ipairs(v(l.packs) or {}) do
      local p = by_pack[pid]
      if not p then err(file, where .. '.packs[' .. j .. ']', 'unknown pack ' .. tostring(pid))
      elseif p.meta.direction ~= l.direction then err(file, where .. '.direction', 'differs from pack ' .. pid) end
    end
    for tag in pairs(tags) do
      if not v((v(l.names) or {})[tag]) then err(file, where .. '.names.' .. tag, 'missing name') end
    end
    list[#list + 1] = {
      tag = l.tag, ownName = l.ownName, track = l.track, packs = arr(v(l.packs) or {}), writingSystem = l.writingSystem,
      direction = l.direction, ttsLocale = l.ttsLocale, ttsFallbacks = arr(v(l.ttsFallbacks) or {}),
      explains = v(l.explains) or false, names = l.names,
    }
  end
  languages_out = { schema = SCHEMA, sources = arr(d.meta.sources), licenses = arr({ 'Unicode-3.0' }), languages = list }

  -- A Latin track practises the topic words as its language spells them. The
  -- app takes a word when it is one word of 2 to 7 letters of the track (see
  -- latinWord in lib/app/adapters.dart); a track needs enough of them.
  local MIN_WORDS = 180
  local letters_of = {}
  for _, it in ipairs(by_pack.latin.items) do
    for lang in pairs(it.ttsByLang) do
      letters_of[lang] = letters_of[lang] or {}
      letters_of[lang][it.glyph] = true
    end
  end
  for _, l in ipairs(list) do
    if l.writingSystem == 'latn' then
      local n, have = 0, {}
      for _, dm in ipairs(domains_out.domains) do
        for _, w in ipairs(dm.words) do
          local t = (v(w.meanings[l.tag]) or ''):gsub('%s*%b()', '')
          if l.tag == 'en' then t = t:gsub('^to ', '') end
          local count, ok = 0, true
          for _, c in utf8.codes(t) do
            count = count + 1
            if not (letters_of[l.tag] or {})[utf8.char(c)] then ok = false end
          end
          if ok and count >= 2 and count <= 7 and not have[t] then have[t] = true; n = n + 1 end
        end
      end
      if n < MIN_WORDS then
        err('domains.json', 'track ' .. l.track, string.format('%d usable practice words, at least %d needed', n, MIN_WORDS))
      else print(string.format('track %s: %d usable practice words (minimum %d)', l.track, n, MIN_WORDS)) end
    end
  end
end

---------------------------------------------------------------- output
for _, w in ipairs(warnings) do io.stderr:write('warning: ' .. w .. '\n') end
if #errors > 0 then
  for _, e in ipairs(errors) do io.stderr:write('error: ' .. e .. '\n') end
  io.stderr:write(string.format('normalize: %d error(s); nothing written\n', #errors))
  os.exit(1)
end

json.order({
  'schema', 'pack', 'id', 'sharedId', 'kind', 'version', 'role', 'scriptId', 'script', 'lang', 'languages', 'direction',
  'name', 'nativeName', 'scriptName', 'scriptNativeName', 'sources', 'licenses',
  'glyph', 'forms', 'names', 'meanings', 'translit', 'translitSystems', 'sound', 'anchors', 'falseFriendOf',
  'finalFormOf', 'counterpart', 'hanziLink', 'confusables', 'order', 'strokeCount', 'strokeCounts', 'extended',
  'examples', 'text', 'reading', 'vocalized', 'variants', 'verify', 'notes', 'extra',
  'tag', 'ownName', 'track', 'packs', 'writingSystem', 'ttsLocale', 'ttsFallbacks', 'explains',
  'items', 'teachingGroups', 'label', 'itemIds', 'domains', 'words', 'spellings', 'shortWords',
})

local index = { schema = SCHEMA, packs = arr({}) }
local total = 0
local outputs = {}
for _, p in ipairs(packs) do
  table.sort(p.items, function(a, b) if a.order ~= b.order then return a.order < b.order end return a.id < b.id end)
  outputs[#outputs + 1] = { name = p.meta.id .. '.json', data = { schema = SCHEMA, pack = p.meta, items = arr(p.items), teachingGroups = arr(p.groups) } }
  index.packs[#index.packs + 1] = { id = p.meta.id, file = p.meta.id .. '.json', kind = 'script' }
  total = total + #p.items
end
outputs[#outputs + 1] = { name = 'domains.json', data = domains_out }
index.packs[#index.packs + 1] = { id = 'domains', file = 'domains.json', kind = 'domains' }
outputs[#outputs + 1] = { name = 'languages.json', data = languages_out }
index.languages = 'languages.json'
-- The languages in files of their own are built by language.lua.
do
  local f = io.open(out_dir .. '/index.json')
  if f then
    f:close()
    for _, p in ipairs(json.read(out_dir .. '/index.json').packs) do
      if p.kind == 'language' then index.packs[#index.packs + 1] = p end
    end
  end
end
outputs[#outputs + 1] = { name = 'index.json', data = index }

if check_only then
  print(string.format('normalize: ok (%d packs, %d items, %d warnings); --check, nothing written', #packs, total, #warnings))
  os.exit(0)
end

os.execute('mkdir -p "' .. out_dir .. '"')
for _, o in ipairs(outputs) do json.write(out_dir .. '/' .. o.name, o.data) end
print(string.format('normalize: wrote %d files to %s (%d script packs, %d items, %d warnings)', #outputs, out_dir, #packs, total, #warnings))
