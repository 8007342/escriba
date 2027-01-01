-- The strokes of engraving-strokes.svg as few numbers, for the drawing on the
-- closed cover (INK in web/index.html). Run: lua ink.lua ../engraving-strokes.svg
-- One stroke per line: width, first point, then steps, in the drawing's units.
local f = assert(io.open(arg[1]))
local svg = f:read('a')
f:close()

local function points(d)
  local n, cmd, out = {}, nil, {}
  local x, y = 0, 0
  local function add(px, py) out[#out + 1] = { px, py } end
  local i = 1
  while i <= #d do
    local c = d:match('^[MmCc]', i)
    if c then
      cmd, i, n = c, i + 1, {}
    else
      local s, e = d:find('^[%s,]*[-+]?%d*%.?%d+', i)
      if not s then break end
      n[#n + 1] = tonumber((d:sub(s, e):gsub('[%s,]', '')))
      i = e + 1
      if cmd == 'M' and #n == 2 then
        x, y, n = n[1], n[2], {}
        add(x, y)
      elseif cmd == 'c' and #n == 6 then
        local x0, y0 = x, y
        for k = 1, 16 do
          local t, u = k / 16, 1 - k / 16
          local a, b, g = 3 * u * u * t, 3 * u * t * t, t * t * t
          add(x0 + a * n[1] + b * n[3] + g * n[5], y0 + a * n[2] + b * n[4] + g * n[6])
        end
        x, y, n = x0 + n[5], y0 + n[6], {}
      end
    end
  end
  return out
end

-- Points at even steps of about `step` along the line.
local function even(p, step)
  local len, at = 0, { 0 }
  for i = 2, #p do
    len = len + math.sqrt((p[i][1] - p[i - 1][1]) ^ 2 + (p[i][2] - p[i - 1][2]) ^ 2)
    at[i] = len
  end
  local n, out, j = math.floor(len / step + 0.5), {}, 2
  for k = 0, n do
    local s = len * k / n
    while j < #p and at[j] < s do j = j + 1 end
    local t = (s - at[j - 1]) / math.max(1e-9, at[j] - at[j - 1])
    out[#out + 1] = { p[j - 1][1] + (p[j][1] - p[j - 1][1]) * t, p[j - 1][2] + (p[j][2] - p[j - 1][2]) * t }
  end
  return out, len
end

local function emit(width, p)
  local s, x, y = { width }, 0, 0
  for _, q in ipairs(p) do
    local a, b = math.floor(q[1] + 0.5), math.floor(q[2] + 0.5)
    s[#s + 1], s[#s + 2], x, y = a - x, b - y, a, b
  end
  print(table.concat(s, ' '))
end

local first = true
for d in svg:gmatch(' d="([^"]*)"') do
  local p, len = even(points(d), first and 12 or 32)
  io.stderr:write(#p, ' points, ', math.floor(len), ' long\n')
  emit(first and 26 or 124, p)
  first = false
end
-- Not in the file: the eyes, the smile, the pen from its nib up.
emit(50, { { 304, 224 }, { 305, 226 } })
emit(50, { { 182, 300 }, { 183, 302 } })
emit(28, even({ { 222, 297 }, { 238, 303 }, { 254, 302 }, { 269, 293 }, { 280, 279 }, { 288, 262 } }, 12))
emit(76, even({ { 751, 695 }, { 992, 204 } }, 60))
