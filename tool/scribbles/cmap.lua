-- Which characters a TrueType font has (formats 4 and 12 of its cmap).
return function(path)
  local f = assert(io.open(path, 'rb'), 'no font ' .. path)
  local s = f:read('a')
  f:close()
  local u16 = function(p) return (string.unpack('>I2', s, p + 1)) end
  local u32 = function(p) return (string.unpack('>I4', s, p + 1)) end
  local has, at = {}, nil
  for i = 0, u16(4) - 1 do
    local r = 12 + i * 16
    if s:sub(r + 1, r + 4) == 'cmap' then at = u32(r + 8) end
  end
  for i = 0, u16(at + 2) - 1 do
    local t = at + u32(at + 4 + i * 8 + 4)
    local format = u16(t)
    if format == 12 then
      for g = 0, u32(t + 12) - 1 do
        local a, b = u32(t + 16 + g * 12), u32(t + 20 + g * 12)
        for c = a, b do has[c] = true end
      end
    elseif format == 4 then
      local n = u16(t + 6) // 2
      for g = 0, n - 1 do
        local last, first = u16(t + 14 + g * 2), u16(t + 16 + n * 2 + g * 2)
        local delta, off = u16(t + 16 + n * 4 + g * 2), u16(t + 16 + n * 6 + g * 2)
        for c = first, last do
          local glyph
          if off == 0 then glyph = (c + delta) & 0xFFFF
          else
            glyph = u16(t + 16 + n * 6 + g * 2 + off + (c - first) * 2)
            if glyph ~= 0 then glyph = (glyph + delta) & 0xFFFF end
          end
          if glyph ~= 0 and c ~= 0xFFFF then has[c] = true end
        end
      end
    end
  end
  return has
end
