#!/usr/bin/env lua
-- hangul.lua — write reference medians for the Hangul jamo and syllable
-- blocks of the hang-ko content pack into assets/refs/hangul/<codepoint>.json.
--
--   ttx -q -t cmap -t glyf -t hhea -t head -t hmtx -o /tmp/gowun.ttx \
--       assets/fonts/script/GowunDodum-Regular.ttf
--   lua tool/refs/hangul.lua <gowun.ttx> [assets/refs/hangul] [--preview sheet.png]
--   lua tool/refs/hangul.lua <gowun.ttx> --words [--jobs 8] [--preview sheet.png]
--
-- --words writes assets/refs/hangul_words instead: every syllable of the model
-- font, each jamo moved freely until it lies on the ink. The font is cut to the texts of the app. They are only shown, in
-- the demo of a word: the grader reads the pack's set alone.
--
-- The medians are original work (no upstream stroke data; see
-- docs/research/hangul.md §5). Each jamo below is a list of strokes in the
-- standard school stroke order, each stroke a polyline in writing
-- direction in its own 0..1 box (y down). A syllable block is composed by
-- placing its jamo (initial, vowel, final) in their block positions. Every
-- jamo is then fitted onto the model glyph as the app renders it (Gowun
-- Dodum, centred in the cell at 0.8 of its side): the font's contours are
-- assigned to the initial / vowel / final regions of the block and each
-- jamo is scaled into the bounds of its contours (inset by half the stroke
-- width), so the stroke-order demo sits on the trace model.
--
-- Output has the shape refs.lua writes ({glyph, source, license, strokes:
-- [{median}], acceptedOrders}), read by the app's RefGlyphLoader, the
-- stroke-order demo, the stroke matcher and the completion detector.
package.path = arg[0]:gsub("[^/]+$", "") .. "?.lua;" .. package.path
local json = require("json")

local script_dir = arg[0]:gsub("[^/]+$", "")
local repo = script_dir .. "../../"

