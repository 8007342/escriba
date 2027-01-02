#!/usr/bin/env lua
-- How often a model is right about the hand-made answers in trial/.
--   lua tool/scribbles/also/trial.lua [LANG ...]            asks what was not asked yet, and prints the tables
--   lua tool/scribbles/also/trial.lua --wrong WAY [LANG..]  the answers it judges wrongly
--   lua tool/scribbles/also/trial.lua --only 14b [LANG..]   only the ways with this in their name
--   --kept: asks nothing, prints what was answered before
--   --quick: without weighing whole sentences or thinking aloud, which takes seconds each
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. package.path
local judges = require('judges')
local langs, wrong, only, quick = {}, nil, nil, false
do local i = 1 while arg[i] do if arg[i] == '--wrong' then i = i + 1 wrong = arg[i] elseif arg[i] == '--kept' then require('ask').only = true elseif arg[i] == '--quick' then quick = true elseif arg[i] == '--only' then i = i + 1 only = arg[i] else langs[#langs + 1] = arg[i] end i = i + 1 end end
if #langs == 0 then langs = { 'en', 'es', 'fr', 'ar', 'ko' } end

local cases = {}
for _, lang in ipairs(langs) do
  local g, n = nil, 0
  for line in io.lines(here .. '/trial/' .. lang .. '.txt') do
    if line:sub(1, 1) == '@' then
      n = n + 1
      g = { lang = lang, apart = n % 2 == 0, nth = n }
      g.text, g.seed = line:match('^@(.-)%s*|%s*(.-)%s*$')
    elseif line ~= '' then
      for w in (line:sub(3):gsub('、', ',') .. ','):gmatch('%s*(.-)%s*,') do
        if w ~= '' then cases[#cases + 1] = { g = g, w = w, sort = line:sub(1, 1), good = line:find('^[=+]') ~= nil } end
      end
    end
  end
end

local L, M7, S, XS = 'qwen2.5:14b', 'qwen2.5:7b', 'qwen2.5:3b', 'qwen2.5:0.5b'
local ways = {
  { 'plain 14b', 'plain', L }, { 'same 14b', 'same', L }, { 'rules 14b', 'rules', L }, { 'shots 14b', 'shots', L },
  { 'split 14b', 'split', L },
  { 'plain 7b', 'plain', M7 }, { 'shots 7b', 'shots', M7 }, { 'split 7b', 'split', M7 },
  { 'plain 3b', 'plain', S }, { 'shots 3b', 'shots', S }, { 'split 3b', 'split', S },
  { 'plain 0.5b', 'plain', XS }, { 'shots 0.5b', 'shots', XS },
  { 'weigh 0.5b', 'weigh', XS }, { 'weigh 3b', 'weigh', S },
  { 'words bge-m3', 'words', 'bge-m3' }, { 'texts bge-m3', 'texts', 'bge-m3' },
  { 'words qwen3-e', 'words', 'qwen3-embedding:4b' }, { 'texts qwen3-e', 'texts', 'qwen3-embedding:4b' },
  { 'think 14b', 'think', L },
}
local began, thinks = os.time(), 12
if only then
  local some = {}
  for _, w in ipairs(ways) do if w[1]:find(only, 1, true) and not (quick and (w[2] == 'weigh' or w[2] == 'think')) then some[#some + 1] = w end end
  ways = some
end
for _, way in ipairs(ways) do
  for _, c in ipairs(cases) do
    -- Thinking aloud takes seconds: only some gaps of the half kept apart.
    -- So does weighing a sentence: three languages.
    local latin = c.g.lang == 'en' or c.g.lang == 'es' or c.g.lang == 'fr'
    if way[2] == 'weigh' and latin or way[2] ~= 'weigh' and way[2] ~= 'think' or way[2] == 'think' and c.g.apart and c.g.nth <= thinks and latin then
      local ok, v = pcall(judges[way[2]], way[3], c.g, c.w)
      if ok then c[way[1]] = v elseif type(v) ~= 'table' then error(v) end
    end
  end
  io.stderr:write(('%s done, %d s\n'):format(way[1], os.time() - began))
end
-- Several that must all agree: each measured by its own limit.
local all = {
  { 'shots+split 14b', { 'shots 14b', 'split 14b' } },
  { 'shots 14b+7b', { 'shots 14b', 'shots 7b' } },
  { 'shots+split 14b, shots 7b', { 'shots 14b', 'split 14b', 'shots 7b' } },
  { 'shots+split 14b, texts', { 'shots 14b', 'split 14b', 'texts bge-m3' } },
  { 'shots 0.5b, weigh 0.5b', { 'shots 0.5b', 'weigh 0.5b' } },
  { 'shots 3b, weigh 3b', { 'shots 3b', 'weigh 3b' } },
}
-- A number that is no answer to a question has no half: its limit decides.
local function bare(n) return n:find('^words') or n:find('^texts') or n:find('^weigh') end

-- Wrong accepts, wrong refusals, of all cases that `of` takes and the way has judged.
local function count(names, pass, of)
  local fa, bad, fr, good = 0, 0, 0, 0
  for _, c in ipairs(cases) do
    local has = of(c)
    for _, n in ipairs(names) do has = has and c[n] ~= nil end
    if has then
      if c.good then good = good + 1 if not pass(c) then fr = fr + 1 end
      else bad = bad + 1 if pass(c) then fa = fa + 1 end end
    end
  end
  return fa, bad, fr, good
end
local function first(c) return not c.g.apart end
local function apart(c) return c.g.apart end

-- The lowest limit with at most one wrong accept in fifty, on the first half.
local limits = {}
for _, x in ipairs(all) do for _, n in ipairs(x[2]) do limits[n] = math.huge end end
for _, way in ipairs(ways) do
  local n, vs, best = way[1], {}, math.huge
  for _, c in ipairs(cases) do if c[n] and not c.g.apart then vs[#vs + 1] = c[n] end end
  table.sort(vs, function(a, b) return a > b end)
  for _, v in ipairs(vs) do
    local fa, bad = count({ n }, function(c) return c[n] >= v end, first)
    if fa > bad * 0.02 then break end
    best = v
  end
  limits[n] = way[2] == 'think' and 1 or best
end
local function half(names) return function(c) for _, n in ipairs(names) do if c[n] < (bare(n) and limits[n] or 0.5) then return false end end return true end end
local function strict(names) return function(c) for _, n in ipairs(names) do if c[n] < limits[n] then return false end end return true end end
-- How often a word that fits has more than one that does not, in the same gap.
local function order(n, of)
  local won, pairs_ = 0, 0
  for _, a in ipairs(cases) do
    if a.good and a[n] and of(a) then
      for _, b in ipairs(cases) do
        if b.g == a.g and not b.good and b[n] then pairs_ = pairs_ + 1 won = won + (a[n] > b[n] and 1 or a[n] == b[n] and 0.5 or 0) end
      end
    end
  end
  return won, pairs_
end

if wrong then
  for _, c in ipairs(cases) do
    local p = c[wrong]
    if p and (p >= (bare(wrong) and limits[wrong] or 0.5)) ~= c.good then print(('%s %s %.2f  %s  [%s] %s'):format(c.g.lang, c.sort, p, c.w, c.g.seed, c.g.text)) end
  end
  return
end

local function pc(a, b) return b == 0 and '   - ' or ('%4.0f%%'):format(100 * a / b) end
local function table_(title, of)
  local f, b, r, g = count({}, function() return true end, of)
  print(('\n%s: %d that fit, %d that do not'):format(title, g, b))
  print('| way | wrong accepts, at one half | wrong refusals | wrong accepts, strict | wrong refusals | in the right order |\n|---|---|---|---|---|---|')
  local function row(name, names)
    local a, b1, c, d = count(names, half(names), of)
    local e, f1, g1, h = count(names, strict(names), of)
    local plain = #names == 1 and bare(names[1])
    print(('| %s | %s | %s | %s | %s | %s |'):format(name, plain and '-' or pc(a, b1), plain and '-' or pc(c, d), pc(e, f1), pc(g1, h), #names == 1 and pc(order(names[1], of)) or ''))
  end
  for _, way in ipairs(ways) do row(way[1], { way[1] }) end
  for _, x in ipairs(all) do row(x[1], x[2]) end
end
table_('HALF KEPT APART', apart)
if #langs > 1 then for _, l in ipairs(langs) do table_('HALF KEPT APART, ' .. l, function(c) return c.g.apart and c.g.lang == l end) end end

print('\nBY KIND, all answers, at one half: how many were judged rightly')
local sorts = { '=', '+', '~', '-', 'g', 'x', '0' }
print('| way | ' .. table.concat(sorts, ' | ') .. ' |\n|---|' .. ('---|'):rep(#sorts))
local function kinds(name, names, lang)
  local t, pass = {}, half(names)
  for i, s in ipairs(sorts) do
    local fa, bad, fr, good = count(names, pass, function(c) return c.sort == s and (not lang or c.g.lang == lang) end)
    t[i] = pc(bad + good - fa - fr, bad + good) .. (' (%d)'):format(bad + good)
  end
  print(('| %s | %s |'):format(name, table.concat(t, ' | ')))
end
for _, way in ipairs(ways) do kinds(way[1], { way[1] }) end
for _, x in ipairs(all) do kinds(x[1], x[2]) end
for _, l in ipairs(langs) do kinds('shots+split 14b, ' .. l, { 'shots 14b', 'split 14b' }, l) end
