#!/usr/bin/env lua
-- What helps to understand each sentence: the words that matter with their
-- meaning, what the answer means, whether a translation may be shown, and a
-- note for every word play. Checks it and ships it.
--
--   lua tool/scribbles/help.lua [--check] [--draft] [--read LANG FROM TO] [LANG ...]
--
-- Reads   docs/research/scribbles/content/<lang>.jsonl, docs/research/scribbles/help/<lang>.txt,
--         and <lang>.<part>.jsonl, <lang>.<part>.txt beside them
-- Writes  assets/scribbles/<lang>.<in>.json, one for each language that explains
-- --check writes nothing and fails when the shipped files are out of date.
-- --draft allows a pun whose note is still missing.
-- --read prints sentences with what they have and lack, for the writer.
-- Exit status: 0 done, 1 something is wrong (nothing is written then).
--
-- A source file, one block for each sentence. Columns are en | es | fr without
-- the language's own; `~` and `!` of English sentences have all three.
--   @people_family.3 no      the sentence; `no`: its translation misleads (`no:fr`: in French)
--   hungry | hambre | faim   a key word as it stands in the text (`hungry#2`: the second one)
--   Tidy < to tidy           the same, with the meaning the sentence's `words` give for "to tidy"
--   > word | ...             a key word that tells the answer: only after it
--   - word                   not a key word, though `words` has it
--   = papá | papa            what the answer means
--   =b mamá | maman          what the word of the gap b means, where no key word says it
--   T text | text            a better translation than the gloss; `-` keeps the gloss
--   !pun why | why | why     the note: pun, joke, untrue, misspelt, idiom, usage
--   ~ word [reading] | ...   a word the note is about, as it is spelled, and its meaning
-- The sentence's own `words` are key words without being named here.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
local root = here .. '/../..'
package.path = here .. '/?.lua;' .. root .. '/tool/content/?.lua;' .. package.path
local json, vocab, cmap, txt = require('json'), require('vocab'), require('cmap'), require('text')
local content, source, assets = root .. '/docs/research/scribbles/content/', root .. '/docs/research/scribbles/help/', root .. '/assets/scribbles/'