local ttx_path, out, preview, debug_glyphs, words, part
local jobs = 8
do
  local pos = {}
  local i = 1
  while i <= #arg do
    if arg[i] == "--preview" then preview = arg[i + 1]; i = i + 2
    elseif arg[i] == "--words" then words = true; i = i + 1
    elseif arg[i] == "--jobs" then jobs = tonumber(arg[i + 1]); i = i + 2
    elseif arg[i] == "--part" then part = arg[i + 1]; i = i + 2
    elseif arg[i] == "--debug" then debug_glyphs = arg[i + 1]; i = i + 2
    else pos[#pos + 1] = arg[i]; i = i + 1 end
  end
  ttx_path, out = pos[1], pos[2] or (repo .. "assets/refs/hangul" .. (words and "_words" or ""))
  if not ttx_path then
    io.stderr:write("usage: hangul.lua <font.ttx> [out_dir] [--preview sheet.png]\n"); os.exit(2)
  end
end

local function readf(p) local f = assert(io.open(p, "rb")); local s = f:read("a"); f:close(); return s end
local function writef(p, s) local f = assert(io.open(p, "wb")); f:write(s); f:close() end
local function chars(s) local t = {} for _, c in utf8.codes(s) do t[#t + 1] = utf8.char(c) end return t end

---------------------------------------------------------------- jamo strokes
-- Box 0..1, y down. Strokes in order; each a polyline in writing direction.
local function circle(cx, cy, rx, ry, n)
  -- starts at the top and turns counter-clockwise (left first), as taught
  local pts = {}
  for k = 0, n do
    local t = 2 * math.pi * k / n
    pts[#pts + 1] = { cx - rx * math.sin(t), cy - ry * math.cos(t) }
  end
  return pts
end

local BASE = {
  ["ㄱ"] = { { { .1, .1 }, { .9, .1 }, { .9, .95 } } },
  ["ㄴ"] = { { { .1, .05 }, { .1, .9 }, { .95, .9 } } },
  ["ㄷ"] = { { { .1, .1 }, { .9, .1 } }, { { .1, .1 }, { .1, .9 }, { .95, .9 } } },
  ["ㄹ"] = { { { .1, .08 }, { .88, .08 }, { .88, .48 } }, { { .12, .48 }, { .88, .48 } }, { { .12, .48 }, { .12, .92 }, { .95, .92 } } },
  ["ㅁ"] = { { { .1, .1 }, { .1, .9 } }, { { .1, .1 }, { .9, .1 }, { .9, .9 } }, { { .1, .9 }, { .9, .9 } } },
  ["ㅂ"] = { { { .12, .05 }, { .12, .92 } }, { { .88, .05 }, { .88, .92 } }, { { .12, .48 }, { .88, .48 } }, { { .12, .92 }, { .88, .92 } } },
  ["ㅅ"] = { { { .52, .05 }, { .4, .45 }, { .08, .95 } }, { { .47, .38 }, { .68, .68 }, { .95, .95 } } },
  ["ㅇ"] = { circle(.5, .5, .5, .5, 16) },
  ["ㅈ"] = { { { .1, .08 }, { .85, .08 }, { .5, .5 }, { .08, .95 } }, { { .5, .45 }, { .7, .7 }, { .95, .95 } } },
  ["ㅊ"] = { { { .47, 0 }, { .53, .15 } }, { { .1, .28 }, { .85, .28 }, { .5, .62 }, { .08, .98 } }, { { .5, .58 }, { .7, .78 }, { .95, .98 } } },
  ["ㅋ"] = { { { .1, .08 }, { .9, .08 }, { .9, .95 } }, { { .1, .5 }, { .9, .5 } } },
  ["ㅌ"] = { { { .1, .08 }, { .9, .08 } }, { { .1, .48 }, { .9, .48 } }, { { .1, .08 }, { .1, .92 }, { .95, .92 } } },
  ["ㅍ"] = { { { .05, .08 }, { .95, .08 } }, { { .33, .08 }, { .3, .92 } }, { { .67, .08 }, { .7, .92 } }, { { .05, .92 }, { .95, .92 } } },
  ["ㅎ"] = { { { .45, 0 }, { .55, .12 } }, { { .1, .25 }, { .9, .25 } }, circle(.5, .66, .3, .3, 14) },
  ["ㅏ"] = { { { .3, 0 }, { .3, 1 } }, { { .3, .5 }, { .8, .5 } } },
  ["ㅑ"] = { { { .3, 0 }, { .3, 1 } }, { { .3, .38 }, { .8, .38 } }, { { .3, .62 }, { .8, .62 } } },
  ["ㅓ"] = { { { .2, .5 }, { .7, .5 } }, { { .7, 0 }, { .7, 1 } } },
  ["ㅕ"] = { { { .2, .38 }, { .7, .38 } }, { { .2, .62 }, { .7, .62 } }, { { .7, 0 }, { .7, 1 } } },
  ["ㅗ"] = { { { .5, .2 }, { .5, .8 } }, { { 0, .8 }, { 1, .8 } } },
  ["ㅛ"] = { { { .35, .2 }, { .35, .8 } }, { { .65, .2 }, { .65, .8 } }, { { 0, .8 }, { 1, .8 } } },
  ["ㅜ"] = { { { 0, .2 }, { 1, .2 } }, { { .5, .2 }, { .5, .8 } } },
  ["ㅠ"] = { { { 0, .2 }, { 1, .2 } }, { { .35, .2 }, { .35, .8 } }, { { .65, .2 }, { .65, .8 } } },
  ["ㅡ"] = { { { 0, .5 }, { 1, .5 } } },
  ["ㅣ"] = { { { .5, 0 }, { .5, 1 } } },
}
-- Alternative valid stroke orders (indices into the canonical order).
local ACCEPTED = {
  ["ㅌ"] = { { 1, 3, 2 } }, -- ㄷ first, then the middle bar
}

local function bounds(strokes)
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  for _, s in ipairs(strokes) do
    for _, p in ipairs(s) do
      x0, y0, x1, y1 = math.min(x0, p[1]), math.min(y0, p[2]), math.max(x1, p[1]), math.max(y1, p[2])
    end
  end
  return { x0, y0, x1, y1 }
end

-- Maps strokes so that their bounds fill box {x0, y0, x1, y1}; a flat
-- dimension (a lone bar) is centred.
local function fit(strokes, box)
  local b = bounds(strokes)
  local function ax(v, b0, b1, t0, t1)
    if b1 - b0 < 1e-6 then return (t0 + t1) / 2 + (v - (b0 + b1) / 2) end
    return t0 + (v - b0) / (b1 - b0) * (t1 - t0)
  end
  local outs = {}
  for _, s in ipairs(strokes) do
    local o = {}
    for _, p in ipairs(s) do o[#o + 1] = { ax(p[1], b[1], b[3], box[1], box[3]), ax(p[2], b[2], b[4], box[2], box[4]) } end
    outs[#outs + 1] = o
  end
  return outs
end

local function concat(...)
  local o = {}
  for _, t in ipairs({ ... }) do for _, s in ipairs(t) do o[#o + 1] = s end end
  return o
end

-- Double consonants and compound vowels, from their parts.
local COMPOSED = {
  ["ㄲ"] = { { "ㄱ", { 0, 0, .44, 1 } }, { "ㄱ", { .56, 0, 1, 1 } } },
  ["ㄸ"] = { { "ㄷ", { 0, 0, .44, 1 } }, { "ㄷ", { .56, 0, 1, 1 } } },
  ["ㅃ"] = { { "ㅂ", { 0, 0, .44, 1 } }, { "ㅂ", { .56, 0, 1, 1 } } },
  ["ㅆ"] = { { "ㅅ", { 0, 0, .48, 1 } }, { "ㅅ", { .52, 0, 1, 1 } } },
  ["ㅉ"] = { { "ㅈ", { 0, 0, .48, 1 } }, { "ㅈ", { .52, 0, 1, 1 } } },
  ["ㄳ"] = { { "ㄱ", { 0, 0, .44, 1 } }, { "ㅅ", { .54, 0, 1, 1 } } },
  ["ㄵ"] = { { "ㄴ", { 0, 0, .44, 1 } }, { "ㅈ", { .52, 0, 1, 1 } } },
  ["ㄶ"] = { { "ㄴ", { 0, 0, .44, 1 } }, { "ㅎ", { .52, 0, 1, 1 } } },
  ["ㄺ"] = { { "ㄹ", { 0, 0, .46, 1 } }, { "ㄱ", { .56, 0, 1, 1 } } },
  ["ㄻ"] = { { "ㄹ", { 0, 0, .46, 1 } }, { "ㅁ", { .56, 0, 1, 1 } } },
  ["ㄼ"] = { { "ㄹ", { 0, 0, .46, 1 } }, { "ㅂ", { .56, 0, 1, 1 } } },
  ["ㄿ"] = { { "ㄹ", { 0, 0, .46, 1 } }, { "ㅍ", { .56, 0, 1, 1 } } },
  ["ㅀ"] = { { "ㄹ", { 0, 0, .46, 1 } }, { "ㅎ", { .54, 0, 1, 1 } } },
  ["ㅄ"] = { { "ㅂ", { 0, 0, .44, 1 } }, { "ㅅ", { .54, 0, 1, 1 } } },
  ["ㅐ"] = { { "ㅏ", { 0, 0, .62, 1 } }, { "ㅣ", { .95, 0, .95, 1 } } },
  ["ㅒ"] = { { "ㅑ", { 0, 0, .62, 1 } }, { "ㅣ", { .95, 0, .95, 1 } } },
  ["ㅔ"] = { { "ㅓ", { 0, 0, .62, 1 } }, { "ㅣ", { .95, 0, .95, 1 } } },
  ["ㅖ"] = { { "ㅕ", { 0, 0, .62, 1 } }, { "ㅣ", { .95, 0, .95, 1 } } },
  ["ㅘ"] = { { "ㅗ", { 0, .45, .62, .75 } }, { "ㅏ", { .72, 0, 1, 1 } } },
  ["ㅙ"] = { { "ㅗ", { 0, .45, .5, .75 } }, { "ㅐ", { .58, 0, 1, 1 } } },
  ["ㅚ"] = { { "ㅗ", { 0, .45, .7, .75 } }, { "ㅣ", { .92, 0, .92, 1 } } },
  ["ㅝ"] = { { "ㅜ", { 0, .38, .6, .75 } }, { "ㅓ", { .55, 0, 1, 1 } } },
  ["ㅞ"] = { { "ㅜ", { 0, .38, .5, .75 } }, { "ㅔ", { .5, 0, 1, 1 } } },
  ["ㅟ"] = { { "ㅜ", { 0, .38, .7, .75 } }, { "ㅣ", { .92, 0, .92, 1 } } },
  ["ㅢ"] = { { "ㅡ", { 0, .62, .7, .62 } }, { "ㅣ", { .92, 0, .92, 1 } } },
}

local function jamo(ch)
  if BASE[ch] then return BASE[ch] end
  local c = assert(COMPOSED[ch], "no stroke data for " .. ch)
  local parts = {}
  for _, p in ipairs(c) do parts[#parts + 1] = fit(jamo(p[1]), p[2]) end
  return concat(table.unpack(parts))
end

local L_ = chars("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ")
local V_ = chars("ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ")
local T_ = chars("ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ")
local VERTICAL = { ["ㅏ"] = 1, ["ㅐ"] = 1, ["ㅑ"] = 1, ["ㅒ"] = 1, ["ㅓ"] = 1, ["ㅔ"] = 1, ["ㅕ"] = 1, ["ㅖ"] = 1, ["ㅣ"] = 1 }
local HORIZONTAL = { ["ㅗ"] = 1, ["ㅛ"] = 1, ["ㅜ"] = 1, ["ㅠ"] = 1, ["ㅡ"] = 1 }
local function decompose(ch)
  local s = utf8.codepoint(ch) - 0xAC00
  if s < 0 or s >= 11172 then return nil end
  local t = s % 28
  return L_[s // 588 + 1], V_[(s % 588) // 28 + 1], t > 0 and T_[t] or nil
end

---------------------------------------------------------------- font (ttx)
local font = { cmap = {}, adv = {}, glyf = {} }
do
  local x = readf(ttx_path)
  font.upm = tonumber(x:match("<unitsPerEm value=\"(%d+)\""))
  local hhea = x:match("<hhea>(.-)</hhea>")
  font.asc = tonumber(hhea:match("<ascent value=\"(-?%d+)\""))
  font.desc = -tonumber(hhea:match("<descent value=\"(-?%d+)\""))
  for code, name in x:gmatch("<map code=\"0x(%x+)\" name=\"([^\"]+)\"") do font.cmap[tonumber(code, 16)] = name end
  for name, w in x:gmatch("<mtx name=\"([^\"]+)\" width=\"(%d+)\"") do font.adv[name] = tonumber(w) end
  for name, body in x:gmatch("<TTGlyph name=\"([^\"]+)\"[^>]*>(.-)</TTGlyph>") do
    local g = { contours = {}, components = {} }
    for c in body:gmatch("<contour>(.-)</contour>") do
      local pts = {}
      for px, py, on in c:gmatch("<pt x=\"(-?%d+)\" y=\"(-?%d+)\" on=\"(%d)\"") do
        pts[#pts + 1] = { tonumber(px), tonumber(py), on == "1" }
      end
      g.contours[#g.contours + 1] = pts
    end
    for tag in body:gmatch("<component [^>]*>") do
      g.components[#g.components + 1] = { tag:match("glyphName=\"([^\"]+)\""), tonumber(tag:match(" x=\"(-?%d+)\"")), tonumber(tag:match(" y=\"(-?%d+)\"")) }
    end
    font.glyf[name] = g
  end
  for name, body in x:gmatch("<TTGlyph name=\"([^\"]+)\"[^>]*/>") do font.glyf[name] = { contours = {}, components = {} } end
end

-- Flattens a TrueType contour (quadratic, implied on-points) to a polygon.
local function flatten(pts)
  local n = #pts
  if n == 0 then return {} end
  local start
  for i = 1, n do if pts[i][3] then start = i; break end end
  local seq = {}
  if not start then -- all off-curve: start at the midpoint of the first two
    seq[1] = { (pts[1][1] + pts[2][1]) / 2, (pts[1][2] + pts[2][2]) / 2, true }
    for i = 1, n do seq[#seq + 1] = pts[i] end
  else
    for k = 0, n - 1 do seq[#seq + 1] = pts[(start - 1 + k) % n + 1] end
  end
  seq[#seq + 1] = seq[1]
  local poly = { { seq[1][1], seq[1][2] } }
  local cur = seq[1]
  local ctrl = nil
  local function quad(p0, c, p1)
    for k = 1, 6 do
      local t = k / 6; local u = 1 - t
      poly[#poly + 1] = { u * u * p0[1] + 2 * u * t * c[1] + t * t * p1[1], u * u * p0[2] + 2 * u * t * c[2] + t * t * p1[2] }
    end
  end
  for i = 2, #seq do
    local p = seq[i]
    if p[3] then
      if ctrl then quad(cur, ctrl, p) else poly[#poly + 1] = { p[1], p[2] } end
      cur, ctrl = p, nil
    else
      if ctrl then
        local mid = { (ctrl[1] + p[1]) / 2, (ctrl[2] + p[2]) / 2 }
        quad(cur, ctrl, mid)
        cur = mid
      end
      ctrl = p
    end
  end
  if ctrl then quad(cur, ctrl, seq[#seq]) end
  return poly
end

-- Polygons of a glyph in font units (components resolved).
local function polygons(name, dx, dy, acc)
  acc = acc or {}
  local g = font.glyf[name]
  if not g then return acc end
  for _, c in ipairs(g.contours) do
    local poly = {}
    for _, p in ipairs(flatten(c)) do poly[#poly + 1] = { p[1] + (dx or 0), p[2] + (dy or 0) } end
    acc[#acc + 1] = poly
  end
  for _, c in ipairs(g.components) do polygons(c[1], (dx or 0) + c[2], (dy or 0) + c[3], acc) end
  return acc
end

-- Font units -> the app's 0..1 cell (fontSize 0.8 of the cell, line height
-- 1.0 split by hhea ascent/descent, advance centred).
local SCALE = 0.8
local function to_cell(name)
  local adv = font.adv[name] or font.upm
  local base = 0.5 - SCALE / 2 + SCALE * font.asc / (font.asc + font.desc)
  return function(X, Y) return 0.5 + SCALE * (X - adv / 2) / font.upm, base - SCALE * Y / font.upm end
end

local function cell_polygons(ch)
  local name = font.cmap[utf8.codepoint(ch)]
  if not name then return nil end
  local f = to_cell(name)
  local out = {}
  for _, poly in ipairs(polygons(name)) do
    local o = {}
    for _, p in ipairs(poly) do local x, y = f(p[1], p[2]); o[#o + 1] = { x, y } end
    out[#out + 1] = o
  end
  return out
end

local function poly_bounds(polys)
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  for _, poly in ipairs(polys) do
    for _, p in ipairs(poly) do
      x0, y0, x1, y1 = math.min(x0, p[1]), math.min(y0, p[2]), math.max(x1, p[1]), math.max(y1, p[2])
    end
  end
  return { x0, y0, x1, y1 }
end

-- Stroke width in cell units, from the vertical bar ㅣ.
local SW
do
  local b = poly_bounds(assert(cell_polygons("ㅣ"), "font has no ㅣ"))
  SW = b[3] - b[1]
end
local function inset(b)
  local h = SW / 2
  local function ax(a0, a1)
    if a1 - a0 <= SW * 1.2 then local m = (a0 + a1) / 2; return m, m end
    return a0 + h, a1 - h
  end
  local x0, x1 = ax(b[1], b[3])
  local y0, y1 = ax(b[2], b[4])
  return { x0, y0, x1, y1 }
end

---------------------------------------------------------------- composition
-- Outlines merge where jamo touch, so blocks are not split by contour.
-- Instead each jamo is placed in its block position (a layout in the
-- glyph's bounds, u, v in 0..1), then snapped onto the ink: a small search
-- over shift and scale that keeps the medians on the centre of the
-- glyph's strokes (distance-to-background map of the rendered outline),
-- then the same for each stroke with a smaller shift.

-- Layout boxes {u0, v0, u1, v1} per block shape.
local function layout(v, final)
  if VERTICAL[v] then
    local wide = (v == "ㅣ") and { .9, 0, 1, 1 } or { .6, 0, 1, 1 }
    if not final then return { .0, .12, .56, .8 }, wide end
    return { 0, .05, .56, .5 }, { wide[1], 0, 1, .6 }, { .1, .66, .9, 1 }
  elseif HORIZONTAL[v] then
    if not final then return { .18, 0, .82, .5 }, v == "ㅡ" and { 0, .85, 1, .95 } or { 0, .52, 1, 1 } end
    return { .18, 0, .82, .3 }, { 0, .33, 1, .6 }, { .15, .66, .85, 1 }
  else
    if not final then return { .03, 0, .7, .52 }, { 0, 0, 1, 1 } end
    return { .03, 0, .62, .3 }, { 0, 0, 1, .62 }, { .1, .66, .9, 1 }
  end
end

-- ㄱ ㅋ ㄲ beside a vertical vowel: the downstroke sweeps down to the left.
local SIDE = {
  ["ㄱ"] = { { { .05, .1 }, { .92, .1 }, { .82, .5 }, { .55, .8 }, { .2, .97 } } },
  ["ㅋ"] = { { { .05, .1 }, { .92, .1 }, { .82, .5 }, { .55, .8 }, { .2, .97 } }, { { .1, .45 }, { .8, .45 } } },
}
SIDE["ㄲ"] = concat(fit(SIDE["ㄱ"], { 0, 0, .44, 1 }), fit(SIDE["ㄱ"], { .56, 0, 1, 1 }))

local RES = 160
local function ink_map(polys)
  local inside = {}
  for yy = 0, RES - 1 do
    local y = (yy + 0.5) / RES
    local xs = {}
    for _, poly in ipairs(polys) do
      for i = 1, #poly - 1 do
        local a, b = poly[i], poly[i + 1]
        if (a[2] <= y) ~= (b[2] <= y) then xs[#xs + 1] = a[1] + (y - a[2]) / (b[2] - a[2]) * (b[1] - a[1]) end
      end
    end
    table.sort(xs)
    for i = 1, #xs - 1, 2 do
      for xx = math.max(0, math.floor(xs[i] * RES + 0.5)), math.min(RES - 1, math.floor(xs[i + 1] * RES - 0.5)) do
        inside[yy * RES + xx] = true
      end
    end
  end
  -- chamfer distance to the background (3-4 metric), in pixels
  local d = {}
  local BIG = 1e9
  for i = 0, RES * RES - 1 do d[i] = inside[i] and BIG or 0 end
  local function at(x, y) if x < 0 or y < 0 or x >= RES or y >= RES then return 0 end return d[y * RES + x] end
  for y = 0, RES - 1 do
    for x = 0, RES - 1 do
      local i = y * RES + x
      if d[i] > 0 then
        d[i] = math.min(d[i], at(x - 1, y) + 3, at(x, y - 1) + 3, at(x - 1, y - 1) + 4, at(x + 1, y - 1) + 4)
      end
    end
  end
  for y = RES - 1, 0, -1 do
    for x = RES - 1, 0, -1 do
      local i = y * RES + x
      if d[i] > 0 then
        d[i] = math.min(d[i], at(x + 1, y) + 3, at(x, y + 1) + 3, at(x + 1, y + 1) + 4, at(x - 1, y + 1) + 4)
      end
    end
  end
  for i = 0, RES * RES - 1 do d[i] = d[i] / 3 end
  return d
end

local function samples(strokes)
  local pts = {}
  for _, s in ipairs(strokes) do
    for i = 1, #s - 1 do
      local a, b = s[i], s[i + 1]
      local n = math.max(1, math.ceil(math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2) / 0.015))
      for k = 0, n - 1 do pts[#pts + 1] = { a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n } end
    end
    pts[#pts + 1] = s[#s]
  end
  return pts
end

local function transform(strokes, c, sx, sy, dx, dy)
  local o = {}
  for _, s in ipairs(strokes) do
    local t = {}
    for _, p in ipairs(s) do t[#t + 1] = { c[1] + (p[1] - c[1]) * sx + dx, c[2] + (p[2] - c[2]) * sy + dy } end
    o[#o + 1] = t
  end
  return o
end

-- Best shift / scale of strokes onto the ink: mean distance to the
-- background along the medians, capped at half the stroke width.
local function snap(strokes, d, shifts, scales)
  local cap = SW / 2 * RES
  local pts = samples(strokes)
  local b = bounds(strokes)
  local c = { (b[1] + b[3]) / 2, (b[2] + b[4]) / 2 }
  local function score(sx, sy, dx, dy)
    local sum = 0
    for _, p in ipairs(pts) do
      local x = math.floor((c[1] + (p[1] - c[1]) * sx + dx) * RES)
      local y = math.floor((c[2] + (p[2] - c[2]) * sy + dy) * RES)
      local v = (x >= 0 and y >= 0 and x < RES and y < RES) and d[y * RES + x] or 0
      sum = sum + math.min(v, cap)
    end
    return sum / #pts
  end
  local best, bs = { 1, 1, 0, 0 }, score(1, 1, 0, 0)
  for _, sx in ipairs(scales) do
    for _, sy in ipairs(scales) do
      for _, dx in ipairs(shifts) do
        for _, dy in ipairs(shifts) do
          local s = score(sx, sy, dx, dy)
          -- prefer the smallest change among equal scores
          if s > bs + 1e-9 then best, bs = { sx, sy, dx, dy }, s end
        end
      end
    end
  end
  return transform(strokes, c, best[1], best[2], best[3], best[4])
end

local function range(a, b, step) local t = {} for x = a, b + 1e-9, step do t[#t + 1] = x end return t end
local JAMO_SHIFT, JAMO_SCALE = range(-0.06, 0.06, 0.015), { .85, .92, 1, 1.08, 1.16 }
local STROKE_SHIFT = range(-0.03, 0.03, 0.01)

-- Medians of one glyph in the cell; nil, reason when the font lacks it.
local function medians(ch)
  local polys = cell_polygons(ch)
  if not polys or #polys == 0 then return nil, "not in font" end
  local l, v, t = decompose(ch)
  if not l then -- a lone jamo: its strokes fill the glyph's bounds
    return fit(jamo(ch), inset(poly_bounds(polys))), ACCEPTED[ch]
  end
  local gb = poly_bounds(polys)
  local d = ink_map(polys)
  local function box(r)
    return { gb[1] + r[1] * (gb[3] - gb[1]), gb[2] + r[2] * (gb[4] - gb[2]), gb[1] + r[3] * (gb[3] - gb[1]), gb[2] + r[4] * (gb[4] - gb[2]) }
  end
  local rI, rV, rF = layout(v, t)
  local function place(ch2, r, side)
    local strokes = fit((side and SIDE[ch2]) or jamo(ch2), inset(box(r)))
    strokes = snap(strokes, d, JAMO_SHIFT, JAMO_SCALE)
    local out = {}
    for _, s in ipairs(strokes) do out[#out + 1] = snap({ s }, d, STROKE_SHIFT, { 1 })[1] end
    return out
  end
  local I = place(l, rI, VERTICAL[v] ~= nil)
  local V = place(v, rV)
  local F = t and place(t, rF) or {}
  -- Accepted orders of a jamo carry over, shifted to its place in the block.
  local acc = {}
  local total = #I + #V + #F
  local function shift(ch2, offset)
    for _, o in ipairs(ACCEPTED[ch2] or {}) do
      local full = {}
      for i = 1, total do full[i] = i end
      for k, idx in ipairs(o) do full[offset + k] = offset + idx end
      acc[#acc + 1] = full
    end
  end
  shift(l, 0); shift(v, #I); if t then shift(t, #I + #V) end
  return concat(I, V, F), (#acc > 0) and acc or nil
end

-- The syllables of words (--words) are placed more freely, as nobody looks
-- them over one by one: every simple jamo has a box of its own, and its edges,
-- then the corners of its strokes, move until strokes and ink lie on each
-- other, bars on bars and uprights on uprights. `ink`: the middle of the ink,
-- each place with its run (1 across, 2 down, 0 neither); `D[1]`, `D[2]`: how
-- far a place is from ink a bar, or an upright, may lie on.
local function middle(d)
  local cap, ink, runs = SW / 2 * RES, {}, {}
  local function deep(x, y) return x >= 0 and y >= 0 and x < RES and y < RES and d[y * RES + x] or 0 end
  -- The ridge of the ink, wherever it is thick or thin.
  local mid = {}
  for y = 0, RES - 1 do for x = 0, RES - 1 do
    local v = deep(x, y)
    if v >= cap * .35 then
      local top = v
      for dy = -2, 2 do for dx = -2, 2 do top = math.max(top, deep(x + dx, y + dy)) end end
      mid[y * RES + x] = v >= top - .8
    end
  end end
  local function on(x, y) return x >= 0 and y >= 0 and x < RES and y < RES and mid[y * RES + x] end
  local function len(x, y, dx, dy)
    local n = 1
    while on(x + dx * n, y + dy * n) do n = n + 1 end
    local m = 1
    while on(x - dx * m, y - dy * m) do m = m + 1 end
    return n + m - 1
  end
  for y = 0, RES - 1 do for x = 0, RES - 1 do
    if on(x, y) then
      local h, v = len(x, y, 1, 0), len(x, y, 0, 1)
      runs[y * RES + x] = h > 1.8 * v and 1 or v > 1.8 * h and 2 or 0
      -- Along slanted lines, or a thin ridge could fall between.
      if (x + 2 * y) % 5 == 0 then ink[#ink + 1] = { (x + .5) / RES, (y + .5) / RES, runs[y * RES + x] } end
    end
  end end
  local Ds = {}
  for run = 0, 2 do
    local D = {}
    for i = 0, RES * RES - 1 do D[i] = runs[i] and (run == 0 or runs[i] ~= 3 - run) and 0 or 1e9 end
    local function at(x, y) if x < 0 or y < 0 or x >= RES or y >= RES then return 1e9 end return D[y * RES + x] end
    for y = 0, RES - 1 do for x = 0, RES - 1 do local i = y * RES + x
      D[i] = math.min(D[i], at(x - 1, y) + 1, at(x, y - 1) + 1, at(x - 1, y - 1) + 1.4, at(x + 1, y - 1) + 1.4) end end
    for y = RES - 1, 0, -1 do for x = RES - 1, 0, -1 do local i = y * RES + x
      D[i] = math.min(D[i], at(x + 1, y) + 1, at(x, y + 1) + 1, at(x + 1, y + 1) + 1.4, at(x - 1, y + 1) + 1.4) end end
    Ds[run] = D
  end
  return ink, Ds
end

local function sparse(strokes, step)
  local pts = {}
  for _, s in ipairs(strokes) do
    for i = 1, #s - 1 do
      local a, b = s[i], s[i + 1]
      local w, h = math.abs(b[1] - a[1]), math.abs(b[2] - a[2])
      local run = w > 2 * h and 1 or h > 2 * w and 2 or 0
      local n = math.max(1, math.ceil(math.sqrt(w * w + h * h) / step))
      for k = i == 1 and 0 or 1, n do pts[#pts + 1] = { a[1] + (b[1] - a[1]) * k / n, a[2] + (b[2] - a[2]) * k / n, run } end
    end
  end
  return pts
end

-- What no block looks like: two strokes on one line, the right half of a
-- double letter left of the other, a part above the one it hangs under.
local function muddle(parts, drawn)
  local bad = 0
  local lines = {}
  for i, p in ipairs(parts) do
    local b = bounds(drawn[i])
    if p.after then
      local a = bounds(drawn[p.after])
      bad = bad + math.max(0, a[1] + a[3] - b[1] - b[3] + .04)
    end
    if p.under then
      local bar, arm = drawn[p.under][1], drawn[i][1]
      bad = bad + math.max(0, bar[2][2] - arm[1][2] + .05) + math.max(0, bar[2][1] - arm[2][1] + .05)
    end
    for j = 1, i - 1 do
      local over = bounds(drawn[j])
      if parts[j].row < p.row then bad = bad + math.max(0, over[4] - b[2] - .03) end
    end
    for _, s in ipairs(drawn[i]) do
      if #s == 2 then
        local w, h = math.abs(s[2][1] - s[1][1]), math.abs(s[2][2] - s[1][2])
        local k = h > w and 1 or 2
        local l = { k, (s[1][k] + s[2][k]) / 2, math.min(s[1][3 - k], s[2][3 - k]), math.max(s[1][3 - k], s[2][3 - k]) }
        for _, m in ipairs(lines) do
          if m[1] == k and math.abs(m[2] - l[2]) < .05 then bad = bad + math.max(0, math.min(m[4], l[4]) - math.max(m[3], l[3])) end
        end
        lines[#lines + 1] = l
      end
    end
  end
  return .01 * bad
end

-- How badly the parts (lists of strokes) and the ink miss each other.
local function misfit(parts, ink, D)
  local pts, off = {}, 0
  for _, p in ipairs(parts) do for _, q in ipairs(sparse(p, .03)) do pts[#pts + 1] = q end end
  for _, q in ipairs(pts) do
    local x, y = math.floor(q[1] * RES), math.floor(q[2] * RES)
    local v = (x >= 0 and y >= 0 and x < RES and y < RES) and D[q[3]][y * RES + x] / RES or .3
    off = off + math.min(v, .3) ^ 2
  end
  local bare = 0
  for _, i in ipairs(ink) do
    local best, x, y, run = .04, i[1], i[2], i[3]
    for _, q in ipairs(pts) do
      local dx, dy = q[1] - x, q[2] - y
      local e = dx * dx + dy * dy
      if e < best then
        if run > 0 and q[3] == 3 - run then e = e + .01 end
        if e < best then best = e end
      end
    end
    bare = bare + best
  end
  return off / #pts + bare / #ink
end

-- The font draws the tick of ㅊ and ㅎ lying down.
local LYING = {}
for _, ch in ipairs({ "ㅊ", "ㅎ" }) do LYING[ch] = concat({ { { .32, .06 }, { .68, .06 } } }, { table.unpack(BASE[ch], 2) }) end

local function pieces(ch, box, side)
  if LYING[ch] then return { { LYING[ch], box } } end
  if side and BASE[ch] and SIDE[ch] then return { { SIDE[ch], box } } end
  if BASE[ch] then return { { BASE[ch], box } } end
  local out = {}
  for _, p in ipairs(COMPOSED[ch]) do
    local r = p[2]
    local w, h = box[3] - box[1], box[4] - box[2]
    local sub = { box[1] + r[1] * w, box[2] + r[2] * h, box[1] + r[3] * w, box[2] + r[4] * h }
    for _, q in ipairs(pieces(p[1], sub, side)) do out[#out + 1] = q end
  end
  return out
end

local ROWS = { -- where the parts of a block may lie, to start from
  vertical = { { { 0, .1, .55, .8 }, { .62, 0, 1, 1 } } },
  horizontal = { { { .15, 0, .85, .5 }, { 0, .5, 1, 1 } }, { { .15, 0, .85, .62 }, { 0, .7, 1, 1 } } },
  mixed = { { { .05, 0, .62, .5 }, { 0, 0, 1, 1 } }, { { .05, 0, .62, .4 }, { 0, .05, 1, 1 } } },
  vertical_final = { { { 0, .02, .55, .52 }, { .62, 0, 1, .6 }, { .15, .68, .9, 1 } } },
  horizontal_final = {
    { { .18, 0, .82, .3 }, { 0, .35, 1, .55 }, { .15, .68, .85, 1 } },
    { { .18, 0, .82, .34 }, { 0, .44, 1, .66 }, { .15, .74, .85, 1 } },
  },
  mixed_final = { { { .05, 0, .6, .34 }, { 0, 0, 1, .66 }, { .15, .7, .9, 1 } } },
}

local MOVES = { { 1, 0, 1, 0 }, { 0, 1, 0, 1 }, { 1, 0, 0, 0 }, { 0, 1, 0, 0 }, { 0, 0, 1, 0 }, { 0, 0, 0, 1 } }
local function settle(parts, steps, ink, D)
  local drawn = {}
  for i, p in ipairs(parts) do drawn[i] = fit(p[1], p[2]) end
  local now = misfit(drawn, ink, D) + muddle(parts, drawn)
  for _, step in ipairs(steps) do
    for _ = 1, 3 do
      local moved = false
      for i, p in ipairs(parts) do
        for _, m in ipairs(MOVES) do
          for _, sign in ipairs({ 1, -1 }) do
            local b = {}
            for k = 1, 4 do b[k] = p[2][k] + m[k] * step * sign end
            if b[3] >= b[1] - 1e-9 and b[4] >= b[2] - 1e-9 then
              local was = drawn[i]
              drawn[i] = fit(p[1], b)
              local e = misfit(drawn, ink, D) + muddle(parts, drawn)
              if e < now - 1e-9 then now, p[2], moved = e, b, true else drawn[i] = was end
            end
          end
        end
      end
      if not moved then break end
    end
  end
  return drawn, now
end

local function freely(ch)
  local polys = cell_polygons(ch)
  if not polys or #polys == 0 then return nil, "not in font" end
  local l, v, t = decompose(ch)
  local gb = inset(poly_bounds(polys))
  local ink, D = middle(ink_map(polys))
  local kind = (VERTICAL[v] and "vertical" or HORIZONTAL[v] and "horizontal" or "mixed") .. (t and "_final" or "")
  math.randomseed(utf8.codepoint(ch), 7)
  local tried = {}
  for try = 1, 28 do
    local rows = ROWS[kind][(try - 1) % #ROWS[kind] + 1]
    local parts = {}
    for k, c in ipairs({ l, v, t }) do
      local r = rows[k]
      local w, h = gb[3] - gb[1], gb[4] - gb[2]
      local found = pieces(c, { gb[1] + r[1] * w, gb[2] + r[2] * h, gb[1] + r[3] * w, gb[2] + r[4] * h }, k == 1 and VERTICAL[v] ~= nil)
      -- Over a final the bar of ㅝ lies lower in its part of the block.
      if k == 2 and v == "ㅝ" and t then
        local b = found[1][2]
        found[1][2] = { b[1], b[2] + .2 * h, b[3], b[4] + .1 * h }
      end
      for n, p in ipairs(found) do
        -- A final hangs under the rest, a lying vowel under its initial.
        p.row = k == 3 and 2 or k == 2 and HORIZONTAL[v] and 1 or 0
        if n > 1 and k ~= 2 then p.after = #parts end
        -- The arm of ㅝ and ㅞ lies under the bar.
        if n == 2 and (v == "ㅝ" or v == "ㅞ") then p.under = #parts end
        -- The first tries start from the layout, the others beside it.
        if try > #ROWS[kind] then
          local x, y = (math.random() - .5) * .18, (math.random() - .5) * .22
          p[2] = { p[2][1] + x, p[2][2] + y, p[2][3] + x, p[2][4] + y }
        end
        parts[#parts + 1] = p
      end
    end
    local drawn, e = settle(parts, { .1, .04 }, ink, D)
    tried[#tried + 1] = { parts, e }
  end
  table.sort(tried, function(a, b) return a[2] < b[2] end)
  local best, least
  for n = 1, 4 do
    local drawn, now = settle(tried[n][1], { .05, .025, .012, .006 }, ink, D)
    if not least or now < least then best, least = drawn, now end
  end
  -- The corners, a little: a bar that rises, a foot that sweeps.
  local first = {}
  for _, strokes in ipairs(best) do for _, s in ipairs(strokes) do for _, q in ipairs(s) do first[q] = { q[1], q[2] } end end end
  local function cost()
    local bent = 0
    for q, f in pairs(first) do bent = bent + (q[1] - f[1]) ^ 2 + (q[2] - f[2]) ^ 2 end
    return misfit(best, ink, D) + .02 * bent
  end
  local now = cost()
  for _, step in ipairs({ .03, .015, .008, .015, .008 }) do
    for _, strokes in ipairs(best) do
      for _, s in ipairs(strokes) do
        if #s <= 5 then
          for _, q in ipairs(s) do
            for _, m in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
              local x, y = q[1], q[2]
              q[1], q[2] = x + m[1] * step, y + m[2] * step
              local e = cost()
              if e < now - 1e-9 then now = e else q[1], q[2] = x, y end
            end
          end
        end
      end
    end
  end
  local all = concat(table.unpack(best))
  -- Ink no stroke reaches, or a stroke off the ink: no strokes for it.
  local pts, bare, off = sparse(all, .015), 0, 0
  for _, i in ipairs(ink) do
    local e = 1
    for _, q in ipairs(pts) do e = math.min(e, (q[1] - i[1]) ^ 2 + (q[2] - i[2]) ^ 2) end
    bare = math.max(bare, math.sqrt(e))
  end
  for _, q in ipairs(pts) do off = math.max(off, D[0][math.floor(q[2] * RES) * RES + math.floor(q[1] * RES)] / RES) end
  if bare > .082 or off > .06 then return nil, ("ink %.3f from the strokes, strokes %.3f off the ink"):format(bare, off) end
  return all, nil, now
end

if debug_glyphs then -- contour bounds in the glyph's own bounds (u, v)
  for _, ch in ipairs(chars(debug_glyphs)) do
    local polys = cell_polygons(ch)
    local gb = poly_bounds(polys)
    print(ch, ("SW %.3f, glyph %.2f..%.2f x %.2f..%.2f"):format(SW, gb[1], gb[3], gb[2], gb[4]))
    for _, poly in ipairs(polys) do
      local b = poly_bounds({ poly })
      print(("  u %.2f-%.2f  v %.2f-%.2f"):format((b[1] - gb[1]) / (gb[3] - gb[1]), (b[3] - gb[1]) / (gb[3] - gb[1]),
        (b[2] - gb[2]) / (gb[4] - gb[2]), (b[4] - gb[2]) / (gb[4] - gb[2])))
    end
  end
  os.exit(0)
end

---------------------------------------------------------------- output
local function resample(pts)
  local L = { 0 }
  for i = 2, #pts do
    local dx, dy = pts[i][1] - pts[i - 1][1], pts[i][2] - pts[i - 1][2]
    L[i] = L[i - 1] + math.sqrt(dx * dx + dy * dy)
  end
  local total = L[#L]
  local n = math.max(4, math.min(24, math.ceil(total / 0.025) + 1))
  local out, j = {}, 1
  for k = 0, n - 1 do
    local target = total * k / (n - 1)
    while j < #pts - 1 and L[j + 1] < target do j = j + 1 end
    local seg = L[j + 1] - L[j]
    local tt = seg > 0 and (target - L[j]) / seg or 0
    out[#out + 1] = { pts[j][1] + tt * (pts[j + 1][1] - pts[j][1]), pts[j][2] + tt * (pts[j + 1][2] - pts[j][2]) }
  end
  return out
end
local function r4(x) return math.floor(x * 10000 + 0.5) / 10000 end

local pack = json.decode(readf(repo .. "assets/content/hang-ko.json"))
if words then
  local codes = {}
  for code in pairs(font.cmap) do
    if code >= 0xAC00 and code <= 0xD7A3 then codes[#codes + 1] = code end
  end
  table.sort(codes)
  pack = { items = {} }
  for i, code in ipairs(codes) do pack.items[i] = { glyph = utf8.char(code) } end
end
-- The free fit is slow: other processes each do a share of the syllables and
-- hand back lines of "code, error, strokes".
if part then
  local k, n = part:match("(%d+)/(%d+)")
  for i, it in ipairs(pack.items) do
    if i % n == tonumber(k) then
      local strokes, why, least = freely(it.glyph)
      local t = {}
      for j, s in ipairs(strokes or {}) do
        local q = {}
        for m, p in ipairs(s) do q[m] = ("%.5f %.5f"):format(p[1], p[2]) end
        t[j] = table.concat(q, " ")
      end
      print(it.glyph .. "\t" .. (why or ("%.6f"):format(least)) .. "\t" .. table.concat(t, "|"))
    end
  end
  os.exit(0)
end
local done = {}
if words then
  local shares = {}
  for k = 0, jobs - 1 do shares[k] = io.popen(("lua '%s' '%s' --words --part %d/%d"):format(arg[0], ttx_path, k, jobs)) end
  for k = 0, jobs - 1 do
    for line in shares[k]:lines() do
      local ch, note, rest = line:match("^(.-)\t(.-)\t(.*)$")
      local strokes = {}
      for one in rest:gmatch("[^|]+") do
        local s = {}
        for x, y in one:gmatch("(%S+) (%S+)") do s[#s + 1] = { tonumber(x), tonumber(y) } end
        strokes[#strokes + 1] = s
      end
      done[ch] = #strokes > 0 and { strokes, nil, tonumber(note) } or { nil, note }
    end
    shares[k]:close()
  end
end
local function shared(ch) return table.unpack(done[ch], 1, 3) end
local glyphs, missing = {}, {}
local results = {}
os.execute("mkdir -p '" .. out .. "'")
for _, it in ipairs(pack.items) do
  local ch = it.glyph
  local strokes, acc, least = (words and shared or medians)(ch)
  if least then print(ch, ("%.6f"):format(least)) end
  if not strokes then
    missing[#missing + 1] = ch .. " (" .. tostring(acc) .. ")"
  else
    if it.strokeCount and it.strokeCount ~= #strokes then
      missing[#missing + 1] = ("%s (stroke count %d, pack says %d)"):format(ch, #strokes, it.strokeCount)
    end
    local js = json.array({})
    for _, s in ipairs(strokes) do
      local m = json.array({})
      for _, p in ipairs(resample(s)) do m[#m + 1] = json.array({ r4(p[1]), r4(p[2]) }) end
      js[#js + 1] = { median = m }
    end
    local orders = json.array({})
    for _, o in ipairs(acc or {}) do
      local z = json.array({})
      for k, i in ipairs(o) do z[k] = i - 1 end
      orders[#orders + 1] = z
    end
    writef(("%s/%04x.json"):format(out, utf8.codepoint(ch)), json.encode({
      glyph = ch, source = "escriba Hangul strokes (tool/refs/hangul.lua), fitted to Gowun Dodum",
      license = "GPL-3.0 (escriba)", strokes = js, acceptedOrders = orders,
    }) .. "\n")
    glyphs[#glyphs + 1] = ch
    results[#results + 1] = { ch, strokes }
  end
end
local idx = json.array({})
for i, g in ipairs(glyphs) do idx[i] = g end
writef(out .. "/index.json", json.encode({ set = words and "hangul_words" or "hangul", glyphs = idx }) .. "\n")
writef(out .. "/NOTICE.txt", table.concat({
  "Reference medians for the Hangul jamo and syllable blocks, drawn for escriba by",
  "tool/refs/hangul.lua (original work, no upstream stroke data; see",
  "docs/research/hangul.md). Stroke order: the standard school order (top to bottom,",
  "left to right; initial, vowel, final). Positions are fitted to the outlines of",
  "Gowun Dodum (SIL OFL 1.1, assets/fonts/script/OFL-GowunDodum.txt); no outline data",
  "is stored here. Same licence as escriba (GPL-3.0).", "" }, "\n"))
print(("wrote %d Hangul references to %s; %d problems: %s"):format(#glyphs, out, #missing, #missing > 0 and table.concat(missing, ", ") or "none"))

---------------------------------------------------------------- preview
-- A contact sheet (PNG): the glyph outline in grey, the medians coloured by
-- stroke, a dot at each stroke's start.
if preview then
  local cell, cols = 120, 12
  local rows = math.ceil(#results / cols)
  local W, H = cols * cell, rows * cell
  local img = {}
  for i = 1, W * H * 3 do img[i] = 255 end
  local function px(x, y, r, g, b)
    x, y = math.floor(x), math.floor(y)
    if x < 0 or y < 0 or x >= W or y >= H then return end
    local i = (y * W + x) * 3
    img[i + 1], img[i + 2], img[i + 3] = r, g, b
  end
  local COL = { { 220, 30, 30 }, { 30, 120, 220 }, { 30, 160, 60 }, { 200, 120, 0 }, { 150, 40, 180 }, { 0, 160, 160 }, { 120, 80, 40 }, { 230, 60, 160 } }
  for n, r in ipairs(results) do
    local ox, oy = ((n - 1) % cols) * cell, ((n - 1) // cols) * cell
    -- outline fill, even-odd scanlines
    local polys = cell_polygons(r[1])
    for yy = 0, cell - 1 do
      local y = (yy + 0.5) / cell
      local xs = {}
      for _, poly in ipairs(polys) do
        for i = 1, #poly - 1 do
          local a, b = poly[i], poly[i + 1]
          if (a[2] <= y) ~= (b[2] <= y) then xs[#xs + 1] = a[1] + (y - a[2]) / (b[2] - a[2]) * (b[1] - a[1]) end
        end
      end
      table.sort(xs)
      for i = 1, #xs - 1, 2 do
        for xx = math.floor(xs[i] * cell), math.floor(xs[i + 1] * cell) do px(ox + xx, oy + yy, 200, 200, 200) end
      end
    end
    for k = 0, cell - 1 do px(ox + k, oy, 120, 120, 120); px(ox, oy + k, 120, 120, 120) end
    for si, s in ipairs(r[2]) do
      local c = COL[(si - 1) % #COL + 1]
      local rs = resample(s)
      for i = 1, #rs - 1 do
        local a, b = rs[i], rs[i + 1]
        local steps = math.max(1, math.floor(math.max(math.abs(b[1] - a[1]), math.abs(b[2] - a[2])) * cell * 2))
        for k = 0, steps do
          local x = (a[1] + (b[1] - a[1]) * k / steps) * cell
          local y = (a[2] + (b[2] - a[2]) * k / steps) * cell
          px(ox + x, oy + y, c[1], c[2], c[3]); px(ox + x + 1, oy + y, c[1], c[2], c[3])
        end
      end
      local s0 = rs[1]
      for dx = -2, 2 do for dy = -2, 2 do px(ox + s0[1] * cell + dx, oy + s0[2] * cell + dy, c[1], c[2], c[3]) end end
    end
  end
  -- minimal PNG writer (stored deflate blocks)
  local crc_t = {}
  for i = 0, 255 do
    local c = i
    for _ = 1, 8 do c = (c & 1) == 1 and (0xEDB88320 ~ (c >> 1)) or (c >> 1) end
    crc_t[i] = c
  end
  local function crc(s)
    local c = 0xFFFFFFFF
    for i = 1, #s do c = crc_t[(c ~ s:byte(i)) & 0xFF] ~ (c >> 8) end
    return c ~ 0xFFFFFFFF
  end
  local function chunk(typ, data) return string.pack(">I4", #data) .. typ .. data .. string.pack(">I4", crc(typ .. data)) end
  local rowsz = {}
  for y = 0, H - 1 do
    local t = { "\0" }
    for x = 0, W - 1 do local i = (y * W + x) * 3; t[#t + 1] = string.char(img[i + 1], img[i + 2], img[i + 3]) end
    rowsz[#rowsz + 1] = table.concat(t)
  end
  local raw = table.concat(rowsz)
  local a, b = 1, 0
  for i = 1, #raw do a = (a + raw:byte(i)) % 65521; b = (b + a) % 65521 end
  local z = { "\x78\x01" }
  local pos = 1
  while pos <= #raw do
    local blk = raw:sub(pos, pos + 65534)
    pos = pos + #blk
    z[#z + 1] = string.char(pos > #raw and 1 or 0) .. string.pack("<I2I2", #blk, (~#blk) & 0xFFFF) .. blk
  end
  z[#z + 1] = string.pack(">I4", (b << 16) | a)
  writef(preview, "\137PNG\r\n\26\n" .. chunk("IHDR", string.pack(">I4I4BBBBB", W, H, 8, 2, 0, 0, 0))
    .. chunk("IDAT", table.concat(z)) .. chunk("IEND", ""))
  print("preview: " .. preview)
end
