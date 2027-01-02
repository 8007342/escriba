#!/usr/bin/env lua
-- Many sentences, written short: turns docs/research/scribbles/plenty/<lang>.<n>.txt
-- into the format of r4-content (design.md, D7 to D10), which check.lua,
-- build.lua and help.lua read.
--
--   lua tool/scribbles/plenty.lua [LANG ...]
--
-- Writes  docs/research/scribbles/content/<lang>.plenty.jsonl, docs/research/scribbles/help/<lang>.plenty.txt
--
-- One block for each sentence, its text in the second line; meanings are in en | es | fr without the
-- sentence's own language:
--   @topic,topic kind level mood tag,tag | Title     `@- topic`: an id not used any more;
--                                                         `Title = how it is read`
--   The {answer=meaning=meaning}, [another gap=..=..] and a <key word=..=..>.   ` / ` ends a line
--   G gloss | gloss            the whole text
--   R related | .. | ..        a short sentence of its own, asked for whole
--   C where a fact can be checked
--   K key word | .. | ..       one that needs no mark in the text
--   A tag,tag                  drawings that would tell
--   Y how it is read           in Latin letters, a word for each of the text (not Korean: made here)
--                              Japanese: a word for each part, `_` for a space within (r4-content, D8);
--                              the kana of its kanji stand in the text, 漢字《かんじ》
--   N                          its translation misleads: not to be shown
--   ! ~ T                      as in help/<lang>.txt
-- Ids are .101 and on in each topic, in the order of the files: take one away
-- with `@- topic` once the numbers were released.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
local root = here .. '/../..'
package.path = here .. '/?.lua;' .. root .. '/tool/content/?.lua;' .. package.path
local json, vocab, txt = require('json'), require('vocab'), require('text')
local source, content, help = root .. '/docs/research/scribbles/plenty/', root .. '/docs/research/scribbles/content/', root .. '/docs/research/scribbles/help/'

