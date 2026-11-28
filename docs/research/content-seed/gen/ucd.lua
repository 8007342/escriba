-- Unicode character-name lookup from perl's unicore/Name.pl (Unicode 16.0).
-- Format: a hex code line followed by the name line.
local M = {}
local names = {}
do
  local prev
  for line in io.lines('/usr/share/perl5/unicore/Name.pl') do
    if prev then names[tonumber(prev, 16)] = line prev = nil
    elseif line:match('^%x+$') then prev = line end
  end
end
function M.name(cp) return names[cp] end
-- assert that cp's name equals prefix .. expected
function M.check(cp, expected)
  local n = names[cp]
  if n ~= expected then error(string.format('U+%04X is %q, expected %q', cp, tostring(n), expected)) end
  return true
end
function M.U(cp) return string.format('U+%04X', cp) end
function M.seq(cps) local t = {} for i, c in ipairs(cps) do t[i] = M.U(c) end return table.concat(t, ' ') end
function M.str(cps) local s = '' for _, c in ipairs(cps) do s = s .. utf8.char(c) end return s end
return M
