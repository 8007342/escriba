#!/usr/bin/env lua
-- The three cursive school hands for Latin letters (nf-pace-and-hands D7):
-- fetches them with their licences, keeps the regular weight and the letters
-- the app teaches, and writes assets/fonts/script/Playwrite*.ttf.
--   lua tool/fonts/playwrite.lua <empty directory for the downloads>
-- Needs curl and uv (fonttools comes through uv).
local dir = assert(arg[1], "usage: playwrite.lua <empty directory for the downloads>")
local out = "assets/fonts/script/"
local fonts = {
  { file = "PlaywriteUSModern", from = "playwriteusmodern" },
  { file = "PlaywriteES", from = "playwritees" },
  { file = "PlaywriteFRModerne", from = "playwritefrmoderne" },
}
-- Printable ASCII, Latin-1, the ligatures and accents of French and Spanish,
-- typographic quotes and dashes.
local unicodes = "U+0020-007E,U+00A0-00FF,U+0152,U+0153,U+0178,U+2018,U+2019,U+201C,U+201D,U+2013,U+2014,U+2026"

local function q(s) return "'" .. s:gsub("'", "'\\''") .. "'" end
local function run(...)
  local cmd = table.concat({ ... }, " ")
  assert(os.execute(cmd), "failed: " .. cmd)
end
local ft = "uv tool run --from fonttools "

for _, f in ipairs(fonts) do
  local base = "https://raw.githubusercontent.com/google/fonts/main/ofl/" .. f.from .. "/"
  local vf, still, licence = dir .. "/" .. f.file .. "-VF.ttf", dir .. "/" .. f.file .. "-400.ttf", dir .. "/OFL-" .. f.file .. ".txt"
  run("curl -fsS -m 60 -o", q(vf), q(base .. f.file .. "%5Bwght%5D.ttf"))
  run("curl -fsS -m 60 -o", q(licence), q(base .. "OFL.txt"))
  run(ft .. "fonttools varLib.instancer", q(vf), "wght=400 -q -o", q(still))
  run(ft .. "pyftsubset", q(still), "--unicodes=" .. unicodes, "--layout-features='*' --no-hinting --desubroutinize --name-IDs='*'",
    "--output-file=" .. q(out .. f.file .. "-Regular.ttf"))
  run("cp", q(licence), q(out .. "OFL-" .. f.file .. ".txt"))
end
