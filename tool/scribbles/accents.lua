-- The small drawings of idle hands (docs/research/scribbles/accents): reads the
-- two lists and their SVGs. picked.txt holds what was traced, idle.txt what
-- idle.lua drew. A line: [cell] id names @taught words !moods ~
local M = {}

local function split(s) local t = {} for w in s:gmatch('[^,]+') do t[#t + 1] = w end return t end

-- { id, group, names, items, moods, alike }, in the lists' order.
function M.list(dir, slurp)
  local out, seen = {}, {}
  for _, name in ipairs { 'picked.txt', 'idle.txt' } do
    local group
    for line in (slurp(dir .. '/' .. name) or error('no ' .. name, 0)):gmatch('[^\n]+') do
      local g = line:match('^%[(%a+)%]$')
      if g then group = g
      elseif not line:match('^#') then
        local alike = line:find(' ~$') ~= nil
        line = line:gsub(' ~$', '')
        local moods = line:match(' !([%a,]+)')
        local items = line:match(' @([%w_.,]+)')
        local id, names = line:gsub(' [@!][%w_.,]+', ''):match('^%S+ (%S+) (.+)$')
        if not id or seen[id] or not group then error(name .. ': ' .. line, 0) end
        seen[id] = true
        out[#out + 1] = { id = id, group = group, names = split(names), items = split(items or ''), moods = split(moods or ''), alike = alike }
      end
    end
  end
  return out
end

-- The share of its box a drawing inks, in hundredths, as the app draws it.
function M.ink(d)
  local sum = 0
  for _, l in ipairs(d.layers) do
    local x, y = 0, 0
    for _, o in ipairs(l.ops) do
      if o[1] ~= 'Z' then
        local u, v = o[#o - 1], o[#o]
        if o[1] ~= 'M' then sum = sum + math.sqrt((u - x) ^ 2 + (v - y) ^ 2) * math.max(l.pen, 7) end
        x, y = u, v
      end
    end
  end
  return math.min(60, math.ceil(100 * sum / (d.box[1] * d.box[2])))
end

return M
