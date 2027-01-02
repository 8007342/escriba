#!/usr/bin/env lua
-- refs.lua — import open reference stroke data into assets/refs/.
--
--   lua tool/refs/refs.lua fetch <download_dir>       (dir must be new or empty)
--   lua tool/refs/refs.lua build <download_dir> [assets/refs]
--   lua tool/refs/refs.lua fetch-kana <download_dir>  (all hira + kana from packs)
--   lua tool/refs/refs.lua build-kana <download_dir> [assets/refs]
--   lua tool/refs/refs.lua fetch-words <download_dir> (kanji of the scribbles)
--   lua tool/refs/refs.lua build-words <download_dir> [assets/refs]
--
-- Sources (pinned):
--   * hanzi-writer-data 2.0.1 (Make Me a Hanzi graphics, Arphic Public License):
--     per-character JSON with `medians` in the 1024² MMAH space, y up, with
--     the box spanning y = -124..900. Starter Han characters only, both the
--     simplified and the traditional form (read from the content seed).
--   * KanjiVG r20250816 (CC BY-SA 3.0, Ulrich Apel and contributors): SVG
--     stroke paths in a 109² box, y down. Starter kanji and all kana items
--     (basic, dakuten/handakuten, small, and composed yōon) from hira.json + kana.json.
--   * AnimCJK graphicsZhHant.txt (Arphic Public License): the Taiwan stroke order
--     of the characters in TAIWAN below, in the same space as Make Me a Hanzi.
--
-- Output: assets/refs/<set>/<codepoint>.json
--   {glyph, source, license, strokes:[{median:[[x,y],...]}], acceptedOrders:[]}
-- normalised to a 0..1 box, y down, plus assets/refs/<set>/index.json and the
-- licence files. Downloaded files are data only; nothing is executed from them.
package.path = arg[0]:gsub("[^/]+$", "") .. "?.lua;" .. package.path
local json = require("json")
local lfs = require("lfs")

local HWD = "https://cdn.jsdelivr.net/npm/hanzi-writer-data@2.0.1/"
local KVG_TAG = "r20250816"
local KVG = "https://raw.githubusercontent.com/KanjiVG/kanjivg/" .. KVG_TAG .. "/"
local MMAH = "https://raw.githubusercontent.com/skishore/makemeahanzi/bddc96d41bef78427ed0e034e9f7e31d71fd1b92/"

local ACJK_COMMIT = "5bcfadee2ecdea8f87bea22fef6985017b116191"
local ACJK = "https://raw.githubusercontent.com/parsimonhi/animCJK/" .. ACJK_COMMIT .. "/"

-- Traditional characters Taiwan writes in another order than the mainland, and
-- the mainland order as well, as 0-based indices into the Taiwan strokes.
-- 花 differs too, but the app's model font draws its top the mainland way.
local TAIWAN = {
  { "我", { 0, 1, 2, 3, 4, 6, 5 } },
  { "國", { 0, 1, 2, 3, 4, 5, 6, 7, 9, 8, 10 } },
  { "學", { 4, 5, 6, 7, 0, 1, 2, 3, 8, 9, 10, 11, 12, 13, 14, 15 } },
}

-- The Arphic Public License (2a) asks every changed file to say how and when
-- it was changed. Change the date together with the conversion.
local MODIFIED = {
  han = "2026-11-28, escriba: outlines dropped, medians re-scaled to a 0..1 box with y pointing down",
  hant = "2026-12-31, escriba: outlines dropped, medians re-scaled to a 0..1 box with y pointing down, the mainland stroke order added as accepted",
}

local script_dir = arg[0]:gsub("[^/]+$", "")
local repo = script_dir .. "../../"
local seed = repo .. "docs/research/content-seed/"
local content_dir = repo .. "assets/content/"