local function trim(s) return (s:gsub('^%s+', ''):gsub('%s+$', '')) end
local function split(s, by)
  local t = {}
  for p in (s .. by):gmatch('([^' .. by .. ']*)' .. by) do t[#t + 1] = trim(p) end
  return t
end
local problems = 0
local function wrong(where, m) problems = problems + 1 io.stderr:write(where .. ': ' .. m .. '\n') end
-- 漢字《かんじ》: the text without the kana, and with them in place of the kanji before them
local function plain(s) return (s:gsub('《.-》', '')) end
local function kana(s)
  return (s:gsub('(.-)《(.-)》', function(before, k)
    local cut = #before + 1
    for at, c in utf8.codes(before) do
      if c >= 0x4E00 and c <= 0x9FFF or c == 0x3005 then cut = math.min(cut, at) else cut = #before + 1 end
    end
    return before:sub(1, cut - 1) .. k
  end))
end
local str = function(s) return (json.encode(s):gsub('\n$', '')) end

local function one(l)
  local lang, cols = l[1], {}
  for _, g in ipairs(vocab.glosses) do if g ~= lang then cols[#cols + 1] = g end end
  local own = lang == 'en' or lang == 'es' or lang == 'fr'
  local romanize = lang == 'ko' and require('romanize_ko').read or nil

  local blocks, b = {}, nil
  for n = 1, 99 do
    local f = io.open(source .. lang .. '.' .. n .. '.txt', 'rb')
    if not f then break end
    local at = 0
    for s in (f:read('a') .. '\n'):gmatch('(.-)\n') do
      at = at + 1
      local where = lang .. '.' .. n .. '.txt:' .. at
      if s:sub(1, 1) == '@' then b = { where = where, head = s:sub(2), K = {}, extra = {} } blocks[#blocks + 1] = b
      elseif s:find('%S') and s:sub(1, 1) ~= '#' then
        local mark, rest = s:match('^([GRCKAY]) (.*)$')
        if not b then wrong(where, 'no sentence')
        elseif not b.text then b.text = s
        elseif s == 'N' then b.N = true
        elseif mark == 'K' then b.K[#b.K + 1] = split(rest, '|')
        elseif mark then b[mark] = rest
        elseif s:find('^[!~]') or s:find('^T ') then b.extra[#b.extra + 1] = s
        else wrong(where, 'what is this: ' .. s) end
      end
    end
    f:close()
  end
  if #blocks == 0 then return end

  local count, jl, hl = {}, {}, {}
  for _, b in ipairs(blocks) do
    local head, title = b.head, nil
    local h, t = head:match('^(.-)%s*|%s*(.*)$')
    if h then head, title = h, t end
    local said
    if title and title:find(' = ', 1, true) then title, said = title:match('^(.-) = (.*)$') end
    local gone = head:match('^%- (%S+)')
    local ts, kind, level, mood, tags = head:match('^(%S+) (%S+) (%d) (%S+) (%S+)$')
    if gone then count[gone] = (count[gone] or 0) + 1
    elseif not ts or not b.text or not b.G or not b.R then wrong(b.where, 'not a whole block: ' .. b.head)
    else
      ts, tags = split(ts, ','), split(tags, ',')
      count[ts[1]] = (count[ts[1]] or 0) + 1
      local id = ts[1] .. '.' .. 100 + count[ts[1]]
      local answer, gaps, keys = nil, {}, {}
      local function meanings(x)
        local p = split(x, '=')
        if #p ~= #cols + 1 then wrong(b.where, #p - 1 .. ' meanings: ' .. x) end
        for i = 1, #cols + 1 do p[i] = p[i] or '' end
        return p
      end
      local text = b.text:gsub('([%[{<])([^%]}>]*)([%]}>])', function(a, x)
        local p = meanings(x)
        if a == '{' then
          if answer then wrong(b.where, 'two answers') end
          answer = p
          return '{}'
        end
        if a == '[' then gaps[#gaps + 1] = p end
        keys[#keys + 1] = p
        if a == '[' then p.gap = true end
        return p[1]
      end):gsub(' / ', '\n')
      if not answer then wrong(b.where, 'no answer') answer = { '?' } end
      local spoken = kana((text:gsub('{}', function() return answer[1] end)))
      text = plain(text)
      for _, k in ipairs(keys) do k[1] = plain(k[1]) end
      answer[1] = plain(answer[1])
      for _, k in ipairs(b.K) do if #k ~= #cols + 1 then wrong(b.where, 'K: ' .. table.concat(k, ' | ')) else keys[#keys + 1] = k end end
      table.sort(keys, function(x, y) if (x.gap or false) ~= (y.gap or false) then return x.gap or false end return false end)
      local function record(p)
        local t = { '"text":' .. str(p[1]) }
        for i, g in ipairs(cols) do t[#t + 1] = str(g) .. ':' .. str(p[i + 1] or '') end
        return '{' .. table.concat(t, ',') .. '}'
      end
      local words, more = {}, {}
      for i, k in ipairs(keys) do if i <= 5 then words[i] = record(k) else more[#more + 1] = table.concat(k, ' | ') end end
      local gloss, gs = split(b.G, '|'), {}
      if #gloss ~= #cols then wrong(b.where, #gloss .. ' glosses') end
      for i, g in ipairs(cols) do gs[i] = str(g) .. ':' .. str(((gloss[i] or ''):gsub(' / ', '\n'))) end
      local related = split(plain(b.R), '|')
      if #related ~= #cols + 1 then wrong(b.where, 'R: ' .. b.R) end
      local function list(t) local o = {} for i, x in ipairs(t) do o[i] = str(x) end return '[' .. table.concat(o, ',') .. ']' end
      local gj = {}
      for i, g in ipairs(gaps) do gj[i] = ('{"id":"%s","answer":%s}'):format(string.char(97 + i), str(g[1])) end
      local full = text:gsub('{}', function() return answer[1] end)
      local read, translit = b.Y and b.Y:gsub(' / ', '\n') or romanize and romanize(full) or nil, nil
      if lang == 'ja' then
        if not b.Y then wrong(b.where, 'no Y') else read, translit = spoken, read end
        for _, c in utf8.codes(spoken) do if c >= 0x4E00 and c <= 0x9FFF then wrong(b.where, 'no kana for ' .. utf8.char(c)) end end
      end
      if title and romanize then said = romanize(title) end
      if b.Y and not translit and select(2, read:gsub('%S+', '')) ~= select(2, full:gsub('%S+', '')) then wrong(b.where, 'Y has another number of words') end
      jl[#jl + 1] = ('{"id":"%s.%s","text":%s,"answer":%s,"blank":"word","item":null,"kind":"%s","topics":%s,"level":%s,"mood":"%s","title":%s,"reading":%s%s,"gloss":{%s},"words":[%s],"related":%s,"draw":{"tags":%s,"avoid":%s},"check":%s,"beta":%s%s}')
        :format(lang, id, str(text), str(answer[1]), kind, list(ts), level, mood, title and str(plain(title)) or 'null',
          read and str((read)) or 'null', (translit and ',"translit":' .. str(translit) or '') .. (said and ',"title_translit":' .. str((said)) or ''),
          table.concat(gs, ','), table.concat(words, ','), record(related), list(tags), list(b.A and split(b.A, ',') or {}),
          b.C and str(b.C) or 'null', tostring(not own), #gj > 0 and ',"gaps":[' .. table.concat(gj, ',') .. ']' or '')
      hl[#hl + 1] = '@' .. id .. (b.N and ' no' or '')
      hl[#hl + 1] = '= ' .. table.concat(answer, ' | ', 2)
      for _, k in ipairs(more) do hl[#hl + 1] = k end
      for _, x in ipairs(b.extra) do hl[#hl + 1] = x end
    end
  end
  local function write(path, lines)
    local f = assert(io.open(path, 'wb'))
    f:write(table.concat(lines, '\n'), '\n')
    f:close()
  end
  write(content .. lang .. '.plenty.jsonl', jl)
  table.insert(hl, 1, '# Made by tool/scribbles/plenty.lua from ../plenty: change it there.')
  write(help .. lang .. '.plenty.txt', hl)
  print(lang .. ': ' .. #jl .. ' sentences')
end

local wanted = {}
for _, a in ipairs(arg) do wanted[a] = true end
for _, l in ipairs(vocab.languages) do if #arg == 0 or wanted[l[1]] then one(l) end end
os.exit(problems == 0 and 0 or 1)
