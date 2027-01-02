-- The help under the Scribbles, one group for each sentence and language that
-- explains: { al, bl, id, text, pairs }. The sentence is the sense of its words.
local json = require('json')
local txt = require('text')
local M = {}

function M.all(al, bl)
  local root = os.getenv('ROOT') or '.'
  local shipped, text, ids, out = root .. '/assets/scribbles/', {}, {}, {}
  for _, f in ipairs(txt.sources(root .. '/docs/research/scribbles/content', al, 'jsonl')) do
    for l in f.source:gmatch('[^\r\n]+') do
      local s = json.decode(l)
      text[s.id] = s.text:gsub('{}', function() return s.answer end):gsub('%s*\n%s*', ' / ')
        .. (type(s.title) == 'string' and s.title ~= '' and '   [title: ' .. s.title .. ']' or '')
    end
  end
  for id in io.lines(root .. '/tool/scribbles/ids/' .. al .. '.txt') do ids[#ids + 1] = id end
  for _, row in ipairs(json.read(shipped .. al .. '.' .. bl .. '.json').help) do
    local id = ids[row[1] + 1]
    local g, seen = { al = al, bl = bl, id = id, text = text[id], pairs = {} }, {}
    local function add(a, b)
      if type(b) ~= 'string' or b == '' or b == a or seen[a .. '\t' .. b] then return end
      seen[a .. '\t' .. b] = true
      g.pairs[#g.pairs + 1] = { a, b }
    end
    for _, k in ipairs(row[3]) do add(k[1], k[2]) end
    if type(row[4]) == 'table' and row[4][1] then for _, p in ipairs(row[4][3]) do add(p[1], p[2]) end end
    g.note = type(row[4]) == 'table' and row[4][2] or nil
    if type(row[2]) == 'string' then g.better = row[2] end
    out[#out + 1] = g
  end
  return out
end

return M
