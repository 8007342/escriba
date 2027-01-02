#!/usr/bin/env lua
-- What near_test.dart wrote, as tables.
--   lua tool/scribbles/also/near.lua [--pairs] build/near-ko.jsonl ...
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/../../content/?.lua;' .. package.path
local json = require('json')
local pairs_ = false
if arg[1] == '--pairs' then pairs_ = true table.remove(arg, 1) end
for _, path in ipairs(arg) do
  local t, pair, lang = {}, {}, nil
  local function add(row, amount, hit)
    local k = row .. (amount == 0 and '|tidy' or '|careless')
    t[k] = t[k] or { 0, 0 }
    t[k][1], t[k][2] = t[k][1] + (hit and 1 or 0), t[k][2] + 1
  end
  -- How the app would take the ink: the best plainly passing word, else the first readable.
  for line in io.lines(path) do
    local r = json.decode(line)
    lang = r[1]
    local kind, of, written, from, to, amount, judged = r[3], r[4], r[5], r[6], r[7], r[8], r[9]
    local own, plainAny, readAny, firstPlain, firstRead
    for i, j in ipairs(judged) do
      if j[1] == of then own = j end
      if j[2] and i > 1 then plainAny = true end
      if j[3] and i > 1 then readAny = true end
    end
    local first = judged[1]
    firstPlain, firstRead = first[2], first[3]
    local what = (from == '' and 'right ' or 'slip ') .. kind
    add(what .. ', own word, plain', amount, own[2])
    add(what .. ', own word, readable', amount, own[3])
    if kind == 'asked' then
      add(what .. ', lists too, plain', amount, firstPlain or plainAny)
      add(what .. ', lists too, readable', amount, firstRead or readAny)
    else
      add(what .. ', whole list, plain', amount, firstPlain or plainAny)
      add(what .. ', whole list, readable', amount, firstRead or readAny)
      add(what .. ', others plain only', amount, firstRead or plainAny)
    end
    if from ~= '' then
      local k = from .. ' written ' .. to
      pair[k] = pair[k] or { 0, 0, 0 }
      pair[k][1], pair[k][2], pair[k][3] = pair[k][1] + (own[2] and 1 or 0), pair[k][2] + (own[3] and 1 or 0), pair[k][3] + 1
    end
  end
  print('\n' .. lang)
  local names = {}
  for k in pairs(t) do names[#names + 1] = k end
  table.sort(names)
  for _, k in ipairs(names) do print(('%-46s %5.1f%%  (%d of %d)'):format(k, 100 * t[k][1] / t[k][2], t[k][1], t[k][2])) end
  if pairs_ then
    local l = {}
    for k, v in pairs(pair) do l[#l + 1] = { k, v } end
    table.sort(l, function(a, b) local x, y = a[2][2] / a[2][3], b[2][2] / b[2][3] if x ~= y then return x > y end return a[1] < b[1] end)
    print('asked for, written: accepted plainly / at all, of')
    for _, x in ipairs(l) do print(('%-20s %3.0f%% / %3.0f%%  of %d'):format(x[1], 100 * x[2][1] / x[2][3], 100 * x[2][2] / x[2][3], x[2][3])) end
  end
end
