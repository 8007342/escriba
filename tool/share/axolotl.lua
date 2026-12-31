-- Packs the engraving of the cover for the postcard's foot, in the format of
-- `art.bin` (tool/scribbles/svg.lua), so the app needs no SVG reader.
--   lua tool/share/axolotl.lua [--check]     from the project's root
package.path = 'tool/scribbles/?.lua;' .. package.path
local svg = require('svg')
local OUT = 'assets/icons/axolotl.bin'

local f = assert(io.open('docs/research/cover-art/engraving.svg', 'rb'))
local d = svg.read(f:read('a'))
f:close()
local packed = svg.pack(d)
assert(d.box[1] == 1400 and d.box[2] == 1167, 'the drawing has another box: change lib/scribbles/share/postcard.dart')

if arg[1] == '--check' then
  local g = io.open(OUT, 'rb')
  if not g or g:read('a') ~= packed then io.stderr:write(OUT .. ' is stale\n') os.exit(1) end
else
  local g = assert(io.open(OUT, 'wb'))
  g:write(packed)
  g:close()
  print(OUT, #packed .. ' bytes')
end
