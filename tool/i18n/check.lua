#!/usr/bin/env lua
-- Checks the translations the app ships with local models.
--   lua tool/i18n/check.lua [--sentences] [--accept "why"] PAIR ...      PAIR: en-es, ar-en, all
--
-- Prints the pairs a judge accuses and nobody has looked at yet. The judges
-- only point: a person decides, corrects the source (README.md) or writes the
-- pair into reviewed.txt with --accept, and it is not asked about again.
-- Exit status: 0 nothing left to look at, 1 something is.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. here .. '/../content/?.lua;' .. package.path
local J = require('judges')
local REVIEWED = here .. '/reviewed.txt'

local want, sentences, accept, i = {}, false, nil, 1
while arg[i] do
  if arg[i] == '--sentences' then sentences = true
  elseif arg[i] == '--accept' then i = i + 1 accept = arg[i]
  else want[arg[i]] = true end
  i = i + 1
end
if not next(want) then io.stderr:write('usage: check.lua [--sentences] [--accept "why"] PAIR ... (en-es, ar-en, all)\n') os.exit(2) end

local known = {}
for line in io.lines(REVIEWED) do
  local al, a, bl, b = line:match('^(%S+) | (.-) | (%S+) | (.-) | ')
  if al then known[table.concat({ al, a, bl, b }, '\t')] = true end
end
local function id(p) return table.concat({ p.al, (p.a:gsub('\n', '\\n')), p.bl, (p.b:gsub('\n', '\\n')) }, '\t') end

local list, count, seen = {}, {}, 0
for _, p in ipairs(require('pairs').all(sentences)) do
  local name = p.al .. '-' .. p.bl
  if want.all or want[name] then
    if known[id(p)] then seen = seen + 1
    else list[#list + 1] = p count[name] = (count[name] or 0) + 1 end
  end
end
-- The best in measure.lua: between English, Spanish and French the same question
-- both ways; into English one way finds nearly all.
local B = os.getenv('MODEL') or 'qwen2.5:14b'
local ours, back = { en = true, es = true, fr = true }, {}
for _, p in ipairs(list) do if ours[p.al] then back[#back + 1] = J.swap(p) end end
local there, again = J.direct(B, list), J.direct(B, back)

local flagged, by = 0, {}
local out = accept and assert(io.open(REVIEWED, 'a'))
for _, p in ipairs(list) do
  local d, r = there[J.key(p)], ours[p.al] and again[J.key(J.swap(p))] or nil
  local one, two = J.accuses(d, p.b), J.accuses(r, p.a)
  if one or two then
    flagged = flagged + 1
    by[p.al .. '-' .. p.bl] = (by[p.al .. '-' .. p.bl] or 0) + 1
    if out then out:write(id(p):gsub('\t', ' | '), ' | ', accept, '\n')
    else
      print(('%s%s %s-%s  %s = %s   (%s)  better: %s; and back: %s   [%s]'):format(one and '>' or ' ', two and '<' or ' ', p.al, p.bl,
        p.a, p.b, p.topic, one and d.best or '-', two and r.best or '-', p.at:sub(1, 60)))
    end
  end
end
if out then out:close() end
for name, n in pairs(count) do io.stderr:write(('%s: %d pairs asked, %d to look at\n'):format(name, n, by[name] or 0)) end
io.stderr:write(seen, ' looked at before\n')
os.exit(flagged > 0 and not accept and 1 or 0)
