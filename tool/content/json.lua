-- Small JSON decoder/encoder for the content tools (no external rocks needed).
-- Decoding keeps JSON null as M.null and marks arrays with M.ARRAY so that
-- empty arrays survive a round trip. Encoding is deterministic: object keys
-- follow M.order(...) first, then sort alphabetically.
local M = {}

M.null = setmetatable({}, { __tostring = function() return 'null' end, __name = 'json.null' })
M.ARRAY = { __name = 'json.array' }

function M.arr(t) return setmetatable(t or {}, M.ARRAY) end
function M.isarray(t) return getmetatable(t) == M.ARRAY end

---------------------------------------------------------------- decoding
local function decode_error(src, pos, msg)
  local line, col = 1, 1
  for i = 1, pos - 1 do
    if src:sub(i, i) == '\n' then line, col = line + 1, 1 else col = col + 1 end
  end
  error(string.format('JSON parse error at line %d col %d: %s', line, col, msg), 0)
end

local function utf8char(cp) return utf8.char(cp) end

function M.decode(src)
  local pos = 1
  local function ws()
    pos = src:find('[^ \t\r\n]', pos) or (#src + 1)
  end
  local value
  local function str()
    pos = pos + 1 -- opening quote
    local buf = {}
    while true do
      local s, e = src:find('[\\"]', pos)
      if not s then decode_error(src, pos, 'unterminated string') end
      buf[#buf + 1] = src:sub(pos, s - 1)
      if src:sub(s, s) == '"' then pos = e + 1 break end
      local c = src:sub(s + 1, s + 1)
      local map = { ['"'] = '"', ['\\'] = '\\', ['/'] = '/', b = '\b', f = '\f', n = '\n', r = '\r', t = '\t' }
      if map[c] then buf[#buf + 1] = map[c]; pos = s + 2
      elseif c == 'u' then
        local hex = src:sub(s + 2, s + 5)
        local cp = tonumber(hex, 16) or decode_error(src, s, 'bad \\u escape')
        pos = s + 6
        if cp >= 0xD800 and cp <= 0xDBFF and src:sub(pos, pos + 1) == '\\u' then
          local lo = tonumber(src:sub(pos + 2, pos + 5), 16)
          if lo and lo >= 0xDC00 and lo <= 0xDFFF then
            cp = 0x10000 + ((cp - 0xD800) << 10) + (lo - 0xDC00)
            pos = pos + 6
          end
        end
        buf[#buf + 1] = utf8char(cp)
      else decode_error(src, s, 'bad escape') end
    end
    return table.concat(buf)
  end
  local function num()
    local s, e = src:find('^-?%d+%.?%d*[eE]?[-+]?%d*', pos)
    if not s then decode_error(src, pos, 'bad number') end
    local text = src:sub(s, e)
    pos = e + 1
    return math.tointeger(tonumber(text)) or tonumber(text)
  end
  function value()
    ws()
    local c = src:sub(pos, pos)
    if c == '{' then
      pos = pos + 1
      local obj = {}
      ws()
      if src:sub(pos, pos) == '}' then pos = pos + 1 return obj end
      while true do
        ws()
        if src:sub(pos, pos) ~= '"' then decode_error(src, pos, 'expected key') end
        local k = str()
        ws()
        if src:sub(pos, pos) ~= ':' then decode_error(src, pos, 'expected ":"') end
        pos = pos + 1
        obj[k] = value()
        ws()
        local d = src:sub(pos, pos)
        pos = pos + 1
        if d == '}' then return obj end
        if d ~= ',' then decode_error(src, pos - 1, 'expected "," or "}"') end
      end
    elseif c == '[' then
      pos = pos + 1
      local arr = M.arr({})
      ws()
      if src:sub(pos, pos) == ']' then pos = pos + 1 return arr end
      while true do
        arr[#arr + 1] = value()
        ws()
        local d = src:sub(pos, pos)
        pos = pos + 1
        if d == ']' then return arr end
        if d ~= ',' then decode_error(src, pos - 1, 'expected "," or "]"') end
      end
    elseif c == '"' then return str()
    elseif src:sub(pos, pos + 3) == 'true' then pos = pos + 4 return true
    elseif src:sub(pos, pos + 4) == 'false' then pos = pos + 5 return false
    elseif src:sub(pos, pos + 3) == 'null' then pos = pos + 4 return M.null
    elseif c:match('[-%d]') then return num()
    else decode_error(src, pos, 'unexpected character ' .. string.format('%q', c)) end
  end
  local v = value()
  ws()
  if pos <= #src then decode_error(src, pos, 'trailing data') end
  return v
end

function M.read(path)
  local f, err = io.open(path, 'r')
  if not f then error(err, 0) end
  local s = f:read('a')
  f:close()
  local ok, v = pcall(M.decode, s)
  if not ok then error(path .. ': ' .. v, 0) end
  return v
end

---------------------------------------------------------------- encoding
local ORDER = {}
function M.order(list) ORDER = {} for i, k in ipairs(list) do ORDER[k] = i end end

local function esc(s)
  return '"' .. s:gsub('[%c"\\]', function(c)
    local map = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\t'] = '\\t', ['\r'] = '\\r' }
    return map[c] or string.format('\\u%04x', c:byte())
  end) .. '"'
end

local function looks_array(t)
  if M.isarray(t) then return true end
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
    if math.type(v) == 'integer' then out[#out + 1] = string.format('%d', v)
    elseif v == math.floor(v) and math.abs(v) < 2^53 then out[#out + 1] = string.format('%d', math.tointeger(v))
    else out[#out + 1] = string.format('%.17g', v) end
  elseif tv == 'boolean' then out[#out + 1] = tostring(v)
  elseif tv == 'table' then
    local pad, pad2 = string.rep('  ', ind), string.rep('  ', ind + 1)
    if looks_array(v) then
      if #v == 0 then out[#out + 1] = '[]' return end
      local simple = true
      for _, x in ipairs(v) do if type(x) == 'table' and x ~= M.null then simple = false end end
      if simple then
        local parts = {}
        for _, x in ipairs(v) do local o = {} enc(x, 0, o) parts[#parts + 1] = table.concat(o) end
        local line = '[' .. table.concat(parts, ', ') .. ']'
        if #line < 120 then out[#out + 1] = line return end
      end
      out[#out + 1] = '[\n'
      for i, x in ipairs(v) do
        out[#out + 1] = pad2; enc(x, ind + 1, out)
        out[#out + 1] = (i < #v) and ',\n' or '\n'
      end
      out[#out + 1] = pad .. ']'
    else
      local keys = {}
      for k in pairs(v) do keys[#keys + 1] = k end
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

function M.encode(v) local out = {} enc(v, 0, out) return table.concat(out) .. '\n' end

function M.write(path, v)
  local f = assert(io.open(path, 'w'))
  f:write(M.encode(v))
  f:close()
end

return M
