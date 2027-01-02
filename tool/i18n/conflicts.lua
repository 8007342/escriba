-- One word with two meanings, and one meaning that asks for two words.
--   lua tool/i18n/conflicts.lua [LANG ...]     (none: all; no model needed)
-- Notes in brackets count: "bank (river)" and "bank (money)" are no conflict.
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/?.lua;' .. here .. '/../content/?.lua;' .. package.path
local pairs_ = require('pairs').all()
local want = {}
for _, a in ipairs(arg) do want[a] = true end

local function plain(s) return (s:gsub('%s*%b()', ''):gsub('^to ', '')):lower() end
-- Two meanings agree when they share a word: "fish" and "fish, pez".
local function parts(s)
  local t = {}
  for p in (s:lower() .. ','):gmatch('%s*(.-)%s*[,;/]') do if p ~= '' then t[p] = true end end
  return t
end
local function agree(a, b) b = parts(b) for p in pairs(parts(a)) do if b[p] then return true end end return false end

local function report(title, from, fromLang, to, toLang, keep)
  local by, order = {}, {}
  for _, p in ipairs(pairs_) do
    local a, al, b, bl = p[from], p[fromLang], p[to], p[toLang]
    if (not next(want) or want[p.al] or want[p.bl]) and keep(p) then
      local k = al .. '\t' .. bl .. '\t' .. (from == 'a' and plain(a) or a:lower())
      if not by[k] then by[k] = {} order[#order + 1] = k end
      local new = true
      for _, o in ipairs(by[k]) do if agree(o.text, b) then new = false end end
      if new then table.insert(by[k], { text = b, at = p.at }) end
    end
  end
  table.sort(order)
  print('\n## ' .. title)
  for _, k in ipairs(order) do
    if #by[k] > 1 then
      local t = {}
      for i, o in ipairs(by[k]) do t[i] = o.text .. ' [' .. o.at:match('^[^,]*') .. ']' end
      print(k:gsub('\t', ' ', 1):gsub('\t', ': ') .. ' = ' .. table.concat(t, ' | '))
    end
  end
end
report('One word, two meanings', 'a', 'al', 'b', 'bl', function() return true end)
report('One meaning asks for two words', 'b', 'bl', 'a', 'al', function(p) return p.al == 'en' or p.bl == 'en' end)
