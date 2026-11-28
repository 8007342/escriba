-- Minimal pretty JSON encoder with preferred key ordering.
local M = {}

local ORDER = {}
function M.order(list) ORDER = {} for i, k in ipairs(list) do ORDER[k] = i end end

local function esc(s)
  return '"' .. s:gsub('[%c"\\]', function(c)
    local map = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\t'] = '\\t', ['\r'] = '\\r' }
    return map[c] or string.format('\\u%04x', c:byte())
  end) .. '"'
end

local function isarray(t)
  if t.__array then return true end
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  if n == 0 then return false end
  for i = 1, n do if t[i] == nil then return false end end
  return true
end

local function enc(v, ind, out)
  local tv = type(v)
  if v == M.null then out[#out + 1] = 'null'
  elseif tv == 'string' then out[#out + 1] = esc(v)
  elseif tv == 'number' then
    out[#out + 1] = (math.type(v) == 'integer' or v == math.floor(v)) and string.format('%d', v) or tostring(v)
  elseif tv == 'boolean' then out[#out + 1] = tostring(v)
  elseif tv == 'table' then
    local pad, pad2 = string.rep('  ', ind), string.rep('  ', ind + 1)
    if isarray(v) then
      if #v == 0 then out[#out + 1] = '[]' return end
      -- short arrays of scalars on one line
      local simple = true
      for _, x in ipairs(v) do if type(x) == 'table' then simple = false end end
      if simple and #v <= 40 then
        local parts = {}
        for _, x in ipairs(v) do local o = {} enc(x, 0, o) parts[#parts + 1] = table.concat(o) end
        local line = '[' .. table.concat(parts, ', ') .. ']'
        if #line < 160 then out[#out + 1] = line return end
      end
      out[#out + 1] = '[\n'
      for i, x in ipairs(v) do
        out[#out + 1] = pad2; enc(x, ind + 1, out)
        out[#out + 1] = (i < #v) and ',\n' or '\n'
      end
      out[#out + 1] = pad .. ']'
    else
      local keys = {}
      for k in pairs(v) do if k ~= '__array' then keys[#keys + 1] = k end end
      if #keys == 0 then out[#out + 1] = '{}' return end
      table.sort(keys, function(a, b)
        local oa, ob = ORDER[a] or 1e9, ORDER[b] or 1e9
        if oa ~= ob then return oa < ob end
        return tostring(a) < tostring(b)
      end)
      out[#out + 1] = '{\n'
      for i, k in ipairs(keys) do
        out[#out + 1] = pad2 .. esc(tostring(k)) .. ': '
        enc(v[k], ind + 1, out)
        out[#out + 1] = (i < #keys) and ',\n' or '\n'
      end
      out[#out + 1] = pad .. '}'
    end
  else error('cannot encode ' .. tv) end
end

M.null = setmetatable({}, { __tostring = function() return 'null' end })
function M.arr(t) t = t or {} t.__array = true return t end

function M.encode(v) local out = {} enc(v, 0, out) return table.concat(out) .. '\n' end

function M.write(path, v)
  local f = assert(io.open(path, 'w')) f:write(M.encode(v)) f:close()
end

M.OUT = '/home/forge/.cache/tillandsias-project/tmp/claude-1000/-home-forge-src-escriba/e61fe680-8474-495a-9fab-3a6001c65947/scratchpad/content/'
return M
