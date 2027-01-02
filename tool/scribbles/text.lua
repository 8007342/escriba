-- What a word is, and when a text gives one away: shared by the build and by
-- the writers' check. How a language differs is in its row of vocab.lua.
local M = {}

local folded = {}
do
  local up, lo = {}, {}
  for _, c in utf8.codes('ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖØÙÚÛÜÝŒŸ') do up[#up + 1] = c end
  for _, c in utf8.codes('àáâãäåæçèéêëìíîïñòóôõöøùúûüýœÿ') do lo[#lo + 1] = c end
  for i = 1, #up do folded[up[i]] = lo[i] end
end
function M.low(c) return c >= 65 and c <= 90 and c + 32 or folded[c] or c end
function M.mark(c) -- vowel points and joiners
  return c >= 0x0591 and c <= 0x05C7 and c ~= 0x05BE or c >= 0x064B and c <= 0x065F or c == 0x0670 or c == 0x0640
    or c >= 0x200B and c <= 0x200F or c >= 0x0300 and c <= 0x036F
end
function M.letter(c)
  if c < 0x80 then return c >= 48 and c <= 57 or c >= 97 and c <= 122 end
  if c < 0xC0 or c == 0xD7 or c == 0xF7 or c >= 0x1F000 then return false end
  if c >= 0x2000 and c <= 0x2BFF or c >= 0x3000 and c <= 0x3004 or c >= 0x3008 and c <= 0x303F then return false end
  if c == 0x060C or c == 0x061B or c == 0x061F or c == 0x05BE or c == 0x05F3 or c == 0x05F4 then return false end
  return not (c == 0x30FB or c >= 0xFF00 and c <= 0xFF0F or c >= 0xFF1A and c <= 0xFF20)
end
local low, mark, letter = M.low, M.mark, M.letter

function M.words(s)
  local out, cur = {}, {}
  for _, c in utf8.codes(s) do
    c = low(c)
    if letter(c) then cur[#cur + 1] = utf8.char(c)
    elseif not mark(c) and #cur > 0 then out[#out + 1] = table.concat(cur) cur = {} end
  end
  if #cur > 0 then out[#out + 1] = table.concat(cur) end
  return out
end
function M.letters(s)
  local n = 0
  for _, c in utf8.codes(s) do if not mark(c) then n = n + 1 end end
  return n
end

-- Whether `s` is nothing but endings of the language `l`, one after another.
local function endings(l, s)
  if s == '' then return true end
  for _, e in ipairs(l.after or {}) do
    if s:sub(1, #e) == e and (not l.agglutinates and #s == #e or l.agglutinates and endings(l, s:sub(#e + 1))) then return true end
  end
  return false
end

-- A written word, and what it may be without its endings, at least two letters.
function M.stems(l, w)
  local out = { w }
  if l.agglutinates then
    for p in utf8.codes(w) do
      if p > 1 and M.letters(w:sub(1, p - 1)) >= 2 and endings(l, w:sub(p)) then out[#out + 1] = w:sub(1, p - 1) end
    end
  end
  return out
end

-- Whether the text `s` holds the word or words `answer`, also with what the
-- language `l` joins to a word before or behind.
local function holds(l, s, answer)
  local a = M.words(answer)
  if #a == 0 then return false end
  if l.solid then
    local w = table.concat(a)
    local lone = l.solid[1]
    if M.letters(w) == 1 and lone and utf8.codepoint(w) >= lone and utf8.codepoint(w) <= l.solid[2] then return false end
    return table.concat(M.words(s)):find(w, 1, true) ~= nil
  end
  local t = M.words(s)
  for i = 1, #t - #a + 1 do
    local all = true
    for j = 1, #a do
      local w, x = t[i + j - 1], a[j]
      local same = w == x
      if not same and j == 1 then for _, p in ipairs(l.before or {}) do same = same or w == p .. x end end
      if not same and #a == 1 then
        same = w:sub(1, #x) == x and endings(l, w:sub(#x + 1)) or l.agglutinates and M.letters(x) > 1 and w:find(x, 1, true) ~= nil
      end
      all = all and same
    end
    if all then return true end
  end
  return false
end
function M.gives(l, s, answer)
  for _, w in ipairs(#M.words(answer) == 1 and M.stems(l, answer) or { answer }) do if holds(l, s, w) then return true end end
  return false
end

-- Whether the gap at a to b cuts a word: letters touch it that are neither
-- what this language writes joined before a word nor a particle behind it.
-- Where words have no spaces between them nobody can tell.
function M.cut(l, s, a, b)
  if l.solid then return false end
  local head, tail, open = {}, {}, true
  for _, c in utf8.codes(s:sub(1, a - 1)) do
    if letter(low(c)) or mark(c) then head[#head + 1] = utf8.char(c) else head = {} end
  end
  for _, c in utf8.codes(s:sub(b + 1)) do
    open = open and (letter(low(c)) or mark(c))
    if open then tail[#tail + 1] = utf8.char(c) end
  end
  head, tail = table.concat(head), table.concat(tail)
  local known = head == ''
  for _, x in ipairs(l.before or {}) do known = known or x == head end
  local ends = tail == '' or l.agglutinates and endings(l, tail)
  for _, x in ipairs(l.joins or {}) do ends = ends or x == tail end
  return not (known and ends)
end

return M
