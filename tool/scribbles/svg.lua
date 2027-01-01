-- Reads the drawings: SVG with filled or stroked shapes, no text, gradients or
-- styles. Every shape becomes M, L, C, Q and Z on one grid. Anything else is
-- an error naming what was found, so a drawing is never packed half-read.
local M = {}

M.GRID = 1400 -- the longer side of a drawing, in units; an accent keeps its own

---------------------------------------------------------------- matrices
local function mul(a, b)
  return { a[1] * b[1] + a[3] * b[2], a[2] * b[1] + a[4] * b[2], a[1] * b[3] + a[3] * b[4], a[2] * b[3] + a[4] * b[4],
    a[1] * b[5] + a[3] * b[6] + a[5], a[2] * b[5] + a[4] * b[6] + a[6] }
end

local function numbers(s)
  local out = {}
  for n in s:gmatch('[-+]?%d*%.?%d+[eE]?[-+]?%d*') do out[#out + 1] = tonumber(n) end
  return out
end

local function transform(s)
  local m = { 1, 0, 0, 1, 0, 0 }
  for name, args in s:gmatch('(%a+)%s*%(([^)]*)%)') do
    local a = numbers(args)
    local t
    if name == 'translate' then t = { 1, 0, 0, 1, a[1], a[2] or 0 }
    elseif name == 'scale' then t = { a[1], 0, 0, a[2] or a[1], 0, 0 }
    elseif name == 'matrix' then t = a
    elseif name == 'rotate' then
      local r = math.rad(a[1])
      local c, n, x, y = math.cos(r), math.sin(r), a[2] or 0, a[3] or 0
      t = { c, n, -n, c, x - c * x + n * y, y - n * x - c * y }
    else error("transform '" .. name .. "'", 0) end
    m = mul(m, t)
  end
  return m
end

---------------------------------------------------------------- path data
-- An arc as cubic curves (SVG 1.1, appendix F.6).
local function arc(out, x1, y1, rx, ry, phi, large, sweep, x2, y2)
  if x1 == x2 and y1 == y2 then return end
  rx, ry = math.abs(rx), math.abs(ry)
  if rx == 0 or ry == 0 then out[#out + 1] = { 'L', x2, y2 } return end
  local c, s = math.cos(math.rad(phi)), math.sin(math.rad(phi))
  local dx, dy = (x1 - x2) / 2, (y1 - y2) / 2
  local x, y = c * dx + s * dy, -s * dx + c * dy
  local l = x * x / (rx * rx) + y * y / (ry * ry)
  if l > 1 then rx, ry = rx * math.sqrt(l), ry * math.sqrt(l) end
  local q = rx * rx * y * y + ry * ry * x * x
  local k = math.sqrt(math.max(0, (rx * rx * ry * ry - q) / q)) * (large == sweep and -1 or 1)
  local cx, cy = k * rx * y / ry, -k * ry * x / rx
  local mx, my = c * cx - s * cy + (x1 + x2) / 2, s * cx + c * cy + (y1 + y2) / 2
  local a1 = math.atan((y - cy) / ry, (x - cx) / rx)
  local a2 = math.atan((-y - cy) / ry, (-x - cx) / rx)
  local d = a2 - a1
  if sweep and d < 0 then d = d + 2 * math.pi elseif not sweep and d > 0 then d = d - 2 * math.pi end
  local n = math.max(1, math.ceil(math.abs(d) / (math.pi / 2) - 1e-9))
  local step = d / n
  local t = 4 / 3 * math.tan(step / 4)
  local function at(u, v) return mx + c * rx * u - s * ry * v, my + s * rx * u + c * ry * v end
  for i = 0, n - 1 do
    local b1, b2 = a1 + i * step, a1 + (i + 1) * step
    local c1x, c1y = at(math.cos(b1) - t * math.sin(b1), math.sin(b1) + t * math.cos(b1))
    local c2x, c2y = at(math.cos(b2) + t * math.sin(b2), math.sin(b2) - t * math.cos(b2))
    local ex, ey = at(math.cos(b2), math.sin(b2))
    out[#out + 1] = { 'C', c1x, c1y, c2x, c2y, ex, ey }
  end
end

local need = { M = 2, L = 2, H = 1, V = 1, C = 6, S = 4, Q = 4, T = 2, A = 7, Z = 0 }

-- Absolute M, L, C, Q, Z.
function M.path(d)
  local out = {}
  local pos, x, y, sx, sy = 1, 0, 0, 0, 0
  local lastC, lastQ -- the control point a smooth curve mirrors
  local cmd
  local function skip() pos = d:find('[^%s,]', pos) or #d + 1 end
  local function num()
    skip()
    local a, b = d:find('^[-+]?%d*%.?%d*', pos)
    if not a or b < a then error('path data at ' .. pos, 0) end
    -- "1.5.5" is two numbers; an exponent may follow
    local s = d:sub(a, b)
    local e = d:match('^[eE][-+]?%d+', b + 1)
    if e then b = b + #e s = s .. e end
    pos = b + 1
    return tonumber(s) or error('path data at ' .. a, 0)
  end
  local function flag()
    skip()
    local c = d:sub(pos, pos)
    if c ~= '0' and c ~= '1' then error('an arc flag at ' .. pos, 0) end
    pos = pos + 1
    return c == '1'
  end
  while true do
    skip()
    if pos > #d then break end
    local c = d:sub(pos, pos)
    if c:match('%a') then
      cmd = c
      pos = pos + 1
      if not need[c:upper()] then error("path command '" .. c .. "'", 0) end
    elseif not cmd or cmd:upper() == 'Z' then error('path data at ' .. pos, 0) end
    local u, rel = cmd:upper(), cmd:match('%l') ~= nil
    local bx, by = rel and x or 0, rel and y or 0
    local c2, q2
    if u == 'Z' then
      out[#out + 1] = { 'Z' }
      x, y = sx, sy
    elseif u == 'M' then
      x, y = bx + num(), by + num()
      sx, sy = x, y
      out[#out + 1] = { 'M', x, y }
      cmd = rel and 'l' or 'L'
    elseif u == 'L' then x, y = bx + num(), by + num() out[#out + 1] = { 'L', x, y }
    elseif u == 'H' then x = bx + num() out[#out + 1] = { 'L', x, y }
    elseif u == 'V' then y = by + num() out[#out + 1] = { 'L', x, y }
    elseif u == 'C' or u == 'S' then
      local x1, y1
      if u == 'C' then x1, y1 = bx + num(), by + num()
      else x1, y1 = lastC and 2 * x - lastC[1] or x, lastC and 2 * y - lastC[2] or y end
      local x2, y2 = bx + num(), by + num()
      x, y = bx + num(), by + num()
      c2 = { x2, y2 }
      out[#out + 1] = { 'C', x1, y1, x2, y2, x, y }
    elseif u == 'Q' or u == 'T' then
      local x1, y1
      if u == 'Q' then x1, y1 = bx + num(), by + num()
      else x1, y1 = lastQ and 2 * x - lastQ[1] or x, lastQ and 2 * y - lastQ[2] or y end
      x, y = bx + num(), by + num()
      q2 = { x1, y1 }
      out[#out + 1] = { 'Q', x1, y1, x, y }
    elseif u == 'A' then
      local rx, ry, phi = num(), num(), num()
      local large, sweep = flag(), flag()
      local ex, ey = bx + num(), by + num()
      arc(out, x, y, rx, ry, phi, large, sweep, ex, ey)
      x, y = ex, ey
    end
    lastC, lastQ = c2, q2
  end
  return out
end

---------------------------------------------------------------- shapes
local function ellipse(cx, cy, rx, ry)
  local out = { { 'M', cx - rx, cy } }
  arc(out, cx - rx, cy, rx, ry, 0, false, true, cx + rx, cy)
  arc(out, cx + rx, cy, rx, ry, 0, false, true, cx - rx, cy)
  out[#out + 1] = { 'Z' }
  return out
end

local shapes = {
  path = function(a) return M.path(a.d or '') end,
  circle = function(a) return ellipse(a.cx or 0, a.cy or 0, a.r + 0, a.r + 0) end,
  ellipse = function(a) return ellipse(a.cx or 0, a.cy or 0, a.rx + 0, a.ry + 0) end,
  line = function(a) return { { 'M', a.x1 or 0, a.y1 or 0 }, { 'L', a.x2 or 0, a.y2 or 0 } } end,
  rect = function(a)
    if a.rx or a.ry then error('a rounded rect', 0) end
    local x, y, w, h = a.x or 0, a.y or 0, a.width + 0, a.height + 0
    return { { 'M', x, y }, { 'L', x + w, y }, { 'L', x + w, y + h }, { 'L', x, y + h }, { 'Z' } }
  end,
}
local function poly(a, close)
  local n, out = numbers(a.points or ''), {}
  for i = 1, #n - 1, 2 do out[#out + 1] = { i == 1 and 'M' or 'L', n[i], n[i + 1] } end
  if close then out[#out + 1] = { 'Z' } end
  return out
end
shapes.polygon = function(a) return poly(a, true) end
shapes.polyline = function(a) return poly(a, false) end

local known = {}
for w in ([[xmlns viewBox width height fill stroke stroke-width stroke-linecap stroke-linejoin fill-rule clip-rule
  transform d x y x1 y1 x2 y2 cx cy r rx ry points id version role aria-label aria-hidden]]):gmatch('%S+') do known[w] = true end
local ignored = { title = true, desc = true, metadata = true }

local function colour(v)
  if v == 'currentColor' or v == 'black' or v == '#000' or v == '#000000' then return 0 end
  if v == 'white' then return 0x1FFFFFF end
  local r, g, b = v:match('^#(%x)(%x)(%x)$')
  if r then v = '#' .. r .. r .. g .. g .. b .. b end
  local h = v:match('^#(%x%x%x%x%x%x)$')
  if not h then error("the colour '" .. v .. "'", 0) end
  return 0x1000000 | tonumber(h, 16)
end

-- { box = {w, h}, layers = { {colour, pen, evenodd, ops} } } on the grid.
-- colour 0 is the page's ink; pen 0 is a filled shape. [grid]: M.GRID.
function M.read(source, grid)
  source = source:gsub('<%?.-%?>', ''):gsub('<!%-%-.-%-%->', '')
  if source:find('<!') then error('a doctype', 0) end
  local stack = { { fill = 'currentColor', m = { 1, 0, 0, 1, 0, 0 } } }
  local box, layers, k = nil, {}, 1
  local skipping
  for close, name, attrs, single in source:gmatch('<(/?)([%w:]+)(.-)(/?)>') do
    if skipping then
      if close == '/' and name == skipping then skipping = nil end
    elseif close == '/' then
      if name == 'g' then stack[#stack] = nil end
    elseif ignored[name] then
      if single ~= '/' then skipping = name end
    else
      local a = {}
      for key, v in attrs:gmatch('([%w:-]+)%s*=%s*"([^"]*)"') do
        if not known[key] then error("the attribute '" .. key .. "'", 0) end
        a[key] = v
      end
      if name == 'svg' then
        local v = numbers(a.viewBox or '')
        if #v ~= 4 or v[3] <= 0 or v[4] <= 0 then error('no viewBox', 0) end
        k = (grid or M.GRID) / math.max(v[3], v[4])
        box = { math.floor(v[3] * k + 0.5), math.floor(v[4] * k + 0.5) }
        stack[1].m = { k, 0, 0, k, -v[1] * k, -v[2] * k }
      end
      local up = stack[#stack]
      local st = {
        fill = a.fill or up.fill, stroke = a.stroke or up.stroke, width = a['stroke-width'] or up.width,
        rule = a['fill-rule'] or up.rule, m = a.transform and mul(up.m, transform(a.transform)) or up.m,
      }
      if name == 'g' or name == 'svg' then
        if name == 'g' and single ~= '/' then stack[#stack + 1] = st elseif name == 'svg' then stack[1] = st end
      elseif shapes[name] then
        if not box then error('no <svg> around the shapes', 0) end
        local raw = shapes[name](a)
        local ops = {}
        local m = st.m
        for _, o in ipairs(raw) do
          local t = { o[1] }
          for i = 2, #o - 1, 2 do
            t[i] = m[1] * o[i] + m[3] * o[i + 1] + m[5]
            t[i + 1] = m[2] * o[i] + m[4] * o[i + 1] + m[6]
          end
          ops[#ops + 1] = t
        end
        local function add(col, pen)
          local last = layers[#layers]
          local even = st.rule == 'evenodd'
          -- One stroke layer for the lines of one pen; fills stay apart, or
          -- shapes lying over each other would cut holes.
          if last and pen > 0 and last.pen == pen and last.colour == col then
            for _, o in ipairs(ops) do last.ops[#last.ops + 1] = o end
          else layers[#layers + 1] = { colour = col, pen = pen, evenodd = even, ops = table.move(ops, 1, #ops, 1, {}) } end
        end
        if st.fill ~= 'none' then add(colour(st.fill), 0) end
        if st.stroke and st.stroke ~= 'none' then
          local s = math.sqrt(math.abs(m[1] * m[4] - m[2] * m[3]))
          add(colour(st.stroke), math.max(1, math.floor(tonumber(st.width or 1) * s + 0.5)))
        end
      else error('<' .. name .. '>', 0) end
    end
  end
  if not box then error('no <svg>', 0) end
  if #layers == 0 then error('nothing drawn', 0) end
  if #layers > 40 then error(#layers .. ' layers', 0) end
  return { box = box, layers = layers }
end

---------------------------------------------------------------- packing
local function varint(out, n)
  while n >= 128 do out[#out + 1] = string.char(n & 127 | 128) n = n >> 7 end
  out[#out + 1] = string.char(n)
end
local code = { M = 0, L = 1, Q = 2, C = 3, Z = 4 }

-- layers: count, then for each: colour (varint, 0 = ink, else 0x1RRGGBB), pen,
-- even-odd, number of steps, the steps. A step is its code and the zigzag
-- varints of its points, each relative to the pen's place before the step.
function M.pack(drawing)
  local out = {}
  varint(out, #drawing.layers)
  for _, l in ipairs(drawing.layers) do
    varint(out, l.colour)
    varint(out, l.pen)
    varint(out, l.evenodd and 1 or 0)
    varint(out, #l.ops)
    local x, y, sx, sy = 0, 0, 0, 0
    for _, o in ipairs(l.ops) do
      out[#out + 1] = string.char(code[o[1]])
      local px, py = x, y
      for i = 2, #o - 1, 2 do
        px, py = math.floor(o[i] + 0.5), math.floor(o[i + 1] + 0.5)
        for _, d in ipairs { px - x, py - y } do varint(out, d >= 0 and d * 2 or -d * 2 - 1) end
      end
      if o[1] == 'Z' then px, py = sx, sy elseif o[1] == 'M' then sx, sy = px, py end
      x, y = px, py
    end
  end
  return table.concat(out)
end

return M
