-- Collects every code point the app can show in a script font: all
-- strings of the content packs (assets/content/*.json), the Scribbles
-- sentences, the Dart sources
-- (UI strings, sample glyphs), plus printable ASCII / Latin-1 and the
-- joiners and marks shaping needs. Writes one hex code point per line.
--
--   lua tool/fonts/glyphs.lua > build/fonts/unicodes.txt
local lfs = require("lfs")

local seen = {}
local function add(cp) seen[cp] = true end
for cp = 0x20, 0x7E do add(cp) end
for cp = 0xA0, 0x17F do add(cp) end
for _, cp in ipairs({0x200C, 0x200D, 0x200E, 0x200F, 0x25CC, 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D,
                     0x2026, 0x00B7, 0x2190, 0x2192, 0x060C, 0x061B, 0x061F, 0x3001, 0x3002, 0x300C, 0x300D, 0x30FC, 0xFF08, 0xFF09}) do
  add(cp)
end

local function scan(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("a")
  f:close()
  for _, cp in utf8.codes(text) do
    if cp >= 0x20 then add(cp) end
  end
  -- JSON \uXXXX escapes
  for hex in text:gmatch("\\u(%x%x%x%x)") do add(tonumber(hex, 16)) end
end

local function walk(dir, suffix)
  for name in lfs.dir(dir) do
    if name ~= "." and name ~= ".." then
      local p = dir .. "/" .. name
      local mode = lfs.attributes(p, "mode")
      if mode == "directory" then
        walk(p, suffix)
      elseif name:sub(-#suffix) == suffix then
        scan(p)
      end
    end
  end
end

walk("assets/content", ".json")
-- The Scribbles sentences, also before the build step has packed them.
walk("docs/research/scribbles/content", ".jsonl")
walk("lib", ".dart")
-- Syllables only the made-up spelling mistakes have (misspell_test.dart names
-- those that lack).
for _, cp in utf8.codes("넴벳봣셧졋첵퇘펭헸") do add(cp) end

local list = {}
for cp in pairs(seen) do list[#list + 1] = cp end
table.sort(list)
for _, cp in ipairs(list) do io.write(string.format("%04X\n", cp)) end
io.stderr:write(#list .. " code points\n")
