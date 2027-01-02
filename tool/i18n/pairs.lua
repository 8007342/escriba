-- Every translation the app ships, as pairs: { al, a, bl, b, topic, at }.
-- [topic] tells the judge which sense is meant; [at] says where the pair is.
local json = require('json')
local M = {}
-- ROOT: another checkout, to check an older state.
local ROOT = os.getenv('ROOT') or '.'
local C = ROOT .. '/assets/content/'
local EXPLAIN = { 'en', 'es', 'fr' }
local FOR_PACK = { arab = 'ar', ['cyrl-ru'] = 'ru', ['deva-hi'] = 'hi', ['hang-ko'] = 'ko', hans = 'zh-Hans', hant = 'zh-Hant',
  hebr = 'he', hira = 'ja', kana = 'ja', ['jpan-kanji'] = 'ja' }
local FOR_SCRIPT = { arab = 'ar', cyrl = 'ru', deva = 'hi', hang = 'ko', hans = 'zh-Hans', hant = 'zh-Hant', hebr = 'he', jpan = 'ja' }

local function text(v) return type(v) == 'string' and v ~= '' and v or nil end
local function lines(path)
  local f, t = io.open(path), {}
  if f then for l in f:lines() do if l ~= '' then t[#t + 1] = json.decode(l) end end f:close() end
  return t
end

-- [sentences]: the Scribbles too (their sentences, words and examples).
function M.all(sentences)
  local out, seen, known = {}, {}, {}
  local function add(al, a, bl, b, topic, at)
    if not text(a) or not text(b) then return end
    topic = topic or ''
    local k = table.concat({ al, a, bl, b, topic }, '\t')
    if seen[k] then if not seen[k].at:find(at, 1, true) then seen[k].at = seen[k].at .. ', ' .. at end return end
    -- Checked already with its topic, or the same in both kinds of Chinese.
    local plain = table.concat({ al == 'zh-Hant' and 'zh-Hans' or al, a, bl, b }, '\t')
    if known[plain] and (topic == '' or topic:match('^in Spanish') or al == 'zh-Hant') then return end
    known[plain] = true
    seen[k] = { al = al, a = a, bl = bl, b = b, topic = topic, at = at }
    out[#out + 1] = seen[k]
  end
  -- The meanings of one thing among themselves.
  local function among(m, topic, at)
    add('en', m.en, 'es', m.es, topic, at)
    add('en', m.en, 'fr', m.fr, topic, at)
  end
  -- A word of a language learned: English judges best, Spanish says the sense.
  local function foreign(lang, w, m, topic, at)
    for _, l in ipairs(EXPLAIN) do if l == lang then
      for _, o in ipairs(EXPLAIN) do if o ~= l then add(l, w, o, m[o], topic, at) end end
      return
    end end
    add(lang, w, 'en', m.en, topic or (text(m.es) and 'in Spanish: ' .. m.es), at)
  end

  local words = {}
  local domains = json.read(C .. 'domains.json')
  for _, d in ipairs(domains.domains) do
    among(d.name, 'name of a group of words', 'domains.json ' .. d.id)
    for _, w in ipairs(d.words) do
      words[w.id] = { m = w.meanings, topic = d.name.en }
      among(w.meanings, d.name.en, w.id)
      for lang, s in pairs(w.spellings) do foreign(lang, s.text, w.meanings, d.name.en, w.id) end
    end
  end
  for lang, list in pairs(domains.shortWords) do
    for _, w in ipairs(list) do
      local at = 'short ' .. lang
      among(w.meaning, nil, at)
      if lang == 'zh' then foreign('zh-Hans', w.simplified, w.meaning, nil, at) foreign('zh-Hant', w.traditional, w.meaning, nil, at)
      else foreign(lang, text(w.kanji) or w.text or w.kana, w.meaning, nil, at) end
    end
  end
  for _, p in ipairs(json.read(C .. 'index.json').packs) do
    local pack = json.read(C .. p.file)
    for id, s in pairs(pack.spellings or {}) do foreign(p.id, s.text, words[id].m, words[id].topic, 'lang/' .. p.id) end
    for _, w in ipairs(pack.ownWords or {}) do among(w.meaning, nil, 'lang/' .. p.id) foreign(p.id, w.text, w.meaning, nil, 'lang/' .. p.id) end
    for _, it in ipairs(pack.items or {}) do
      local lang, at = FOR_PACK[p.id] or p.id, it.id
      if type(it.meanings) == 'table' and it.meanings.en then among(it.meanings, nil, at) foreign(lang, it.glyph, it.meanings, nil, at) end
      for _, e in ipairs(it.examples or {}) do
        if e.meanings then
          if not e.lang then among(e.meanings, nil, at) end
          foreign(e.lang or lang, e.text, e.meanings, nil, at)
        end
      end
    end
  end
  local en = json.read(C .. 'enrichment.json')
  for _, p in ipairs(en.phrases) do add(FOR_SCRIPT[p.scriptId], p.text, 'en', p.meaning, '', p.id) end
  for _, c in ipairs(en.clozeScenes) do
    add(FOR_SCRIPT[c.scriptId], c.fullTtsText, 'en', c.translation, '', c.id)
    for _, b in ipairs(c.blanks) do add(FOR_SCRIPT[c.scriptId], b.answer, 'en', b.hint, '', c.id) end
  end
  for _, w in ipairs(en.words) do
    for _, k in ipairs({ 'examples', 'idioms' }) do for _, e in ipairs(w[k] or {}) do add(FOR_SCRIPT[w.scriptId], e.text, 'en', e.meaning, '', 'word ' .. w.text) end end
  end
  for _, l in ipairs(en.morphLines) do for _, w in ipairs(l.words) do add(FOR_SCRIPT[l.scriptId], w.text, 'en', w.meaning, l.pattern, l.id) end end
  for _, g in ipairs(en.cognateGroups) do for s, e in pairs(g.entries) do if FOR_SCRIPT[s] then add(FOR_SCRIPT[s], e.text, 'en', e.meaning, '', g.id) end end end
  for lang, notes in pairs(json.read(C .. 'praise.json')) do
    for k, list in pairs(notes) do if #list == 2 then add(lang, list[1], 'en', list[2], 'praise for handwriting: ' .. k, 'praise.json') end end
  end
  if sentences then
    for _, lang in ipairs({ 'en', 'es', 'fr', 'ar', 'he', 'ja', 'ko' }) do
      for _, s in ipairs(lines(ROOT .. '/docs/research/scribbles/content/' .. lang .. '.jsonl')) do
        local full = s.text:gsub('{}', function() return s.answer end)
        for _, l in ipairs(EXPLAIN) do if l ~= lang then
          add(lang, full, l, (s.gloss or {})[l], s.kind, s.id)
          for _, w in ipairs(s.words or {}) do add(lang, w.text, l, w[l], 'in: ' .. full:sub(1, utf8.offset(full, 90) and utf8.offset(full, 90) - 1 or #full), s.id) end
          if s.related then add(lang, s.related.text, l, s.related[l], '', s.id) end
        end end
      end
    end
  end
  return out
end

return M
