#!/usr/bin/env lua
-- Checks the translations the app ships with local models.
--   lua tool/i18n/check.lua [--sentences] [--accept "why"] PAIR ...      PAIR: en-es, ar-en, all
--   lua tool/i18n/check.lua --help-texts [--accept "why"] PAIR ...       the words under the Scribbles
--
-- Prints the pairs a judge accuses and nobody has looked at yet. The judges
-- only point: a person decides, corrects the source (README.md) or writes the
-- pair into reviewed.txt with --accept, and it is not asked about again.
-- Exit status: 0 nothing left to look at, 1 something is.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. here .. '/../content/?.lua;' .. here .. '/../scribbles/?.lua;' .. package.path
local J = require('judges')
local REVIEWED = here .. '/reviewed.txt'

local want, sentences, helpTexts, accept, i = {}, false, false, nil, 1
while arg[i] do
  if arg[i] == '--sentences' then sentences = true
  elseif arg[i] == '--help-texts' then helpTexts = true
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

if helpTexts then
  local out, flagged = accept and assert(io.open(REVIEWED, 'a')), 0
  for name in pairs(want) do
    local al, bl = name:match('^(%w+)%-(%w+)$')
    local groups, n, mine, written = {}, 0, 0, {}
    for _, g in ipairs(require('help').all(al, bl)) do
      local left = {}
      for _, p in ipairs(g.pairs) do if not known[id({ al = al, a = p[1], bl = bl, b = p[2] })] then left[#left + 1] = p end end
      if #left > 0 then g.pairs = left groups[#groups + 1] = g n = n + #left end
    end
    for i, bad in ipairs(J.help(os.getenv('MODEL') or 'qwen2.5:14b', groups)) do
      local lines = {}
      for j, p in ipairs(groups[i].pairs) do if bad[j] then
        mine = mine + 1
        lines[#lines + 1] = ('   %s = %s   better: %s'):format(p[1], p[2], bad[j])
        local k = id({ al = al, a = p[1], bl = bl, b = p[2] })
        if out and not written[k] then written[k] = true out:write(k:gsub('\t', ' | '), ' | ', accept, '\n') end
      end end
      if #lines > 0 and not out then print(groups[i].id .. ' ' .. bl .. '  ' .. groups[i].text .. '\n' .. table.concat(lines, '\n')) end
    end
    flagged = flagged + mine
    io.stderr:write(('help %s: %d words in %d sentences asked, %d to look at\n'):format(name, n, #groups, mine))
  end
  if out then out:close() end
  os.exit(flagged > 0 and not accept and 1 or 0)
end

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
