#!/usr/bin/env lua
-- Draws what idle hands repeat: stars, hearts, swirls, arrows, borders and
-- geometry, and a few things the image model got wrong. Ballpoint lines with a
-- little wobble, the same every time.
--   lua tool/scribbles/idle.lua OUT_DIR        writes <id>.svg and idle.txt
local out = arg[1] or error('where to?')
local pi, sin, cos, sqrt, floor, max, min = math.pi, math.sin, math.cos, math.sqrt, math.floor, math.max, math.min

local seed = 1
local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
local function j(a) return (rnd() * 2 - 1) * a end

-- A drawing collects strokes: lists of points, {soft=true} for curves.
local strokes, fills
local W = 0.9 -- how far the hand strays
local function soft(p, closed) p.soft, p.closed = true, closed strokes[#strokes + 1] = p return p end
local function hard(p) -- straight pieces, each a little bowed
  for i = 1, #p - 1 do
    local a, b = p[i], p[i + 1]
    local dx, dy = b[1] - a[1], b[2] - a[2]
    local l = sqrt(dx * dx + dy * dy)
    if l > 0 then
      local o = j(W + l * 0.012)
      local e = 1 + rnd() * 1.6 / l * (i == #p - 1 and 1 or 0)
      local q = { { a[1] + j(W), a[2] + j(W) }, { (a[1] + b[1]) / 2 - dy / l * o, (a[2] + b[2]) / 2 + dx / l * o }, { a[1] + dx * e + j(W), a[2] + dy * e + j(W) } }
      q.soft = true
      strokes[#strokes + 1] = q
    end
  end
end
local function line(x1, y1, x2, y2) hard { { x1, y1 }, { x2, y2 } } end
local function round(cx, cy, rx, ry, from, sweep)
  ry, from, sweep = ry or rx, from or -pi / 2 + j(0.5), sweep or 2 * pi + 0.18
  local n, p = max(8, floor(sweep / (2 * pi) * 18)), {}
  local lean = j(0.04)
  for i = 0, n do
    local a, g = from + sweep * i / n, 1 + lean * i / n + j(0.012)
    p[#p + 1] = { cx + cos(a) * rx * g, cy + sin(a) * ry * g }
  end
  return soft(p)
end
local function dot(x, y) soft { { x, y }, { x + 1, y } } end
local function at(cx, cy, r, a) return { cx + cos(a) * r, cy + sin(a) * r } end
local function ring(cx, cy, r, n, turn, close) -- corners
  local p = {}
  for i = 0, n - (close == false and 1 or 0) do p[#p + 1] = at(cx, cy, r, (turn or -pi / 2) + 2 * pi * i / n) end
  return p
end
local function starry(cx, cy, r, points, inner, turn)
  local p = {}
  for i = 0, points * 2 do p[#p + 1] = at(cx, cy, i % 2 == 0 and r or r * inner, (turn or -pi / 2) + pi * i / points) end
  return p
end
local function fivestar(cx, cy, r, turn)
  local p = {}
  for i = 0, 5 do p[#p + 1] = at(cx, cy, r, (turn or -pi / 2) + i * 4 * pi / 5) end
  return p
end
local function heart(cx, cy, r)
  local p = {}
  for i = 0, 22 do
    local t = 2 * pi * i / 22 + 0.02
    p[#p + 1] = { cx + r * sin(t) ^ 3 + j(W * 0.5), cy - r * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) / 16 + j(W * 0.5) }
  end
  return soft(p)
end
local function spiral(cx, cy, r, turns, from, back)
  local n, p = floor(turns * 14), {}
  for i = 0, n do p[#p + 1] = at(cx, cy, r * (i / n) ^ 0.9 + j(W * 0.4), (from or 0) + (back and -1 or 1) * 2 * pi * turns * i / n) end
  return soft(p)
end
local function head(x, y, a, r) hard { at(x, y, r, a + pi - 0.5), { x, y }, at(x, y, r, a + pi + 0.5) } end
local function hatch(x0, y0, x1, y1, gap, inside) -- slanted lines where inside(x, y)
  for c = x0 + y0, x1 + y1, gap do
    local from
    for s = 0, 60 do
      local x = x0 + (x1 - x0) * s / 60
      local y = c - x
      local ok = y >= y0 and y <= y1 and inside(x, y)
      if ok and not from then from = { x, y } elseif not ok and from then
        if (x - from[1]) > 4 then line(from[1], from[2], x, y) end
        from = nil
      end
    end
    if from then line(from[1], from[2], x1, c - x1) end
  end
end
local function inpoly(p) return function(x, y)
  local c = false
  for i = 1, #p - 1 do
    local a, b = p[i], p[i + 1]
    if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then c = not c end
  end
  return c
end end

local all = {}
local function draw(id, group, shows, f) all[#all + 1] = { id, group, shows, f } end

-- stars
draw('star-line', 'stars', 'star @nature.star', function() hard(fivestar(50, 50, 48)) end)
draw('star-open', 'stars', 'star @nature.star', function() hard(starry(50, 50, 48, 5, 0.42)) end)
draw('star-double', 'stars', 'star @nature.star', function() hard(starry(50, 50, 48, 5, 0.45)) hard(starry(50, 50, 30, 5, 0.45)) end)
draw('star-hatched', 'stars', 'star @nature.star', function() local p = starry(50, 50, 48, 5, 0.45) hard(p) hatch(0, 0, 100, 100, 9, inpoly(p)) end)
draw('star-six', 'stars', 'star', function() hard(starry(50, 50, 48, 8, 0.55)) round(50, 50, 9) end)
draw('star-burst', 'stars', 'star', function() for i = 0, 7 do local a = pi * i / 8 local p, q = at(50, 50, i % 2 == 0 and 48 or 30, a), at(50, 50, i % 2 == 0 and 48 or 30, a + pi) line(p[1], p[2], q[1], q[2]) end end)
draw('stars-three', 'stars', 'star,stars @nature.star', function() hard(fivestar(34, 62, 32)) hard(fivestar(82, 30, 19, -1.3)) hard(fivestar(84, 84, 13, -1.8)) end)
draw('stars-field', 'stars', 'star,stars,night,constellation @nature.star,astronomy.constellation', function()
  local p = { { 6, 60 }, { 28, 40 }, { 52, 52 }, { 70, 28 }, { 104, 36 }, { 116, 10 } }
  for i, q in ipairs(p) do hard(fivestar(q[1], q[2], 8, rnd())) if i > 1 then local o = p[i - 1] line(o[1] + (q[1] - o[1]) * 0.25, o[2] + (q[2] - o[2]) * 0.25, o[1] + (q[1] - o[1]) * 0.75, o[2] + (q[2] - o[2]) * 0.75) end end end)
draw('star-shooting', 'stars', 'shooting star,comet @astronomy.comet,holidays.wish', function() hard(fivestar(26, 66, 24)) for i = 0, 2 do soft { { 48 + i * 2, 54 + i * 9 }, { 80, 30 + i * 9 }, { 118 - i * 12, 8 + i * 14 } } end end)
draw('sparkles', 'stars', 'sparkle', function() for _, s in ipairs { { 34, 52, 32 }, { 82, 24, 18 }, { 84, 78, 14 } } do local p = {} for i = 0, 8 do p[#p + 1] = at(s[1], s[2], i % 2 == 0 and s[3] or s[3] * 0.24, pi * i / 4 - pi / 2) end hard(p) end end)
-- hearts
draw('heart-line', 'hearts', 'heart,love @body_health.heart,feelings.love', function() heart(50, 50, 46) end)
draw('heart-in-heart', 'hearts', 'heart,love @body_health.heart,feelings.love', function() heart(50, 50, 46) heart(50, 50, 31) heart(50, 50, 17) end)
draw('heart-arrow', 'hearts', 'heart,love @body_health.heart,feelings.love', function() heart(50, 50, 38) line(-8, 74, 22, 62) line(74, 40, 110, 24) head(110, 24, -0.42, 12) for i = 0, 2 do line(-8 + i * 6, 74 - i * 2.5, -14 + i * 6, 68 - i * 2.5) line(-8 + i * 6, 74 - i * 2.5, -11 + i * 6, 82 - i * 2.5) end end)
draw('hearts-two', 'hearts', 'heart,hearts,love @body_health.heart,feelings.love', function() heart(38, 56, 34) heart(86, 32, 22) end)
draw('hearts-string', 'hearts', 'heart,hearts @body_health.heart,feelings.love', function() for i = 0, 4 do heart(16 + i * 34, 30 + 8 * sin(i * 1.3), 13) end for i = 0, 3 do soft { { 30 + i * 34, 30 + 8 * sin(i * 1.3) }, { 33 + i * 34, 40 }, { 37 + i * 34, 30 + 8 * sin(i * 1.3 + 1.3) } } end end)
-- arrows
draw('arrow-curl', 'arrows', 'arrow,go @actions.go', function() soft { { 2, 70 }, { 30, 74 }, { 56, 58 }, { 58, 34 }, { 42, 26 }, { 34, 42 }, { 50, 60 }, { 84, 56 }, { 116, 34 } } head(117, 33, -0.6, 15) end)
draw('arrow-zigzag', 'arrows', 'arrow,go @actions.go', function() hard { { 4, 20 }, { 30, 60 }, { 48, 22 }, { 74, 62 }, { 92, 26 }, { 116, 50 } } head(116, 50, 0.8, 15) end)
draw('arrow-bow', 'arrows', 'arrow', function() soft { { 4, 20 }, { 24, 60 }, { 70, 74 }, { 110, 46 } } head(111, 45, -0.62, 16) end)
draw('arrow-block', 'arrows', 'arrow', function() hard { { 4, 34 }, { 62, 34 }, { 62, 14 }, { 112, 48 }, { 62, 82 }, { 62, 62 }, { 4, 62 }, { 4, 34 } } hatch(4, 34, 62, 62, 9, function() return true end) end)
draw('arrow-round', 'arrows', 'arrow,turn,again', function() round(50, 50, 42, 42, -0.5, 5.4) head(50 + 42 * cos(4.9), 50 + 42 * sin(4.9), 4.9 + pi / 2, 17) end)
-- swirls
draw('swirl', 'swirls', 'spiral', function() spiral(50, 50, 48, 4.2) end)
draw('spiral-square', 'swirls', 'spiral,square @colors_shapes.square', function() local p, x, y, l, d = { { 50, 50 } }, 50, 50, 8, 0 for i = 1, 13 do x, y = x + cos(d) * l, y + sin(d) * l p[#p + 1] = { x, y } d = d + pi / 2 if i % 2 == 0 then l = l + 14 end end hard(p) end)
draw('loops', 'swirls', 'line @colors_shapes.line', function() local p = {} for i = 0, 74 do local t = i / 74 * 2 * pi * 6 p[#p + 1] = { 8 + i * 1.5 - 12 * sin(t), 24 - 17 * cos(t) } end soft(p) end)
draw('spring', 'swirls', 'spring', function() for i = 0, 7 do round(20 + i * 12, 30, 9, 24, pi / 2, 2 * pi + 0.5) end end)
draw('tangle', 'swirls', 'thread,tangle', function() local p = {} for i = 0, 92 do local t = i / 92 * 2 * pi p[#p + 1] = { 50 + 46 * sin(3 * t + 0.4) * (0.75 + 0.25 * cos(7 * t)), 42 + 38 * sin(4 * t) * (0.8 + 0.2 * sin(5 * t)) } end soft(p) end)
draw('endless', 'swirls', 'infinity', function() for k = 0, 1 do local p = {} for i = 0, 34 do local t = 2 * pi * i / 32 + 0.3 * k p[#p + 1] = { 60 + (52 - 7 * k) * cos(t), 30 + (48 - 12 * k) * sin(t) * cos(t) } end soft(p) end end)
-- borders
local function border(id, shows, f) draw(id, 'borders', shows, f) end
border('border-waves', 'wave', function() for r = 0, 1 do local p = {} for i = 0, 48 do p[#p + 1] = { i * 5, 14 + r * 10 + 7 * sin(i * pi / 4) } end soft(p) end end)
border('border-scrolls', 'wave,sea', function() for i = 0, 6 do soft { { i * 34, 32 }, { i * 34 + 18, 30 }, { i * 34 + 30, 18 }, { i * 34 + 22, 6 }, { i * 34 + 11, 12 }, { i * 34 + 16, 21 }, { i * 34 + 22, 16 } } end line(0, 33, 236, 33) end)
border('border-zigzag', 'line,triangle', function() local p, q = {}, {} for i = 0, 20 do p[#p + 1] = { i * 12, i % 2 * 22 + 4 } q[#q + 1] = { i * 12, i % 2 * 22 + 13 } end hard(p) hard(q) end)
border('border-triangles', 'triangle @colors_shapes.triangle', function() line(0, 34, 240, 34) for i = 0, 9 do local p = { { i * 24, 34 }, { i * 24 + 12, 6 }, { i * 24 + 24, 34 } } hard(p) if i % 2 == 0 then p[4] = p[1] hatch(i * 24, 6, i * 24 + 24, 34, 7, inpoly(p)) end end end)
border('border-loops', 'line', function() local p = {} for i = 0, 130 do local t = i / 130 * 2 * pi * 10 p[#p + 1] = { 8 + i * 1.75 - 9 * sin(t), 18 - 11 * cos(t) } end soft(p) end)
border('border-vine', 'leaf,leaves,plant', function() local p = {} for i = 0, 40 do p[#p + 1] = { i * 6, 24 + 8 * sin(i * pi / 5) } end soft(p) for i = 0, 9 do local x, up = 12 + i * 24, i % 2 == 0 and -1 or 1 local y = 24 + 8 * sin(x / 6 * pi / 5) soft { { x, y }, { x + 3, y + up * 13 }, { x + 14, y + up * 16 } } soft { { x + 14, y + up * 16 }, { x + 13, y + up * 5 }, { x, y } } end end)
border('border-hearts', 'heart,hearts @body_health.heart,feelings.love', function() for i = 0, 7 do heart(14 + i * 30, 18, 11) end for i = 0, 6 do dot(29 + i * 30, 18) end end)
border('border-stars', 'star,stars @nature.star', function() for i = 0, 6 do hard(fivestar(14 + i * 35, 18, 13, j(0.3) - pi / 2)) end for i = 0, 5 do dot(31 + i * 35, 18) end end)
border('border-bricks', 'wall,brick', function() for r = 0, 3 do line(0, 4 + r * 11, 240, 4 + r * 11) end for r = 0, 2 do for i = 0, 9 do line(i * 24 + r % 2 * 12 + 6, 4 + r * 11, i * 24 + r % 2 * 12 + 6, 15 + r * 11) end end end)
border('border-flowers', 'flower,flowers @nature.flower', function() for i = 0, 5 do local x = 18 + i * 41 round(x, 20, 4) for k = 0, 4 do local q = at(x, 20, 10, 2 * pi * k / 5 - pi / 2) round(q[1], q[2], 5.5) end if i < 5 then soft { { x + 16, 22 }, { x + 21, 16 }, { x + 26, 22 } } end end end)
border('border-bunting', 'party,flags @holidays.party', function() local p = {} for i = 0, 12 do p[#p + 1] = { i * 20, 6 + 10 * sin(i % 6 / 6 * pi) } end soft(p) for i = 0, 8 do local x = 8 + i * 27 local y = 6 + 10 * sin((x % 120) / 120 * pi) hard { { x - 8, y }, { x, y + 21 }, { x + 9, y } } end end)
border('border-rope', 'rope,thread', function() for k = 0, 1 do local p = {} for i = 0, 60 do p[#p + 1] = { i * 4, 14 + 9 * sin(i * pi / 5 + k * pi) } end soft(p) end end)
-- geometry
local function geo(id, shows, f) draw(id, 'geometry', shows, f) end
geo('cube', 'cube,square', function() hard { { 4, 30 }, { 66, 30 }, { 66, 94 }, { 4, 94 }, { 4, 30 } } hard { { 4, 30 }, { 32, 6 }, { 94, 6 }, { 66, 30 } } hard { { 94, 6 }, { 94, 70 }, { 66, 94 } } end)
geo('cubes-stack', 'cube', function()
  local function c(x, y, s) local h = s * 0.5 hard { { x, y }, { x + s * 0.87, y - h }, { x + s * 1.74, y }, { x + s * 0.87, y + h }, { x, y } } hard { { x, y }, { x, y + s }, { x + s * 0.87, y + s + h }, { x + s * 1.74, y + s }, { x + s * 1.74, y } } line(x + s * 0.87, y + h, x + s * 0.87, y + s + h) for k = 1, 3 do line(x + s * 0.87 * k / 4, y + h * k / 4, x + s * 0.87 * k / 4, y + s + h * k / 4) end end
  c(4, 62, 28) c(53, 62, 28) c(28.4, 20, 28) end)
geo('circles-target', 'circle @colors_shapes.circle', function() for i = 1, 5 do round(50, 50, i * 9.5) end end)
geo('circle', 'circle @colors_shapes.circle', function() round(50, 50, 46, 46, -2, 2 * pi + 0.5) end)
geo('circles-chain', 'circle @colors_shapes.circle', function() for i = 0, 3 do round(28 + i * 32, 30, 25) end end)
geo('square', 'square @colors_shapes.square', function() hard { { 6, 6 }, { 92, 6 }, { 92, 92 }, { 6, 92 }, { 6, 6 } } hard { { 9, 10 }, { 95, 9 }, { 95, 95 } } end)
geo('squares-turned', 'square @colors_shapes.square', function() for i = 0, 6 do hard(ring(50, 50, 50 * 0.79 ^ i, 4, pi / 4 + i * 0.25)) end end)
geo('triangle', 'triangle @colors_shapes.triangle', function() local p = { { 50, 6 }, { 98, 88 }, { 2, 88 }, { 50, 6 } } hard(p) hatch(0, 0, 100, 100, 11, inpoly(p)) end)
geo('triangles-nested', 'triangle @colors_shapes.triangle', function() for i = 0, 5 do hard(ring(50, 56, 54 * 0.76 ^ i, 3, -pi / 2 + i * 0.26)) end end)
geo('triangles-split', 'triangle @colors_shapes.triangle', function() local function t(a, b, c, n) hard { a, b, c, a } if n > 0 then local function m(p, q) return { (p[1] + q[1]) / 2, (p[2] + q[2]) / 2 } end local x, y, z = m(a, b), m(b, c), m(c, a) hard { x, y, z, x } if n > 1 then for _, k in ipairs { { a, x, z }, { x, b, y }, { z, y, c } } do local u, v, w = m(k[1], k[2]), m(k[2], k[3]), m(k[3], k[1]) hard { u, v, w, u } end end end end t({ 50, 4 }, { 104, 96 }, { -4, 96 }, 2) end)
geo('honeycomb', 'honeycomb,honey', function() for r = 0, 2 do for c = 0, 2 + r % 2 do hard(ring(28 + c * 29.4 - r % 2 * 14.7, 20 + r * 25.5, 17, 6, pi / 6)) end end end)
geo('string-curve', 'line @colors_shapes.line', function() line(6, 4, 6, 96) line(6, 96, 98, 96) for i = 1, 9 do line(6, 4 + i * 9.2, 6 + i * 9.2, 96) end end)
geo('gem', 'diamond,gem', function() hard { { 24, 10 }, { 76, 10 }, { 98, 36 }, { 50, 94 }, { 2, 36 }, { 24, 10 } } hard { { 2, 36 }, { 98, 36 } } hard { { 24, 10 }, { 34, 36 }, { 50, 94 }, { 66, 36 }, { 76, 10 } } hard { { 34, 36 }, { 50, 10 }, { 66, 36 } } end)
geo('mandala', 'flower,pattern', function() round(50, 50, 7) for k = 0, 7 do local a = 2 * pi * k / 8 local p, q, t = at(50, 50, 9, a), at(50, 50, 27, a + 0.3), at(50, 50, 40, a) local q2 = at(50, 50, 27, a - 0.3) soft { p, q, t } soft { t, q2, p } local b = a + pi / 8 local u = at(50, 50, 44, b) round(u[1], u[2], 3.5) end round(50, 50, 49) end)
geo('circle-flower', 'circle,flower', function() round(50, 50, 22) for k = 0, 5 do local q = at(50, 50, 22, pi * k / 3) round(q[1], q[2], 22) end end)
geo('steps-drawn', 'stairs,steps', function() local p = { { 2, 92 } } for i = 0, 4 do p[#p + 1] = { 2 + i * 18, 92 - (i + 1) * 17 } p[#p + 1] = { 20 + i * 18, 92 - (i + 1) * 17 } end p[#p + 1] = { 92, 92 } p[#p + 1] = { 2, 92 } hard(p) hatch(0, 0, 92, 92, 10, inpoly(p)) end)
geo('maze', 'maze,way', function() hard { { 40, 4 }, { 4, 4 }, { 4, 96 }, { 96, 96 }, { 96, 4 }, { 56, 4 } } hard { { 20, 20 }, { 20, 80 }, { 60, 80 } } hard { { 20, 20 }, { 64, 20 }, { 64, 36 } } hard { { 80, 20 }, { 80, 96 } } hard { { 36, 36 }, { 36, 64 }, { 64, 64 }, { 64, 50 }, { 50, 50 } } end)
geo('scales', 'scales,pattern', function() for r = 0, 3 do for c = 0, 4 - r % 2 do round(12 + c * 22 + r % 2 * 11, 8 + r * 15, 11, 13, 0, pi) end end end)
geo('basketweave', 'pattern,basket', function() for r = 0, 2 do for c = 0, 3 do local x, y = 4 + c * 24, 4 + r * 24 for k = 0, 3 do if (r + c) % 2 == 0 then line(x, y + 3 + k * 6, x + 21, y + 3 + k * 6) else line(x + 2 + k * 6, y, x + 2 + k * 6, y + 21) end end end end end)
geo('bubbles', 'bubbles,foam,gas @chemistry.gas', function() for _, b in ipairs { { 30, 66, 24 }, { 66, 44, 17 }, { 40, 24, 10 }, { 82, 78, 11 }, { 72, 12, 7 } } do round(b[1], b[2], b[3]) round(b[1], b[2], b[3] * 0.66, nil, pi * 1.05, 0.8) end end)
-- music
draw('note-single', 'music', 'musical note,note,music @music.musical_note,music.music', function() for k = 0, 1 do round(24, 82, 15 - k * 6, 10 - k * 4) end line(38, 80, 38, 8) soft { { 38, 8 }, { 48, 28 }, { 64, 32 }, { 58, 50 } } end)
draw('note-pair', 'music', 'musical note,notes,music @music.musical_note,music.music', function() for _, x in ipairs { 18, 78 } do for k = 0, 1 do round(x, 86 - x * 0.12, 14 - k * 6, 9 - k * 4) end line(x + 13, 84 - x * 0.12, x + 13, 18 - x * 0.12) end line(31, 16, 91, 8) line(31, 25, 91, 17) end)
draw('notes-flying', 'music', 'musical note,notes,song,tune @music.musical_note,music.song', function() for _, n in ipairs { { 14, 74, 1 }, { 58, 50, 0.8 }, { 98, 62, 0.9 } } do local x, y, s = n[1], n[2], n[3] round(x, y, 10 * s, 7 * s) round(x, y, 5 * s, 3 * s) line(x + 9 * s, y, x + 9 * s, y - 44 * s) soft { { x + 9 * s, y - 44 * s }, { x + 17 * s, y - 32 * s }, { x + 22 * s, y - 20 * s } } end end)
-- what the model got wrong
draw('receipt-paper', 'money', 'receipt,invoice,bill @money_shopping.receipt,business.invoice', function() local p = { { 10, 100 }, { 10, 6 } } for i = 1, 6 do p[#p + 1] = { 10 + i * 10, i % 2 == 0 and 6 or 1 } end p[#p + 1] = { 70, 100 } for i = 1, 6 do p[#p + 1] = { 70 - i * 10, i % 2 == 0 and 100 or 106 } end hard(p) for i = 0, 4 do line(18, 20 + i * 12, 40 + j(6), 20 + i * 12) line(54, 20 + i * 12, 62, 20 + i * 12) end line(18, 84, 62, 84) line(18, 88, 62, 88) end)
draw('ticket-stub', 'money', 'ticket,tickets @travel_places.ticket', function() hard { { 4, 6 }, { 112, 6 }, { 112, 22 } } round(112, 30, 8, 8, -pi / 2, -pi) hard { { 112, 38 }, { 112, 56 }, { 4, 56 }, { 4, 38 } } round(4, 30, 8, 8, pi / 2, -pi) line(4, 22, 4, 6) for i = 0, 4 do line(84, 9 + i * 10, 84, 14 + i * 10) end hard(fivestar(44, 31, 17)) end)
draw('magnet', 'tools', 'magnet @physics.magnet', function() local p, q = { { 8, 92 } }, { { 34, 92 } } for i = 0, 10 do p[#p + 1] = at(50, 46, 42, pi + pi * i / 10) q[#q + 1] = at(50, 46, 16, pi + pi * i / 10) end p[#p + 1] = { 92, 92 } q[#q + 1] = { 66, 92 } soft(p) soft(q) for _, x in ipairs { 8, 66 } do line(x, 92, x + 26, 92) line(x, 74, x + 26, 74) for k = 1, 4 do line(x + k * 5 - 2, 90, x + k * 5 + 1, 76) end end line(14, 100, 10, 110) line(24, 100, 25, 111) line(74, 100, 73, 111) line(86, 100, 90, 110) end)
draw('crochet-hook', 'craft', 'crochet hook,yarn @crochet_knitting.crochet_hook,crochet_knitting.yarn', function() soft { { 96, 6 }, { 70, 32 }, { 22, 80 }, { 12, 84 }, { 6, 92 }, { 14, 97 }, { 22, 90 } } soft { { 100, 10 }, { 74, 36 }, { 27, 84 }, { 22, 90 } } round(98, 8, 3.5) for i = 0, 3 do round(52 + i * 7, 54 - i * 7, 5, 10, 0.4) end soft { { 50, 64 }, { 60, 86 }, { 80, 78 }, { 96, 90 } } end)
draw('calendar-sheet', 'school', 'calendar,day,week,month,tomorrow,today @time_calendar.calendar,time_calendar.week,time_calendar.month,time_calendar.day', function() hard { { 4, 14 }, { 96, 14 }, { 96, 96 }, { 4, 96 }, { 4, 14 } } line(4, 32, 96, 32) for _, x in ipairs { 26, 74 } do round(x, 13, 4, 9) end for i = 1, 4 do line(4 + i * 18.4, 32, 4 + i * 18.4, 96) end for i = 1, 3 do line(4, 32 + i * 16, 96, 32 + i * 16) end round(68, 56, 12, 10) end)
draw('fog-bank', 'weather', 'fog,cloud @weather.fog', function() soft { { 14, 40 }, { 4, 28 }, { 18, 18 }, { 30, 20 }, { 42, 2 }, { 66, 6 }, { 72, 20 }, { 92, 20 }, { 92, 40 } } for i = 0, 3 do soft { { 2 + i * 7, 52 + i * 11 }, { 28, 48 + i * 11 }, { 54, 54 + i * 11 }, { 98 - i * 5, 50 + i * 11 } } end end)
draw('scales-justice', 'tools', 'scales,weight,balance @physics.weight', function() line(50, 8, 50, 90) line(28, 91, 72, 91) line(8, 22, 92, 14) round(50, 8, 4) for _, s in ipairs { { 10, 22, 62 }, { 90, 14, 52 } } do line(s[1], s[2], s[1] - 14, s[3]) line(s[1], s[2], s[1] + 14, s[3]) round(s[1], s[3], 16, 11, 0, pi) line(s[1] - 16, s[3], s[1] + 16, s[3]) end end)
draw('moon-stars', 'space', 'moon,night,stars @nature.moon,time_calendar.night,nature.star', function() round(46, 50, 42, 42, 0.9, 4.5) soft { { 46 + 42 * cos(0.9), 50 + 42 * sin(0.9) }, { 48, 74 }, { 36, 48 }, { 48, 22 }, { 46 + 42 * cos(5.4), 50 + 42 * sin(5.4) } } hard(fivestar(78, 40, 11)) hard(fivestar(92, 72, 7)) hard(fivestar(96, 18, 6)) end)
draw('sun-drawn', 'weather', 'sun,summer,day @nature.sun,time_calendar.day,weather.hot', function() spiral(50, 50, 24, 2.2) for i = 0, 11 do local a = 2 * pi * i / 12 local p, q = at(50, 50, 30, a), at(50, 50, i % 2 == 0 and 49 or 41, a) line(p[1], p[2], q[1], q[2]) end end)
draw('sunrise', 'weather', 'sunrise,morning,dawn,sun @time_calendar.morning,nature.sun', function() line(0, 62, 120, 61) round(60, 62, 26, 26, pi, pi) for i = 0, 6 do local a = pi + pi * (i + 0.5) / 7 local p, q = at(60, 62, 33, a), at(60, 62, 50, a) line(p[1], p[2], q[1], q[2]) end soft { { 18, 72 }, { 46, 69 }, { 100, 73 } } soft { { 36, 82 }, { 64, 79 }, { 86, 82 } } end)

local list = assert(io.open(out .. '/idle.txt', 'w')) -- as picked.txt
list:write('# Written by tool/scribbles/idle.lua.\n')
for _, d in ipairs(all) do list:write(('[%s]\n- %s %s\n'):format(d[2], d[1], d[3])) end
list:close()

for n, d in ipairs(all) do
  strokes, seed = {}, n * 7919
  d[4]()
  local x0, y0, x1, y1 = 1e9, 1e9, -1e9, -1e9
  for _, s in ipairs(strokes) do for _, p in ipairs(s) do x0, y0, x1, y1 = min(x0, p[1]), min(y0, p[2]), max(x1, p[1]), max(y1, p[2]) end end
  x0, y0, x1, y1 = x0 - 2, y0 - 2, x1 + 2, y1 + 2
  local wide = (x1 - x0) / (y1 - y0) > 3
  local k = (wide and 500 or 250) / max(x1 - x0, y1 - y0)
  local function at2(x, y) return floor((x - x0) * k + 0.5) .. ' ' .. floor((y - y0) * k + 0.5) end
  local b = {}
  for _, s in ipairs(strokes) do
    b[#b + 1] = 'M' .. at2(s[1][1], s[1][2])
    if #s == 2 then b[#b + 1] = 'L' .. at2(s[2][1], s[2][2]) end
    for i = 2, #s - 1 do
      local e = i == #s - 1 and s[#s] or { (s[i][1] + s[i + 1][1]) / 2, (s[i][2] + s[i + 1][2]) / 2 }
      b[#b + 1] = 'Q' .. at2(s[i][1], s[i][2]) .. ' ' .. at2(e[1], e[2])
    end
  end
  local f = assert(io.open(out .. '/' .. d[1] .. '.svg', 'w'))
  f:write(('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d"><path fill="none" stroke="currentColor" stroke-width="5" d="%s"/></svg>\n')
    :format(floor((x1 - x0) * k + 0.5), floor((y1 - y0) * k + 0.5), table.concat(b)))
  f:close()
end
print(#all .. ' drawn')
