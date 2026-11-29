#!/usr/bin/env lua
-- basic_strokes.lua — write reference medians for the Han basic strokes
-- (the "strokes" tier items hans.stroke-* / hant.stroke-*, CJK Strokes block
-- U+31C0..U+31EF) into assets/refs/strokes/<codepoint>.json.
--
--   lua tool/refs/basic_strokes.lua [assets/refs/strokes]
--
-- The medians are drawn for escriba (no upstream data): each stroke is a
-- polyline in the 0..1 box, y down, in writing direction, traced over the
-- LXGW WenKai model glyph of the stroke (as the app renders it, centred). Same file shape as refs.lua writes, so the app's
-- RefGlyphLoader, the stroke-order demo and the stroke matcher use them as
-- they use character references.
package.path = arg[0]:gsub("[^/]+$", "") .. "?.lua;" .. package.path
local json = require("json")

local OUT = arg[1] or "assets/refs/strokes"

-- strokeCode (content packs' extra.strokeCode) -> glyph, median
local STROKES = {
  { "H",    "㇐", { {.08,.43}, {.50,.40}, {.92,.38} } },                                   -- 横 horizontal
  { "S",    "㇑", { {.49,.03}, {.49,.45}, {.49,.85} } },                                   -- 竖 vertical
  { "P",    "㇒", { {.78,.03}, {.66,.30}, {.50,.57}, {.13,.80} } },                       -- 撇 left-falling
  { "N",    "㇏", { {.26,.10}, {.40,.35}, {.57,.57}, {.92,.82} } },                       -- 捺 right-falling
  { "D",    "㇔", { {.34,.28}, {.50,.41}, {.63,.53} } },                                   -- 点 dot
  { "T",    "㇀", { {.20,.50}, {.50,.43}, {.80,.36} } },                                   -- 提 rising
  { "HZ",   "㇕", { {.14,.09}, {.44,.07}, {.73,.05}, {.72,.45}, {.72,.85} } },            -- 横折
  { "SZ",   "㇗", { {.24,.10}, {.24,.45}, {.24,.78}, {.56,.77}, {.89,.75} } },            -- 竖折
  { "HG",   "㇖", { {.17,.12}, {.50,.11}, {.84,.10}, {.73,.29} } },                       -- 横钩
  { "SG",   "㇚", { {.51,.02}, {.52,.45}, {.52,.84}, {.31,.71} } },                       -- 竖钩
  { "HZG",  "㇆", { {.14,.12}, {.48,.09}, {.81,.06}, {.81,.45}, {.81,.84}, {.58,.74} } }, -- 横折钩
  { "SWG",  "㇟", { {.27,.03}, {.28,.40}, {.29,.70}, {.40,.80}, {.79,.78}, {.89,.50} } }, -- 竖弯钩
  { "SP",   "㇓", { {.57,.03}, {.56,.40}, {.48,.64}, {.21,.84} } },                       -- 竖撇
  { "HP",   "㇇", { {.20,.13}, {.46,.12}, {.72,.10}, {.50,.48}, {.08,.84} } },            -- 横撇
  { "PZ",   "㇜", { {.49,.05}, {.32,.42}, {.14,.78}, {.50,.77}, {.88,.76} } },            -- 撇折
  { "PD",   "㇛", { {.60,.03}, {.44,.24}, {.28,.45}, {.46,.65}, {.65,.87} } },            -- 撇点
  { "SW",   "㇄", { {.43,.04}, {.43,.40}, {.44,.66}, {.55,.76}, {.86,.73} } },            -- 竖弯
  { "WG",   "㇁", { {.42,.05}, {.55,.30}, {.60,.55}, {.60,.80}, {.40,.73} } },            -- 弯钩
  { "BXG",  "㇃", { {.29,.14}, {.32,.40}, {.48,.56}, {.70,.63}, {.78,.57}, {.64,.32} } },            -- 卧钩
  { "XG",   "㇂", { {.42,.02}, {.50,.30}, {.62,.58}, {.86,.84}, {.92,.58} } },            -- 斜钩
  { "HZWG", "㇈", { {.14,.15}, {.40,.14}, {.66,.13}, {.64,.45}, {.64,.74}, {.78,.80}, {.88,.78}, {.94,.56} } }, -- 横折弯钩
}

local function write(path, s)
  local f = assert(io.open(path, "w")); f:write(s); f:close()
end

local glyphs = json.array()
for _, s in ipairs(STROKES) do
  local code, glyph, pts = s[1], s[2], s[3]
  local median = json.array()
  for _, p in ipairs(pts) do median[#median + 1] = json.array({ p[1], p[2] }) end
  local doc = {
    glyph = glyph,
    source = "escriba basic strokes (" .. code .. ")",
    license = "GPL-3.0 (escriba)",
    strokes = json.array({ { median = median } }),
    acceptedOrders = json.array(),
  }
  write(("%s/%04x.json"):format(OUT, utf8.codepoint(glyph)), json.encode(doc))
  glyphs[#glyphs + 1] = glyph
end
write(OUT .. "/index.json", json.encode({ glyphs = glyphs }))
write(OUT .. "/NOTICE.txt",
  "Reference medians for the Han basic strokes, drawn for escriba by\n" ..
  "tool/refs/basic_strokes.lua (no upstream data). Same licence as escriba.\n")
print(("wrote %d stroke references to %s"):format(#STROKES, OUT))