local check, draft, reading, langs = false, false, nil, {}
do
  local i = 1
  while arg[i] do
    if arg[i] == '--check' then check = true
    elseif arg[i] == '--draft' then draft = true
    elseif arg[i] == '--read' then reading = { tonumber(arg[i + 2]), tonumber(arg[i + 3]) } langs = { arg[i + 1] } break
    else langs[#langs + 1] = arg[i] end
    i = i + 1
  end
  if #langs == 0 then for _, l in ipairs(vocab.languages) do langs[#langs + 1] = l[1] end end
end

local function slurp(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local s = f:read('a')
  f:close()
  return s
end
local function set(s) local t = {} for w in s:gmatch('%S+') do t[w] = true end return t end
local function trim(s) return (s:gsub('^%s+', ''):gsub('%s+$', '')) end
local function split(s) local t = {} for p in (s .. '|'):gmatch('([^|]*)|') do t[#t + 1] = trim(p) end return t end
local sorts = set 'pun joke untrue misspelt idiom usage'
-- Words that tell nothing when a meaning shares them with the answer's.
local small = {
  en = set 'a an the to of in on at for and or it is be my your his her our their you i he she we they one some with up off out not very so',
  es = set 'el la los las un una unos unas de del al a en y o que se su mi tu es con por para lo le me te no muy más ser estar',
  fr = set "le la les un une des de du d l à au aux en et ou que qui se s son sa ses mon ma mes ton ta est avec pour ce c y ne pas très plus être je j tu il elle on nous vous",
}
local articles = {
  en = { 'to ', 'the ', 'a ', 'an ' }, es = { 'el ', 'la ', 'los ', 'las ', 'un ', 'una ' },
  fr = { 'le ', 'la ', 'les ', "l'", 'un ', 'une ', 'des ', 'du ' },
}

local problems = {}
local function wrong(where, m) problems[#problems + 1] = where .. ': ' .. m end

---------------------------------------------------------------- where a word stands
-- The written words of `s`: what they are, and from which byte to which.
local function tokens(s)
  local out, from, cur = {}, nil, {}
  local function stop(at) if from then out[#out + 1] = { w = table.concat(cur), from = from, to = at - 1 } from, cur = nil, {} end end
  for p, c in utf8.codes(s) do
    local l = txt.low(c)
    if txt.letter(l) then from = from or p cur[#cur + 1] = utf8.char(l)
    elseif not txt.mark(c) then stop(p) end
  end
  stop(#s + 1)
  return out
end
local function prefixed(l, token, w)
  if token == w then return true end
  for _, p in ipairs(l.before or {}) do if token == p .. w then return true end end
  return false
end
local function ended(l, token, w)
  for _, x in ipairs(txt.stems(l, token)) do if x == w then return true end end
  for _, e in ipairs(l.agglutinates and {} or l.after or {}) do if token == w .. e or w == token .. e then return true end end
  return false
end
-- `w` as it stands in `s`, clear of the gap: from, to.
local function stands(l, s, w, gapFrom, gapTo, nth)
  nth = nth or 1
  local function free(a, b) return b < gapFrom or a > gapTo end
  if l.solid then
    local at = 1
    while true do
      local a, b = s:find(w, at, true)
      if not a then return nil end
      if free(a, b) then nth = nth - 1 if nth == 0 then return a, b end end
      at = b + 1
    end
  end
  local t, x = tokens(s), txt.words(w)
  if #x == 0 then return nil end
  for loose = 0, l.agglutinates and 2 or 1 do -- 2: a Korean word with any ending, as 물 in 물은
    for i = 1, #t - #x + 1 do
      local all = true
      for j = 1, #x do
        local a, b = t[i + j - 1].w, x[j]
        all = all and (a == b or loose == 1 and (j == 1 and prefixed(l, a, b) or j == #x and ended(l, a, b)) or loose == 2 and j == #x and a:sub(1, #b) == b)
      end
      if all and free(t[i].from, t[i + #x - 1].to) then
        nth = nth - 1
        if nth == 0 then return t[i].from, t[i + #x - 1].to end
      end
    end
  end
end
-- How many times `s:sub(a, b)` stands before `a`: the app looks for the plain text.
local function before(s, a, b)
  local w, n, at = s:sub(a, b), 0, 1
  while true do
    local p = s:find(w, at, true)
    if not p or p >= a then return n end
    n, at = n + 1, p + #w
  end
end

---------------------------------------------------------------- the topic words
local taught = {} -- lang -> word -> its meanings, false when it has several
do
  local d = json.read(root .. '/assets/content/domains.json')
  local function add(lang, w, m)
    w = w:gsub('%s*%b()', '') -- "hoja (de planta)": the note says which sense, nobody writes it
    w = table.concat(txt.words(w), ' ')
    if w == '' then return end
    taught[lang] = taught[lang] or {}
    local was = taught[lang][w]
    if was == nil then taught[lang][w] = m elseif was and was.en ~= m.en then taught[lang][w] = false end
  end
  for _, t in ipairs(d.domains) do
    for _, w in ipairs(t.words) do
      for lang, s in pairs(w.spellings or {}) do if type(s) == 'table' and type(s.text) == 'string' then add(lang, s.text, w.meanings) end end
      for _, g in ipairs(vocab.glosses) do if w.meanings[g] then add(g, w.meanings[g], w.meanings) end end
    end
  end
end

-- Whether the key word `k` tells the answer `word`, which means `m`, to a reader of `g`.
local function telling(l, g, k, word, m)
  if l.solid and k.s:find(word, 1, true) or not l.solid and txt.gives(l, k.s, word) then return true end
  local tells = {}
  for _, src in ipairs { ((m and m[g] or ''):gsub('%s*%b()', '')), word } do for _, x in ipairs(txt.words(src)) do if not small[g][x] then tells[#tells + 1] = x end end end
  for _, x in ipairs(txt.words(k.m[g])) do
    for _, t in ipairs(tells) do
      if x == t or #t > 2 and (x == t .. 's' or x == t .. 'es' or t == x .. 's' or t == x .. 'es') then return true end
    end
  end
  return false
end

---------------------------------------------------------------- one language
local notesHave = {}
for _, f in ipairs(vocab.notes) do for c in pairs(cmap(root .. '/' .. f)) do notesHave[c] = true end end

local function one(l)
  local lang = l[1]
  local own = { [lang] = true }
  local cols, all = {}, vocab.glosses
  for _, g in ipairs(all) do if g ~= lang then cols[#cols + 1] = g end end
  local have = setmetatable({}, { __index = notesHave })
  for _, f in ipairs(l.fonts) do for c in pairs(cmap(root .. '/' .. f)) do have[c] = true end end
  local number, n = {}, 0
  for id in slurp(here .. '/ids/' .. lang .. '.txt'):gmatch('[^\n]+') do number[id] = n n = n + 1 end

  local function columns(where, rest, wide)
    local p, want = split(rest), wide and lang == 'en' and all or cols
    if #p ~= #want then wrong(where, #p .. ' columns, not ' .. #want .. ': ' .. rest) return nil end
    local t = {}
    for i, g in ipairs(want) do
      if p[i] == '' then wrong(where, 'an empty column: ' .. rest) end
      for _, c in utf8.codes(p[i]) do if c > 32 and not have[c] then wrong(where, 'not in the fonts: ' .. utf8.char(c)) end end
      t[g] = p[i]
    end
    return t
  end

  -- The writer's file.
  local helped = {}
  for _, file in ipairs(txt.sources(source, lang, 'txt')) do
  local block, line = nil, 0
  for s in (file.source .. '\n'):gmatch('(.-)\n') do
    line = line + 1
    local where, c = file.name .. ':' .. line, s:sub(1, 1)
    if s:find('%S') and c ~= '#' then
      if c == '@' then
        local id, flags = s:match('^@(%S+)%s*(.*)$')
        id = lang .. '.' .. id
        if not number[id] then wrong(where, 'no sentence ' .. id) end
        if helped[id] then wrong(where, id .. ' stands here twice') end
        block = { keys = {}, drop = {}, plays = {}, no = {}, gaps = {}, where = where }
        helped[id] = block
        for f in flags:gmatch('%S+') do
          local g = f:match('^no:(%a+)$')
          if f == 'no' then for _, x in ipairs(cols) do block.no[x] = true end
          elseif g then block.no[g] = true else wrong(where, 'what is ' .. f) end
        end
      elseif not block then wrong(where, 'no sentence named')
      elseif s:find('^=[b-z]%s') then block.gaps[s:sub(2, 2)] = columns(where, s:sub(3))
      elseif c == '=' then block.answer = columns(where, s:sub(2))
      elseif c == '-' then block.drop[trim(s:sub(2))] = true
      elseif s:sub(1, 2) == 'T ' and s:find('|', 1, true) then block.better = columns(where, s:sub(3))
      elseif c == '!' then
        local sort, rest = s:match('^!(%a+)%s+(.*)$')
        if not sorts[sort] then wrong(where, 'a note of sort ' .. tostring(sort)) else block.sort, block.why = sort, columns(where, rest, true) end
      elseif c == '~' then
        local w, rest = s:match('^~%s*([^|]-)%s*|(.*)$')
        if not w then wrong(where, 'no meaning: ' .. s)
        else
          local bare, read = w:match('^(.-)%s*%[(.-)%]$')
          block.plays[#block.plays + 1] = { w = bare or w, read = read, m = columns(where, rest, true) }
        end
      else
        local after = c == '>'
        if after then s = s:sub(2) end
        local w, from = s:match('^%s*([^|<]-)%s*<%s*(.-)%s*$')
        local rest
        if not w then w, rest = s:match('^%s*([^|]-)%s*|(.*)$') end
        if not w then w = trim(s) from = w end
        local nth = w:match('#(%d)$')
        if nth then w = w:sub(1, -3) end
        block.keys[#block.keys + 1] = { w = w, nth = tonumber(nth), from = from, m = rest and columns(where, rest), after = after, where = where }
      end
    end
  end
  end

  local sentences = {} -- those the build has shipped: the others have no number
  for _, file in ipairs(txt.sources(content, lang, 'jsonl')) do for s in file.source:gmatch('[^\r\n]+') do sentences[#sentences + 1] = json.decode(s) if not number[sentences[#sentences].id] then sentences[#sentences] = nil end end end

  -- What a word has been said to mean in this language, when it is one thing.
  local known = {}
  local function learn(w, m)
    local k, was = table.concat(txt.words(w), ' '), nil
    was = known[k]
    if was == nil then known[k] = m
    elseif was then for _, g in ipairs(cols) do if was[g] ~= m[g] then known[k] = false end end end
  end
  for _, s in ipairs(sentences) do for _, w in ipairs(s.words) do learn(w.text, w) end end
  for _, b in pairs(helped) do for _, k in ipairs(b.keys) do if k.m then learn(k.w, k.m) end end end

  local out, total = {}, { keys = 0, answers = 0, notes = 0, plays = 0, shown = 0, after = 0, none = 0, better = 0, by = {} }
  for at, s in ipairs(sentences) do
    local b = helped[s.id] or { keys = {}, drop = {}, plays = {}, no = {}, gaps = {}, where = s.id }
    -- Some verses mark the end of a line with a stroke (model.dart does the same).
    local text = s.text:gsub('%s*/%s+', '\n')
    local a = text:find('{}', 1, true)
    local full = text:sub(1, a - 1) .. s.answer .. text:sub(a + 2)
    local gapFrom, gapTo = a, a + #s.answer - 1
    local word, wordFrom, wordTo = s.answer, gapFrom, gapTo

    local keys, taken, lost = {}, {}, {}
    local title = s.title ~= json.null and s.title or ''
    local function put(from, to, m, after, isAnswer, head)
      for _, k in ipairs(keys) do if k.head == head and k.from <= to and k.to >= from then return false end end
      keys[#keys + 1] = { from = from, to = to, m = m, after = after, answer = isAnswer, head = head, s = (head and title or full):sub(from, to) }
      return true
    end
    local byWord = {}
    for _, w in ipairs(s.words) do byWord[w.text] = w end
    for _, k in ipairs(b.keys) do
      local m = k.m
      if not m then
        m = byWord[k.from] or known[table.concat(txt.words(k.from), ' ')]
        if m == false then wrong(k.where, "'" .. k.from .. "' has several meanings") elseif not m then wrong(k.where, "no meaning known for '" .. k.from .. "'") end
      end
      if k.from then taken[k.from] = true end
      taken[k.w] = true
      local from, to = stands(l, full, k.w, wordFrom, wordTo, k.nth)
      local head
      if not from then from, to = stands(l, title, k.w, 0, 0, k.nth) head = true end
      if not from then wrong(k.where, "'" .. k.w .. "' does not stand in: " .. full)
      elseif m and not put(from, to, m, k.after, nil, head) then wrong(k.where, "'" .. k.w .. "' lies over another key word") end
    end
    for _, w in ipairs(s.words) do
      if not taken[w.text] and not b.drop[w.text] then
        local head
        local from, to = stands(l, full, w.text, wordFrom, wordTo)
        for _, x in ipairs(from and {} or articles[lang] or {}) do
          if w.text:sub(1, #x) == x then from, to = stands(l, full, w.text:sub(#x + 1), wordFrom, wordTo) end
          if from then break end
        end
        if not from then from, to = stands(l, title, w.text, 0, 0) head = true end
        if not from or not put(from, to, w, nil, nil, head) then lost[#lost + 1] = w.text end
      end
    end

    local m, guessed = b.answer, false
    if not m then
      m = taught[lang] and taught[lang][table.concat(txt.words(word), ' ')] or nil
      guessed = m
    end
    if m then put(wordFrom, wordTo, m, true, true) end
    -- What the words of the further gaps mean: a key word that is the same one,
    -- or else what the writer says, or the topic word.
    local gaps = {}
    for _, g in ipairs(type(s.gaps) == 'table' and s.gaps ~= json.null and s.gaps or {}) do
      local there, _, _, x, y = txt.gap(l, { text = text, answer = s.answer }, g)
      if there then
        local place
        for i, k in ipairs(keys) do if not k.head and k.from == x and (k.to == y or l.agglutinates and k.to > y) then place = i end end
        local means = b.gaps[g.id] or not place and taught[lang] and taught[lang][table.concat(txt.words(g.answer), ' ')] or nil
        if place and b.gaps[g.id] then wrong(b.where, "'" .. g.answer .. "' is a key word already: no =" .. g.id) end
        if not place and not means and not draft then wrong(s.id, "no meaning for the gap " .. g.id .. " '" .. g.answer .. "'") end
        gaps[#gaps + 1] = { id = g.id, word = g.answer, place = place, m = place and keys[place].m or means or nil, from = x, to = y }
        b.gaps[g.id] = nil
      end
    end
    for g in pairs(b.gaps) do wrong(b.where, 'no gap ' .. g .. ' in the sentence') end
    if b.why and b.sort == 'pun' and #b.plays == 0 then wrong(b.where, 'a pun without the words it plays on') end
    if #b.plays > 0 and not b.why then wrong(b.where, 'words of a play without a note') end
    if s.kind == 'pun' and not b.why and not draft then wrong(s.id, 'a pun without a note') end
    for g in pairs(b.no) do if b.better and b.better[g] ~= '-' then wrong(b.where, 'a translation that is not to be shown') end end
    sentences[at].help = { full = full, keys = keys, lost = lost, block = b, answer = m, guessed = guessed, word = word, from = gapFrom, to = gapTo }

    local id = number[s.id]
    do
      for _, g in ipairs(lang == 'en' and all or cols) do
        out[g] = out[g] or {}
        local ks = json.arr({})
        if g ~= lang then
          for _, k in ipairs(keys) do
            local after = k.after or telling(l, g, k, word, m)
            local flags, nth = (after and 1 or 0) + (k.answer and 2 or 0) + (k.head and 4 or 0), before(k.head and title or full, k.from, k.to)
            local r = json.arr({ k.s, k.m[g] })
            if flags > 0 or nth > 0 then r[3] = flags end
            if nth > 0 then r[4] = nth end
            ks[#ks + 1] = r
            if g == cols[1] then
              total.keys = total.keys + (k.answer and 0 or 1)
              total.answers = total.answers + (k.answer and 1 or 0)
              total.after = total.after + (after and not k.answer and 1 or 0)
            end
          end
        end
        local tr = g == lang and 0 or b.no[g] and 0 or b.better and b.better[g] ~= '-' and b.better[g] or 1
        local row = json.arr({ id, tr, ks })
        if b.why then
          local ps = json.arr({})
          for i, p in ipairs(b.plays) do ps[i] = json.arr({ p.w, p.m and p.m[g] or '', p.read }) end
          row[4] = json.arr({ b.sort, b.why[g], ps })
        end
        if g ~= lang and #gaps > 0 then
          local gs = json.arr({})
          for i, x in ipairs(gaps) do
            local tell = json.arr({})
            for n, k in ipairs(keys) do
              if not k.head and k.from <= x.to and k.to >= x.from or telling(l, g, k, x.word, x.m) then tell[#tell + 1] = n - 1 end
            end
            gs[i] = json.arr({ x.id, x.place and x.place - 1 or x.m and x.m[g] or json.null, tell })
          end
          if not row[4] then row[4] = json.null end
          row[5] = gs
        end
        if g == cols[1] then
          if tr == 0 then total.none = total.none + 1 elseif tr ~= 1 then total.better = total.better + 1 end
          if b.why then total.notes = total.notes + 1 total.plays = total.plays + #b.plays total.by[b.sort] = (total.by[b.sort] or 0) + 1 end
        end
        if g ~= lang or b.why then out[g][#out[g] + 1] = row end
      end
    end
  end
  return out, total, sentences, helped
end

---------------------------------------------------------------- run
local rows = {}
for _, l in ipairs(vocab.languages) do rows[l[1]] = l end
local files = {}
local function encode(v)
  if type(v) ~= 'table' or v == json.null then return (json.encode(v):gsub('\n$', '')) end
  local t = {}
  for i, x in ipairs(v) do t[i] = encode(x) end
  return '[' .. table.concat(t, ',') .. ']'
end
for _, lang in ipairs(langs) do
  local l = rows[lang] or error('no language ' .. lang)
  local out, t, sentences, helped = one(l)
  if reading then
    for i = reading[1], math.min(reading[2], #sentences) do
      local s, h = sentences[i], sentences[i].help
      local ks = {}
      for _, k in ipairs(h.keys) do if not k.answer then ks[#ks + 1] = k.s end end
      print(('@%s %s%d %s[%s]%s%s'):format(s.id:sub(#lang + 2), s.kind, s.level, h.full:sub(1, h.from - 1):gsub('\n', ' / '),
        s.answer, h.full:sub(h.to + 1):gsub('\n', ' / '), s.title ~= json.null and ' {' .. s.title .. '}' or ''))
      print('  ' .. (s.gloss.en or s.gloss.es):gsub('\n', ' / '))
      for _, g in ipairs(type(s.gaps) == 'table' and s.gaps ~= json.null and s.gaps or {}) do print('  gap ' .. g.id .. ': ' .. g.answer) end
      print('  ' .. table.concat(ks, ', ') .. (#h.lost > 0 and ' LOST ' .. table.concat(h.lost, ', ') or '')
        .. (h.answer and ' =' .. (h.answer.en or h.answer.es) or ''))
    end
    return
  end
  for _, g in ipairs(vocab.glosses) do
    if out[g] and #out[g] > 0 then
      table.sort(out[g], function(x, y) return x[1] < y[1] end)
      local r = {}
      for i, x in ipairs(out[g]) do r[i] = encode(x) end
      files[#files + 1] = { assets .. lang .. '.' .. g .. '.json', '{"schema":1,"lang":"' .. lang .. '","in":"' .. g .. '","help":[\n' .. table.concat(r, ',\n') .. ']}\n' }
    end
  end
  local by, n = {}, 0
  for k, v in pairs(t.by) do by[#by + 1] = k .. ' ' .. v end
  for _ in pairs(helped) do n = n + 1 end
  table.sort(by)
  print(('%s: %d sentences, %d read by the writer; %d key words (%.1f each, %d only after); %d answers explained; %d notes (%s) on %d words; %d without translation, %d with a better one')
    :format(lang, #sentences, n, t.keys, t.keys / #sentences, t.after, t.answers, t.notes, table.concat(by, ', '), t.plays, t.none, t.better))
end
if #problems > 0 then
  for _, m in ipairs(problems) do io.stderr:write(m .. '\n') end
  io.stderr:write(#problems .. ' problems, nothing written\n')
  os.exit(1)
end
local stale = 0
for _, f in ipairs(files) do
  if slurp(f[1]) ~= f[2] then
    stale = stale + 1
    print((check and 'out of date: ' or 'written: ') .. f[1]:gsub('^.*/assets/', 'assets/') .. ' ' .. #f[2])
    if not check then local h = assert(io.open(f[1], 'wb')) h:write(f[2]) h:close() end
  end
end
if check and stale > 0 then os.exit(1) end
