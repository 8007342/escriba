-- Minimal JSON decode/encode for the reference-stroke tools (Lua 5.4).
-- decode: objects -> tables with string keys, arrays -> sequences (with
-- field n), null -> json.null. encode: deterministic (sorted keys), arrays
-- detected by a sequence or by the __array metatable marker.
local json = {}
json.null = setmetatable({}, { __tostring = function() return "null" end })
local ARRAY = { __array = true }
function json.array(t) return setmetatable(t or {}, ARRAY) end

local function err(s, i, msg) error(("json: %s at %d near %q"):format(msg, i, s:sub(i, i + 20)), 0) end
local function ws(s, i) return s:find("[^ \t\r\n]", i) or #s + 1 end

local decode_value
local function decode_string(s, i)
  local out, j = {}, i + 1
  while true do
    local c = s:sub(j, j)
    if c == "" then err(s, i, "unterminated string") end
    if c == '"' then return table.concat(out), j + 1 end
    if c == "\\" then
      local e = s:sub(j + 1, j + 1)
      local map = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
      if map[e] then out[#out + 1] = map[e]; j = j + 2
      elseif e == "u" then
        local cp = tonumber(s:sub(j + 2, j + 5), 16); j = j + 6
        if cp >= 0xD800 and cp <= 0xDBFF and s:sub(j, j + 1) == "\\u" then
          local lo = tonumber(s:sub(j + 2, j + 5), 16)
          cp = 0x10000 + (cp - 0xD800) * 0x400 + (lo - 0xDC00); j = j + 6
        end
        out[#out + 1] = utf8.char(cp)
      else err(s, j, "bad escape") end
    else
      local k = s:find('["\\]', j) or #s + 1
      out[#out + 1] = s:sub(j, k - 1); j = k
    end
  end
end

function decode_value(s, i)
  i = ws(s, i)
  local c = s:sub(i, i)
  if c == "{" then
    local t = {}; i = ws(s, i + 1)
    if s:sub(i, i) == "}" then return t, i + 1 end
    while true do
      if s:sub(i, i) ~= '"' then err(s, i, "expected key") end
      local k; k, i = decode_string(s, i); i = ws(s, i)
      if s:sub(i, i) ~= ":" then err(s, i, "expected ':'") end
      t[k], i = decode_value(s, i + 1); i = ws(s, i)
      local d = s:sub(i, i)
      if d == "}" then return t, i + 1 elseif d ~= "," then err(s, i, "expected ',' or '}'") end
      i = ws(s, i + 1)
    end
  elseif c == "[" then
    local t = json.array({}); i = ws(s, i + 1)
    if s:sub(i, i) == "]" then return t, i + 1 end
    while true do
      t[#t + 1], i = decode_value(s, i); i = ws(s, i)
      local d = s:sub(i, i)
      if d == "]" then return t, i + 1 elseif d ~= "," then err(s, i, "expected ',' or ']'") end
      i = i + 1
    end
  elseif c == '"' then return decode_string(s, i)
  elseif s:sub(i, i + 3) == "true" then return true, i + 4
  elseif s:sub(i, i + 4) == "false" then return false, i + 5
  elseif s:sub(i, i + 3) == "null" then return json.null, i + 4
  else
    local num = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
    if not num or num == "" then err(s, i, "unexpected character") end
    return tonumber(num), i + #num
  end
end

function json.decode(s)
  local v, i = decode_value(s, 1)
  i = ws(s, i)
  if i <= #s then err(s, i, "trailing data") end
  return v
end

local function is_array(t)
  if getmetatable(t) == ARRAY then return true end
  if next(t) == nil then return false end
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  return n == #t
end

local function enc_string(s)
  return '"' .. s:gsub('[%c"\\]', function(c)
    local map = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
    return map[c] or ("\\u%04x"):format(c:byte())
  end) .. '"'
end

local function enc(v, out)
  local tv = type(v)
  if v == json.null or v == nil then out[#out + 1] = "null"
  elseif tv == "boolean" then out[#out + 1] = tostring(v)
  elseif tv == "number" then
    if math.type(v) == "integer" then out[#out + 1] = tostring(v)
    else out[#out + 1] = (("%.4f"):format(v):gsub("0+$", ""):gsub("%.$", "")) end
  elseif tv == "string" then out[#out + 1] = enc_string(v)
  elseif is_array(v) then
    out[#out + 1] = "["
    for i, x in ipairs(v) do if i > 1 then out[#out + 1] = "," end; enc(x, out) end
    out[#out + 1] = "]"
  else
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys)
    out[#out + 1] = "{"
    for i, k in ipairs(keys) do
      if i > 1 then out[#out + 1] = "," end
      out[#out + 1] = enc_string(k); out[#out + 1] = ":"; enc(v[k], out)
    end
    out[#out + 1] = "}"
  end
end

function json.encode(v) local out = {}; enc(v, out); return table.concat(out) end
return json
