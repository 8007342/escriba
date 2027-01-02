-- The gaps of a language's sentences as the writers' files have them, and the
-- lists of other answers.
local here = debug.getinfo(1, 'S').source:match('^@(.*)/[^/]*$') or '.'
package.path = here .. '/../?.lua;' .. here .. '/../../content/?.lua;' .. package.path
local json, txt = require('json'), require('text')
local M = { root = here .. '/../../..' }

-- These keep their word: everybody knows them by heart, or the word is the
-- joke, the sound or the verse.
M.exact = {}
for k in ('saying proverb tongue_twister pun joke haiku poem'):gmatch('%S+') do M.exact[k] = true end

function M.slurp(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local s = f:read('a')
  f:close()
  return s
end
local function list(pattern)
  local p, out = io.popen('ls ' .. pattern .. ' 2>/dev/null'), {}
  for l in p:lines() do out[#out + 1] = l end
  p:close()
  return out
end

-- Whether what stands before or after a word belongs to the same word. Endings
-- of Korean and what Arabic writes joined before a word do not; the content
-- tool (text.lua) has the full rule and has checked every gap by it.
local joined = {}
for w in ('و ف ب ل ك ال لل وال بال فال كال ول وب'):gmatch('%S+') do joined[w] = true end
local function cuts(lang, before, after)
  if lang == 'ko' then
    local c = before ~= '' and utf8.codepoint(before, utf8.offset(before, -1)) or 0
    return c >= 0xAC00 and c <= 0xD7A3
  elseif lang == 'ar' then
    local head = before:match('[\xD8-\xDB\x80-\xBF]*$'):gsub('؟', ''):gsub('،', '')
    return head ~= '' and not joined[head] or after:find('^[\xD8\xD9]') ~= nil and not after:find('^[؟،؛]') and not after:find('^؟') and not after:find('^،')
  end
  return before:find('[%w\xC3][\x80-\xBF]?$') ~= nil or after:find('^[%w\xC3]') ~= nil
end

-- Every gap for a whole word: { id = 'food.3b', lang, text with {}, seed, kind,
-- title, exact, number (its place in the file), sentence (its line) }.
function M.read(lang, content)
  local out, byId = {}, {}
  local dir = content or M.root .. '/docs/research/scribbles/content'
  local files = { dir .. '/' .. lang .. '.jsonl' }
  for _, f in ipairs(list(("'%s/'%s.*.jsonl"):format(dir, lang))) do files[#files + 1] = f end
  for _, file in ipairs(files) do
    for line in io.lines(file) do
      local s = json.decode(line)
      local function add(id, text, seed)
        local g = { id = id, lang = lang, text = text, seed = seed, kind = s.kind, title = type(s.title) == 'string' and s.title or nil, exact = M.exact[s.kind] == true, sentence = s }
        out[#out + 1], byId[id] = g, g
      end
      local id = s.id:sub(#lang + 2)
      if s.blank == 'word' then add(id, s.text, s.answer) end
      local full = s.text:gsub('{}', (s.answer:gsub('%%', '%%%%')))
      for _, x in ipairs(type(s.gaps) == 'table' and s.gaps or {}) do
        local at, nth = 1, x.nth or 1
        while true do
          local a, b = full:find(x.answer, at, true)
          if not a then error(('%s%s: "%s" does not stand in its sentence'):format(s.id, x.id, x.answer)) end
          if not cuts(lang, full:sub(1, a - 1), full:sub(b + 1)) then nth = nth - 1 end
          if nth == 0 then add(id .. x.id, full:sub(1, a - 1) .. '{}' .. full:sub(b + 1), x.answer) break end
          at = b + 1
        end
      end
    end
  end
  return out, byId
end

-- docs/research/scribbles/also/<lang>.txt: { id, seed, words, spellings, line }.
-- "id seed" alone: looked at, and no other word fits.
function M.lists(lang, path)
  local out, byId, problems, n = {}, {}, {}, 0
  local s = M.slurp(path or M.root .. '/docs/research/scribbles/also/' .. lang .. '.txt') or ''
  local function split(l) local t = {} for w in ((l or '') .. ','):gmatch('%s*(.-)%s*,') do if w ~= '' then t[#t + 1] = w end end return t end
  for line in (s .. '\n'):gmatch('(.-)\n') do
    n = n + 1
    if line:find('%S') and line:sub(1, 1) ~= '#' then
      local head, other = line:match('^([^~]*)~?(.*)$')
      local left, words = head:match('^([^=]*)=?(.*)$')
      local id, seed = left:match('^(%S+)%s+(.-)%s*$')
      if not id then problems[#problems + 1] = ('%s.txt:%d: no id and word'):format(lang, n)
      elseif byId[id] then problems[#problems + 1] = ('%s.txt:%d: %s is there twice'):format(lang, n, id)
      else
        local x = { id = id, seed = seed, words = split(words), spellings = split(other), line = n }
        out[#out + 1], byId[id] = x, x
      end
    end
  end
  return out, byId, problems
end

-- How many letters must change to make `a` into `b`; Korean syllables are
-- taken apart into their letters.
function M.apart(a, b)
  local function cut(s)
    local t = {}
    for _, w in ipairs(txt.words(s)) do
      for _, c in utf8.codes(w) do
        if c >= 0xAC00 and c <= 0xD7A3 then
          local n = c - 0xAC00
          t[#t + 1], t[#t + 2] = 'L' .. n // 588, 'V' .. n % 588 // 28
          if n % 28 > 0 then t[#t + 1] = 'T' .. n % 28 end
        else t[#t + 1] = c end
      end
    end
    return t
  end
  local x, y, row = cut(a), cut(b), {}
  for j = 0, #y do row[j] = j end
  for i = 1, #x do
    local last = { [0] = i }
    for j = 1, #y do last[j] = math.min(row[j] + 1, last[j - 1] + 1, row[j - 1] + (x[i] == y[j] and 0 or 1)) end
    row = last
  end
  return row[#y]
end
return M
