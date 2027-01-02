#!/usr/bin/env lua
-- How often a model is right about the hand-made answers in trial/.
--   lua tool/scribbles/also/trial.lua [LANG ...]            asks what was not asked yet, and prints the tables
--   lua tool/scribbles/also/trial.lua --wrong WAY [LANG..]  the answers it judges wrongly
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. package.path
local judges = require('judges')
local langs, wrong = {}, nil
do local i = 1 while arg[i] do if arg[i] == '--wrong' then i = i + 1 wrong = arg[i] else langs[#langs + 1] = arg[i] end i = i + 1 end end
if #langs == 0 then langs = { 'en', 'es', 'fr', 'ar', 'ko' } end

local cases = {}
for _, lang in ipairs(langs) do
  local g, n = nil, 0
  for line in io.lines(here .. '/trial/' .. lang .. '.txt') do
    if line:sub(1, 1) == '@' then
      n = n + 1
      g = { lang = lang, apart = n % 2 == 0 }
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
  { 'split 14b', 'split', L }, { 'think 14b', 'think', L },
  { 'plain 7b', 'plain', M7 }, { 'shots 7b', 'shots', M7 }, { 'split 7b', 'split', M7 },
  { 'plain 3b', 'plain', S }, { 'shots 3b', 'shots', S }, { 'split 3b', 'split', S },
  { 'plain 0.5b', 'plain', XS }, { 'shots 0.5b', 'shots', XS },
  { 'words bge-m3', 'words', 'bge-m3' }, { 'texts bge-m3', 'texts', 'bge-m3' },
  { 'words qwen3-e', 'words', 'qwen3-embedding:4b' }, { 'texts qwen3-e', 'texts', 'qwen3-embedding:4b' },
}
local began = os.time()
for _, way in ipairs(ways) do
  for i, c in ipairs(cases) do c[way[1]] = judges[way[2]](way[3], c.g, c.w) end
  io.stderr:write(('%s done, %d s\n'):format(way[1], os.time() - began))
end
-- Several that must all agree: each measured by its own limit.
local all = {
  { 'shots+split 14b', { 'shots 14b', 'split 14b' } },
  { 'shots 14b+7b', { 'shots 14b', 'shots 7b' } },
  { 'shots+split 14b, shots 7b', { 'shots 14b', 'split 14b', 'shots 7b' } },
  { 'shots+split+think 14b', { 'shots 14b', 'split 14b', 'think 14b' } },
  { 'shots+split 14b, texts', { 'shots 14b', 'split 14b', 'texts bge-m3' } },
}

local function count(pass, apart)
  local fa, bad, fr, good = 0, 0, 0, 0
  for _, c in ipairs(cases) do
    if apart == nil or c.g.apart == apart then
      if c.good then good = good + 1 if not pass(c) then fr = fr + 1 end
      else bad = bad + 1 if pass(c) then fa = fa + 1 end end
    end
  end
  return fa, bad, fr, good
end
-- The lowest limit with at most one wrong accept in fifty, on the first half.
local limits = {}
for _, way in ipairs(ways) do
  local vs, best = {}, 1.01
  for _, c in ipairs(cases) do vs[#vs + 1] = c[way[1]] end
  table.sort(vs, function(a, b) return a > b end)
  for _, v in ipairs(vs) do
    local fa, bad = count(function(c) return c[way[1]] >= v end, false)
    if fa > bad * 0.02 then break end
    best = v
  end
  limits[way[1]] = best
end
local embeds = function(n) return n:find('^words') or n:find('^texts') end
local function pc(a, b) return ('%5.1f%%'):format(100 * a / math.max(1, b)) end

if wrong then
  for _, c in ipairs(cases) do
    local p = c[wrong]
    if (p >= 0.5) ~= c.good then print(('%s %s %.2f  %s  [%s] %s'):format(c.g.lang, c.sort, p, c.w, c.g.seed, c.g.text)) end
  end
  return
end
print(('%d answers, of them %d that fit'):format(#cases, select(4, count(function() return true end))))
print('\nON THE HALF KEPT APART: wrong accepts, wrong refusals; at one half, and at the limit set on the other half')
local function row(name, half, strict)
  local a, b, c, d = count(half, true)
  local e, f, g, h = count(strict, true)
  print(('| %-26s | %s | %s | %s | %s |'):format(name, half and pc(a, b) or '', pc(c, d), pc(e, f), pc(g, h)))
end
for _, way in ipairs(ways) do
  local n = way[1]
  row(n, function(c) return c[n] >= (embeds(n) and limits[n] or 0.5) end, function(c) return c[n] >= limits[n] end)
end
for _, x in ipairs(all) do
  row(x[1], function(c) for _, n in ipairs(x[2]) do if c[n] < (embeds(n) and 0.8 or 0.5) then return false end end return true end,
    function(c) for _, n in ipairs(x[2]) do if c[n] < limits[n] then return false end end return true end)
end
print('\nBY KIND, all answers, at one half: how many were judged RIGHTLY')
local sorts = { '=', '+', '~', '-', 'g', 'x', '0' }
local function kinds(name, pass, lang)
  local t = {}
  for i, s in ipairs(sorts) do
    local n, ok = 0, 0
    for _, c in ipairs(cases) do if c.sort == s and (not lang or c.g.lang == lang) then n = n + 1 if pass(c) == c.good then ok = ok + 1 end end end
    t[i] = ('%3.0f%% (%d)'):format(100 * ok / math.max(1, n), n)
  end
  print(('| %-26s | %s |'):format(name, table.concat(t, ' | ')))
end
for _, n in ipairs { 'plain 14b', 'shots 14b', 'split 14b', 'think 14b', 'shots 7b', 'shots 3b', 'shots 0.5b' } do kinds(n, function(c) return c[n] >= 0.5 end) end
for _, x in ipairs(all) do kinds(x[1], function(c) for _, n in ipairs(x[2]) do if c[n] < (embeds(n) and 0.8 or 0.5) then return false end end return true end) end
for _, l in ipairs(langs) do kinds('shots+split 14b, ' .. l, function(c) return c['shots 14b'] >= 0.5 and c['split 14b'] >= 0.5 end, l) end