local function readf(p) local f = assert(io.open(p, "rb")); local s = f:read("a"); f:close(); return s end
local function writef(p, s) local f = assert(io.open(p, "wb")); f:write(s); f:close() end
local function exists(p) return lfs.attributes(p) ~= nil end
local function q(s) return "'" .. tostring(s):gsub("'", "'\\''") .. "'" end
local function chars(s) local t = {}; for _, c in utf8.codes(s) do t[#t + 1] = utf8.char(c) end; return t end
local function cphex(ch)
  local parts = {}
  for _, c in utf8.codes(ch) do parts[#parts + 1] = ("%04x"):format(c) end
  return table.concat(parts, "_")
end
local function urlenc(s) return (s:gsub("[^%w%-_.~]", function(c) return ("%%%02X"):format(c:byte()) end)) end

-- All kana items (basic, dakuten, small, yōon) from hira.json + kana.json.
local function kana_set()
  local seen, out = {}, {}
  -- Not items of their own, but a word needs them for their own cell (きょう).
  for _, g in ipairs({ "ゃ", "ゅ", "ょ", "ャ", "ュ", "ョ" }) do seen[g] = true; out[#out + 1] = g end
  for _, f in ipairs({ "hira.json", "kana.json" }) do
    local d = json.decode(readf(content_dir .. f))
    for _, it in ipairs(d.items) do
      if not seen[it.glyph] then seen[it.glyph] = true; out[#out + 1] = it.glyph end
    end
  end
  return out
end

-- Unique single codepoints needed to render every kana (including yōon parts).
local function kana_single_chars()
  local seen, out = {}, {}
  for _, g in ipairs(kana_set()) do
    for _, c in ipairs(chars(g)) do
      if not seen[c] then seen[c] = true; out[#out + 1] = c end
    end
  end
  return out
end

-- Character sets from the content seed.
local function han_set()
  local h = json.decode(readf(seed .. "hanzi_starter.json"))
  local seen, out = {}, {}
  for _, c in ipairs(h.characters) do
    for _, f in ipairs({ c.simplified, c.traditional }) do
      if f and f ~= json.null and not seen[f] then seen[f] = true; out[#out + 1] = f end
    end
  end
  return out
end
local function kanji_set()
  local k = json.decode(readf(seed .. "kanji_starter.json"))
  local out = {}
  for _, c in ipairs(k.kanji_list) do out[#out + 1] = c.kanji end
  return out
end

local function curl(url, dest)
  local ok = os.execute("curl -sSfL --retry 3 -o " .. q(dest) .. " " .. q(url))
  if not ok then os.remove(dest) end
  return ok
end

local function fetch(dl)
  if exists(dl) then
    for f in lfs.dir(dl) do
      if f ~= "." and f ~= ".." then error("download dir must be new or empty: " .. dl) end
    end
  else assert(lfs.mkdir(dl)) end
  for _, d in ipairs({ "han", "hant", "kvg", "lic" }) do lfs.mkdir(dl .. "/" .. d) end
  local missing = {}
  for _, ch in ipairs(han_set()) do
    if not curl(HWD .. urlenc(ch) .. ".json", dl .. "/han/" .. cphex(ch) .. ".json") then missing[#missing + 1] = "han:" .. ch end
  end
  local kv = {}
  for _, ch in ipairs(kanji_set()) do kv[#kv + 1] = ch end
  for _, ch in ipairs(kana_single_chars()) do kv[#kv + 1] = ch end
  for _, ch in ipairs(kv) do
    local name = ("%05x"):format(utf8.codepoint(ch))
    if not curl(KVG .. "kanji/" .. name .. ".svg", dl .. "/kvg/" .. name .. ".svg") then missing[#missing + 1] = "kvg:" .. ch end
  end
  if not curl(ACJK .. "graphicsZhHant.txt", dl .. "/hant/graphicsZhHant.txt") then missing[#missing + 1] = "graphicsZhHant.txt" end
  curl(ACJK .. "licenses/COPYING.txt", dl .. "/lic/ANIMCJK-COPYING")
  curl(MMAH .. "APL/english/ARPHICPL.TXT", dl .. "/lic/ARPHICPL.TXT")
  curl(MMAH .. "COPYING", dl .. "/lic/MMAH-COPYING")
  curl(KVG .. "COPYING", dl .. "/lic/KANJIVG-COPYING")
  print("fetch done; missing: " .. (#missing > 0 and table.concat(missing, " ") or "none"))
end

local function fetch_kana(dl)
  if not exists(dl) then assert(lfs.mkdir(dl)) end
  lfs.mkdir(dl .. "/kvg"); lfs.mkdir(dl .. "/lic")
  local missing = {}
  for _, ch in ipairs(kana_single_chars()) do
    local name = ("%05x"):format(utf8.codepoint(ch))
    local dest = dl .. "/kvg/" .. name .. ".svg"
    if not exists(dest) then
      if not curl(KVG .. "kanji/" .. name .. ".svg", dest) then missing[#missing + 1] = "kvg:" .. ch end
    end
  end
  if not exists(dl .. "/lic/KANJIVG-COPYING") then curl(KVG .. "COPYING", dl .. "/lic/KANJIVG-COPYING") end
  print("fetch-kana done (" .. #kana_single_chars() .. " svgs); missing: " .. (#missing > 0 and table.concat(missing, " ") or "none"))
end

-- SVG path → polyline (absolute coordinates). Supports M m L l H h V v C c S s Q q T t Z z.
local function path_points(d)
  local toks = {}
  for cmd, args in d:gmatch("([MmLlHhVvCcSsQqTtZz])([^MmLlHhVvCcSsQqTtZz]*)") do
    local nums = {}
    for n in args:gmatch("[-+]?%d*%.?%d+") do nums[#nums + 1] = tonumber(n) end
    toks[#toks + 1] = { cmd, nums }
  end
  local pts, x, y, sx, sy, lcx, lcy, lastcmd = {}, 0, 0, 0, 0, nil, nil, nil
  local function add(px, py) pts[#pts + 1] = { px, py } end
  local function cubic(x1, y1, x2, y2, x3, y3)
    for k = 1, 12 do
      local t = k / 12; local u = 1 - t
      add(u * u * u * x + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t * t * t * x3,
          u * u * u * y + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t * t * t * y3)
    end
    lcx, lcy, x, y = x2, y2, x3, y3
  end
  for _, tk in ipairs(toks) do
    local c, a = tk[1], tk[2]
    local rel = c:lower() == c
    local C = c:upper()
    local i = 1
    repeat
      local ox, oy = rel and x or 0, rel and y or 0
      if C == "M" then
        x, y = a[i] + ox, a[i + 1] + oy; sx, sy = x, y; add(x, y); i = i + 2; C = "L"
        lcx = nil
      elseif C == "L" then x, y = a[i] + ox, a[i + 1] + oy; add(x, y); i = i + 2; lcx = nil
      elseif C == "H" then x = a[i] + (rel and x or 0); add(x, y); i = i + 1; lcx = nil
      elseif C == "V" then y = a[i] + (rel and y or 0); add(x, y); i = i + 1; lcx = nil
      elseif C == "C" then
        cubic(a[i] + ox, a[i + 1] + oy, a[i + 2] + ox, a[i + 3] + oy, a[i + 4] + ox, a[i + 5] + oy); i = i + 6
      elseif C == "S" then
        local x1, y1 = x, y
        if lcx and (lastcmd == "C" or lastcmd == "S") then x1, y1 = 2 * x - lcx, 2 * y - lcy end
        cubic(x1, y1, a[i] + ox, a[i + 1] + oy, a[i + 2] + ox, a[i + 3] + oy); i = i + 4
      elseif C == "Q" then
        local qx, qy = a[i] + ox, a[i + 1] + oy
        cubic(x + 2 / 3 * (qx - x), y + 2 / 3 * (qy - y), a[i + 2] + ox + 2 / 3 * (qx - a[i + 2] - ox),
          a[i + 3] + oy + 2 / 3 * (qy - a[i + 3] - oy), a[i + 2] + ox, a[i + 3] + oy)
        i = i + 4
      elseif C == "T" then add(a[i] + ox, a[i + 1] + oy); x, y = a[i] + ox, a[i + 1] + oy; i = i + 2
      elseif C == "Z" then x, y = sx, sy; add(x, y)
      end
      lastcmd = C
    until i > #a
  end
  return pts
end

-- Resample a polyline to at most n points spaced evenly along its length.
local function simplify(pts, n)
  if #pts <= 2 then return pts end
  local L = { 0 }
  for i = 2, #pts do
    local dx, dy = pts[i][1] - pts[i - 1][1], pts[i][2] - pts[i - 1][2]
    L[i] = L[i - 1] + math.sqrt(dx * dx + dy * dy)
  end
  local total = L[#L]
  if total == 0 then return { pts[1] } end
  local out, j = {}, 1
  for k = 0, n - 1 do
    local target = total * k / (n - 1)
    while j < #pts - 1 and L[j + 1] < target do j = j + 1 end
    local seg = L[j + 1] - L[j]
    local t = seg > 0 and (target - L[j]) / seg or 0
    out[#out + 1] = { pts[j][1] + t * (pts[j + 1][1] - pts[j][1]), pts[j][2] + t * (pts[j + 1][2] - pts[j][2]) }
  end
  return out
end

local function round4(v) return math.floor(v * 10000 + 0.5) / 10000 end
local function norm_stroke(pts, f)
  local out = json.array({})
  for _, p in ipairs(pts) do
    local x, y = f(p[1], p[2])
    out[#out + 1] = json.array({ round4(x), round4(y) })
  end
  return { median = out }
end

-- The strokes of one KanjiVG file (normalised 0..1).
local function kvg_read(dl, ch)
  local name = ("%05x"):format(utf8.codepoint(ch))
  local p = dl .. "/kvg/" .. name .. ".svg"
  if not exists(p) then return nil end
  local svg = readf(p)
  local strokes = {}
  for tag in svg:gmatch("<path[^>]*>") do
    local id = tag:match('id="([^"]*)"') or ""
    local d = tag:match('%sd="([^"]*)"')
    if d and id:match("%-s%d+$") then
      local pts = simplify(path_points(d), 24)
      strokes[#strokes + 1] = norm_stroke(pts, function(x, y) return x / 109, y / 109 end)
    end
  end
  return strokes
end

local function kvg_attribution(out, set)
  writef(out .. "/" .. set .. "/ATTRIBUTION.txt", table.concat({
    "Stroke data in this directory is derived from KanjiVG " .. KVG_TAG,
    "(https://kanjivg.tagaini.net, https://github.com/KanjiVG/kanjivg),",
    "Copyright (C) 2009-2025 Ulrich Apel and the KanjiVG contributors.",
    "Licensed under the Creative Commons Attribution-Share Alike 3.0 licence",
    "(https://creativecommons.org/licenses/by-sa/3.0/; full text in KANJIVG-COPYING.txt).",
    "Modification: SVG stroke paths flattened to polylines, resampled to 24 points and",
    "re-scaled to a 0..1 box (y down). This derived data is shared under the same licence.", "" }, "\n"))
end

local function build(dl, out)
  out = out or (repo .. "assets/refs")
  lfs.mkdir(out:match("^(.*)/[^/]+/*$") or "."); lfs.mkdir(out)
  local report = {}
  local function emit(set, ch, source, license, strokes, orders)
    lfs.mkdir(out .. "/" .. set)
    local doc = { glyph = ch, source = source, license = license, modified = MODIFIED[set],
      strokes = json.array(strokes), acceptedOrders = json.array(orders or {}) }
    writef(out .. "/" .. set .. "/" .. cphex(ch) .. ".json", json.encode(doc) .. "\n")
  end
  local index = { han = {}, hant = {}, kanji = {}, kana = {} }
  local missing = {}
  -- Han (MMAH via hanzi-writer-data)
  for _, ch in ipairs(han_set()) do
    local p = dl .. "/han/" .. cphex(ch) .. ".json"
    if exists(p) then
      local d = json.decode(readf(p))
      local strokes = {}
      for _, m in ipairs(d.medians) do
        strokes[#strokes + 1] = norm_stroke(m, function(x, y) return x / 1024, (900 - y) / 1024 end)
      end
      emit("han", ch, "Make Me a Hanzi (hanzi-writer-data 2.0.1)", "Arphic Public License", strokes)
      index.han[#index.han + 1] = ch
    else missing[#missing + 1] = "han " .. ch end
  end
  -- Taiwan order (AnimCJK): one JSON object a line.
  local taiwan = {}
  for line in io.lines(dl .. "/hant/graphicsZhHant.txt") do
    local ch = line:match('^{"character":"([^"]+)"')
    if ch then taiwan[ch] = line end
  end
  for _, t in ipairs(TAIWAN) do
    local ch, order = t[1], t[2]
    if taiwan[ch] then
      local strokes = {}
      for _, m in ipairs(json.decode(taiwan[ch]).medians) do
        strokes[#strokes + 1] = norm_stroke(m, function(x, y) return x / 1024, (900 - y) / 1024 end)
      end
      assert(#strokes == #order, ch)
      emit("hant", ch, "AnimCJK graphicsZhHant.txt (" .. ACJK_COMMIT:sub(1, 8) .. "), Taiwan order", "Arphic Public License", strokes, { json.array(order) })
      index.hant[#index.hant + 1] = ch
    else missing[#missing + 1] = "hant " .. ch end
  end
  local function kvg_strokes(ch) return kvg_read(dl, ch) end

  local function scale_strokes(strokes, x0, y0, x1, y1)
    local out = {}
    for _, st in ipairs(strokes) do
      local pts = json.array({})
      for _, p in ipairs(st.median) do
        pts[#pts + 1] = json.array({ round4(x0 + p[1] * (x1 - x0)), round4(y0 + p[2] * (y1 - y0)) })
      end
      out[#out + 1] = { median = pts }
    end
    return out
  end

  local function kvg(set, list)
    for _, ch in ipairs(list) do
      local parts = chars(ch)
      if #parts == 1 then
        local strokes = kvg_strokes(ch)
        if strokes and #strokes > 0 then
          emit(set, ch, "KanjiVG " .. KVG_TAG, "CC BY-SA 3.0", strokes)
          index[set][#index[set] + 1] = ch
        else missing[#missing + 1] = set .. " " .. ch end
      elseif #parts == 2 then
        -- Composed yōon (e.g. きゃ = き + ゃ): base on left, small modifier on lower right.
        local a, b = kvg_strokes(parts[1]), kvg_strokes(parts[2])
        if a and b and #a > 0 and #b > 0 then
          local combined = scale_strokes(a, 0.00, 0.05, 0.56, 0.95)
          for _, s in ipairs(scale_strokes(b, 0.46, 0.30, 1.00, 0.98)) do combined[#combined + 1] = s end
          emit(set, ch, "KanjiVG " .. KVG_TAG .. " (composed)", "CC BY-SA 3.0", combined)
          index[set][#index[set] + 1] = ch
        else missing[#missing + 1] = set .. " " .. ch end
      else
        missing[#missing + 1] = set .. " " .. ch
      end
    end
  end
  kvg("kanji", kanji_set())
  kvg("kana", kana_set())
  for set, list in pairs(index) do
    local glyphs = json.array({})
    for i, ch in ipairs(list) do glyphs[i] = ch end
    writef(out .. "/" .. set .. "/index.json", json.encode({ set = set, glyphs = glyphs }) .. "\n")
    report[#report + 1] = set .. ": " .. #list
  end
  -- Licences
  local function copy(src, dst) if exists(src) then writef(dst, readf(src)) else error("missing licence " .. src) end end
  copy(dl .. "/lic/ARPHICPL.TXT", out .. "/han/ARPHICPL.TXT")
  copy(dl .. "/lic/MMAH-COPYING", out .. "/han/MMAH-COPYING.txt")
  copy(dl .. "/lic/KANJIVG-COPYING", out .. "/kanji/KANJIVG-COPYING.txt")
  copy(dl .. "/lic/KANJIVG-COPYING", out .. "/kana/KANJIVG-COPYING.txt")
  copy(dl .. "/lic/ARPHICPL.TXT", out .. "/hant/ARPHICPL.TXT")
  copy(dl .. "/lic/ANIMCJK-COPYING", out .. "/hant/ANIMCJK-COPYING.txt")
  writef(out .. "/hant/NOTICE.txt", table.concat({
    "Stroke medians in this directory are derived from AnimCJK graphicsZhHant.txt",
    "(https://github.com/parsimonhi/animCJK, commit " .. ACJK_COMMIT:sub(1, 8) .. "),",
    "distributed under the Arphic Public License (ARPHICPL.TXT in this directory;",
    "ANIMCJK-COPYING.txt is the upstream notice).",
    "Modification: " .. MODIFIED.hant .. ".",
    "These files are data shipped alongside escriba, not part of its GPL-3.0 code.", "" }, "\n"))
  writef(out .. "/han/NOTICE.txt", table.concat({
    "Stroke medians in this directory are derived from Make Me a Hanzi graphics.txt",
    "(https://github.com/skishore/makemeahanzi), as packaged by hanzi-writer-data 2.0.1",
    "(https://github.com/chanind/hanzi-writer-data). graphics.txt is derived from",
    "Arphic PL KaitiM GB and Arphic PL UKai and is distributed under the Arphic Public",
    "License (ARPHICPL.TXT in this directory; MMAH-COPYING.txt is the upstream notice).",
    "Modification: medians re-scaled to a 0..1 box with y pointing down; outlines dropped.",
    "These files are data shipped alongside escriba, not part of its GPL-3.0 code.", "" }, "\n"))
  for _, set in ipairs({ "kanji", "kana" }) do
    kvg_attribution(out, set)
  end
  table.sort(report)
  print("built " .. table.concat(report, ", ") .. "; missing: " .. (#missing > 0 and table.concat(missing, ", ") or "none"))
end

local function build_kana(dl, out)
  out = out or (repo .. "assets/refs")
  lfs.mkdir(out); lfs.mkdir(out .. "/kana")
  local function kvg_strokes(ch) return kvg_read(dl, ch) end
  local function scale_strokes(strokes, x0, y0, x1, y1)
    local res = {}
    for _, st in ipairs(strokes) do
      local pts = json.array({})
      for _, p in ipairs(st.median) do
        pts[#pts + 1] = json.array({ round4(x0 + p[1] * (x1 - x0)), round4(y0 + p[2] * (y1 - y0)) })
      end
      res[#res + 1] = { median = pts }
    end
    return res
  end
  local list, missing = {}, {}
  for _, ch in ipairs(kana_set()) do
    local parts = chars(ch)
    local strokes, src
    if #parts == 1 then
      strokes, src = kvg_strokes(ch), "KanjiVG " .. KVG_TAG
    elseif #parts == 2 then
      local a, b = kvg_strokes(parts[1]), kvg_strokes(parts[2])
      if a and b and #a > 0 and #b > 0 then
        strokes = scale_strokes(a, 0.00, 0.05, 0.56, 0.95)
        for _, s in ipairs(scale_strokes(b, 0.46, 0.30, 1.00, 0.98)) do strokes[#strokes + 1] = s end
        src = "KanjiVG " .. KVG_TAG .. " (composed)"
      end
    end
    if strokes and #strokes > 0 then
      local doc = { glyph = ch, source = src, license = "CC BY-SA 3.0", strokes = json.array(strokes), acceptedOrders = json.array({}) }
      writef(out .. "/kana/" .. cphex(ch) .. ".json", json.encode(doc) .. "\n")
      list[#list + 1] = ch
    else
      missing[#missing + 1] = ch
    end
  end
  local glyphs = json.array({})
  for i, ch in ipairs(list) do glyphs[i] = ch end
  writef(out .. "/kana/index.json", json.encode({ set = "kana", glyphs = glyphs }) .. "\n")
  if exists(dl .. "/lic/KANJIVG-COPYING") then writef(out .. "/kana/KANJIVG-COPYING.txt", readf(dl .. "/lic/KANJIVG-COPYING")) end
  print("built kana: " .. #list .. "; missing: " .. (#missing > 0 and table.concat(missing, " ") or "none"))
end

-- What the Japanese scribbles ask for (the answer, and the words beside the
-- gap) and the sets above do not have. A set of its own: it is shown, and the
-- grader never reads it.
local function words_set()
  local seen, out = {}, {}
  for _, x in ipairs(json.decode(readf(repo .. "assets/scribbles/ja.json")).sentences) do
    -- As `wider` in lib/scribbles/steps.dart takes them; with further missing
    -- words in the sentence, every character of it may be asked for.
    local before, after = x[3]:match("(%S+) {}") or "", x[3]:match("{} (%S+)") or ""
    local more = type(x[18]) == "table" and #x[18] > 0
    for _, c in ipairs(chars(more and x[3] .. x[4] or before .. x[4] .. after)) do
      local cp = utf8.codepoint(c)
      local japanese = cp >= 0x3041 and cp <= 0x30fc or cp >= 0x4e00 and cp <= 0x9fff or cp == 0x3005
      local known = exists(repo .. "assets/refs/kana/" .. cphex(c) .. ".json") or exists(repo .. "assets/refs/kanji/" .. cphex(c) .. ".json")
      if japanese and not known and not seen[c] then seen[c] = true; out[#out + 1] = c end
    end
  end
  table.sort(out)
  return out
end

local function fetch_words(dl)
  if exists(dl) then
    for f in lfs.dir(dl) do
      if f ~= "." and f ~= ".." then error("download dir must be new or empty: " .. dl) end
    end
  else assert(lfs.mkdir(dl)) end
  lfs.mkdir(dl .. "/kvg"); lfs.mkdir(dl .. "/lic")
  local missing = {}
  for _, ch in ipairs(words_set()) do
    local name = ("%05x"):format(utf8.codepoint(ch))
    if not curl(KVG .. "kanji/" .. name .. ".svg", dl .. "/kvg/" .. name .. ".svg") then missing[#missing + 1] = ch end
  end
  curl(KVG .. "COPYING", dl .. "/lic/KANJIVG-COPYING")
  print("fetched words; missing: " .. (#missing > 0 and table.concat(missing, " ") or "none"))
end

local function build_words(dl, out)
  out = out or (repo .. "assets/refs")
  local dir = out .. "/kanji_words"
  lfs.mkdir(dir)
  for f in lfs.dir(dir) do if f:match("^%x+%.json$") then os.remove(dir .. "/" .. f) end end
  local glyphs, missing = json.array({}), {}
  for _, ch in ipairs(words_set()) do
    local strokes = kvg_read(dl, ch)
    if strokes and #strokes > 0 then
      local doc = { glyph = ch, source = "KanjiVG " .. KVG_TAG, license = "CC BY-SA 3.0", strokes = json.array(strokes), acceptedOrders = json.array({}) }
      writef(dir .. "/" .. cphex(ch) .. ".json", json.encode(doc) .. "\n")
      glyphs[#glyphs + 1] = ch
    else missing[#missing + 1] = ch end
  end
  writef(dir .. "/index.json", json.encode({ set = "kanji_words", glyphs = glyphs }) .. "\n")
  kvg_attribution(out, "kanji_words")
  writef(dir .. "/KANJIVG-COPYING.txt", readf(dl .. "/lic/KANJIVG-COPYING"))
  print("built kanji_words: " .. #glyphs .. "; missing: " .. (#missing > 0 and table.concat(missing, " ") or "none"))
end

local cmd = arg[1]
if cmd == "fetch" and arg[2] then fetch(arg[2])
elseif cmd == "build" and arg[2] then build(arg[2], arg[3])
elseif cmd == "fetch-kana" and arg[2] then fetch_kana(arg[2])
elseif cmd == "build-kana" and arg[2] then build_kana(arg[2], arg[3])
elseif cmd == "fetch-words" and arg[2] then fetch_words(arg[2])
elseif cmd == "build-words" and arg[2] then build_words(arg[2], arg[3])
else io.stderr:write("usage: refs.lua fetch|build|fetch-kana|build-kana|fetch-words|build-words <dl_dir> [out_dir]\n"); os.exit(2) end
