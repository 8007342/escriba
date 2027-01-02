#!/usr/bin/env lua
-- Proposes other words for the gaps nobody has looked at yet, and judges them
-- by the best way found (docs/research/open-answers.md). What it prints is to
-- be read by a person; what is kept goes into docs/research/scribbles/also/
-- by hand.
--
--   lua tool/scribbles/also/propose.lua LANG [--content DIR] [--all] [--most N]
--   lua tool/scribbles/also/propose.lua LANG [--content DIR] --listed
--
-- --content: the writers' files of another worktree. --all: also those already
-- looked at. --most: stop after N gaps. Answers are kept (ask.lua), so a
-- second run only asks what is new, and a run that was stopped goes on.
-- --listed: judges the words of the writer's file instead, and prints those the
-- model would refuse: the ones to read twice.
-- Prints for each gap: its id and word, the sentence, what passed and, after
-- "no:", what did not, each with the lowest of its marks.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. package.path
local ask, gaps, judges = require('ask'), require('gaps'), require('judges')
local txt = require('text')
local L = 'qwen2.5:14b'
local lang, content, all, most, listed = nil, nil, false, math.huge, false
do
  local i = 1
  while arg[i] do
    if arg[i] == '--content' then i = i + 1 content = arg[i]
    elseif arg[i] == '--all' then all = true
    elseif arg[i] == '--listed' then listed = true
    elseif arg[i] == '--most' then i = i + 1 most = tonumber(arg[i])
    else lang = arg[i] end
    i = i + 1
  end
end
assert(lang and judges.names[lang], 'which language?')

local function candidates(g)
  local out, seen = {}, { [g.seed:lower()] = true }
  local inText = {}
  for _, w in ipairs(txt.words(g.text)) do inText[w] = true end
  local function take(s)
    for line in (s .. '\n'):gmatch('(.-)\n') do
      local w = line:gsub('^[%s%d%.%-%*•)]+', ''):gsub('%s*[%(:—–].*$', ''):gsub('["«»“”%.,!。]', ''):gsub('^%s+', ''):gsub('%s+$', '')
      local n = #txt.words(w)
      if n >= 1 and n <= (g.seed:find(' ') and 3 or 1) and not w:find(' ') == not g.seed:find(' ') and not seen[w:lower()] and not inText[w:lower()] and utf8.len(w) and utf8.len(w) <= 16 then
        seen[w:lower()] = true
        -- At the start of a sentence, a capital.
        out[#out + 1] = w
      end
    end
  end
  local name = judges.names[lang]
  take(ask.say(L, { { 'user', ('%s text with a gap: "%s"\nThe missing word is "%s". List up to 10 other %s words that could stand in the gap so that the text stays correct, natural and means nearly the same: synonyms first, in exactly the form needed there. One word on each line, nothing else.')
    :format(name, g.text:gsub('{}', '____'), g.seed, name) } }, 90))
  take(ask.say(L, { { 'user', ('"%s"\nWhat else could a native speaker of %s write in the gap, when the rest of the text stays as it is? Up to 8 single words, each in the right form, one on each line, nothing else.')
    :format(g.text:gsub('{}', '____'), name) } }, 80))
  return out
end

local list, _ = gaps.read(lang, content)
local _, done = gaps.lists(lang)
local function mark(g, w)
  local p = judges.shots(L, g, w)
  return p >= 0.5 and math.min(p, judges.split(L, g, w)) or p
end
local n = 0
if listed then
  local of = 0
  for _, g in ipairs(list) do
    for _, w in ipairs(done[g.id] and done[g.id].seed == g.seed and done[g.id].words or {}) do
      local p = mark(g, w)
      of = of + 1
      if p < 0.5 then n = n + 1 print(('%.2f %s %s: %s'):format(p, g.id, w, (g.text:gsub('\n', ' / '):gsub('{}', '[' .. g.seed:gsub('%%', '%%%%') .. ']')))) end
    end
  end
  io.stderr:write(('%s: %d of %d words refused\n'):format(lang, n, of))
  return
end
for _, g in ipairs(list) do
  local old = done[g.id]
  if not g.exact and (all or not old or old.seed ~= g.seed) and n < most then
    n = n + 1
    local yes, no = {}, {}
    for _, w in ipairs(candidates(g)) do
      local p = mark(g, w)
      local t = p >= 0.5 and yes or no
      t[#t + 1] = ('%s %.2f'):format(w, p)
    end
    print(('%s %s\n    [%s] %s\n    %s\n    no: %s'):format(g.id, g.seed, g.kind, (g.title and '<' .. g.title .. '> ' or '') .. g.text:gsub('\n', ' / '), table.concat(yes, ', '), table.concat(no, ', ')))
    io.stdout:flush()
  end
end
io.stderr:write(('%s: %d gaps looked at\n'):format(lang, n))
