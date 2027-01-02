-- How good the judges are, on the pairs of gold.txt whose answer is known.
--   lua tool/i18n/measure.lua [en-es en-fr ...]     (none: all)
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. here .. '/../content/?.lua;' .. package.path
local J = require('judges')

local want = {}
for _, a in ipairs(arg) do want[a] = true end
local sets, al, bl = {}, nil, nil
for line in io.lines(here .. '/gold.txt') do
  if line:match('^@') then al, bl = line:match('^@ (%S+) (%S+)')
  elseif not line:match('^#') and line ~= '' then
    local kind, a, b, topic = line:match('^(.-) | (.-) | (.-) | (.-)$')
    local name = al .. '-' .. bl
    if not next(want) or want[name] then
      if not sets[name] then sets[name] = {} sets[#sets + 1] = name end
      table.insert(sets[name], { al = al, a = a, bl = bl, b = b, topic = topic, ok = kind:match('^ok') ~= nil, kind = kind })
    end
  end
end
-- Mixed, so that a request does not hold only good or only bad ones.
for _, name in ipairs(sets) do
  local function mix(p) local h = 7 for c in J.key(p):gmatch('.') do h = (h * 31 + c:byte()) % 1000003 end return h end
  table.sort(sets[name], function(a, b) return mix(a) < mix(b) end)
end
local all, back = {}, {}
for _, name in ipairs(sets) do for _, p in ipairs(sets[name]) do all[#all + 1] = p back[#back + 1] = J.swap(p) end end

local B, S = 'qwen2.5:14b', 'qwen2.5:7b'
local there = { direct = J.direct(B, all), reason = J.reason(B, all), blind = J.blind(B, all) }
local again = { direct = J.direct(B, back), reason = J.reason(B, back), blind = J.blind(B, back) }
-- SMALL=1: the small model too. Not while somebody else holds the big one: both do not fit.
local small = os.getenv('SMALL') and { direct = J.direct(S, all), reason = J.reason(S, all) } or { direct = {}, reason = {} }
local none = setmetatable({}, { __index = function() return { cos = 1 } end })
local bge, qwen = J.near('bge-m3', all), os.getenv('SMALL') and J.near('qwen3-embedding:4b', all) or none

local function wrong(t) return function(p) return J.accuses(t[J.key(p)], p.b) end end
local function wrongBack(t) return function(p) return J.accuses(t[J.key(J.swap(p))], p.a) end end
local function missing(p) return not J.found(there.blind[J.key(p)], p.b) end
local function missingBack(p) return not J.found(again.blind[J.key(J.swap(p))], p.a) end
local function far(t, x) return function(p) return t[J.key(p)].cos < x end end
local d, r, db, rb = wrong(there.direct), wrong(there.reason), wrongBack(again.direct), wrongBack(again.reason)
local sd, sr = wrong(small.direct), wrong(small.reason)
local function any(...) local f = { ... } return function(p) for _, x in ipairs(f) do if x(p) then return true end end return false end end
local function votes(n, ...) local f = { ... } return function(p) local c = 0 for _, x in ipairs(f) do if x(p) then c = c + 1 end end return c >= n end end

local judges = {
  { 'direct 14b', d }, { 'direct 14b, back', db }, { 'reason 14b', r }, { 'reason 14b, back', rb },
  { 'direct 7b', sd }, { 'reason 7b', sr }, { 'blind 14b', missing }, { 'blind 14b, back', missingBack },
  { 'near bge-m3 < .6', far(bge, .6) }, { 'near bge-m3 < .7', far(bge, .7) }, { 'near qwen3 < .6', far(qwen, .6) }, { 'near qwen3 < .7', far(qwen, .7) },
  { 'direct or direct back', any(d, db) }, { 'direct or reason', any(d, r) }, { 'all four prompts, any', any(d, r, db, rb) },
  { 'all four prompts, two', votes(2, d, r, db, rb) }, { 'blind both ways miss', votes(2, missing, missingBack) },
  { 'any prompt or both blind', any(d, r, db, rb, votes(2, missing, missingBack)) },
  { 'two of prompts and blind', votes(2, d, r, db, rb, missing, missingBack) },
}
for _, name in ipairs(sets) do
  local bad, good = 0, 0
  for _, p in ipairs(sets[name]) do if p.ok then good = good + 1 else bad = bad + 1 end end
  print(('\n%s: errors found of %d, good pairs accused of %d'):format(name, bad, good))
  for _, j in ipairs(judges) do
    local hit, acc = 0, 0
    for _, p in ipairs(sets[name]) do if j[2](p) then if p.ok then acc = acc + 1 else hit = hit + 1 end end end
    print(('  %-32s %3d  %3d%%   %3d  %3d%%'):format(j[1], hit, 100 * hit // bad, acc, 100 * acc // good))
  end
end
if os.getenv('SHOW') then
  for _, name in ipairs(sets) do for _, p in ipairs(sets[name]) do
    local t = {}
    for i, f in ipairs({ d, r, db, rb, missing, missingBack }) do t[i] = f(p) and 'x' or '.' end
    print(name, table.concat(t), p.kind, p.a, p.b, p.topic, ('%.2f'):format(bge[J.key(p)].cos))
  end end
end
