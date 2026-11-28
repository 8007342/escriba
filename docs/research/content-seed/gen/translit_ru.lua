-- Russian transliteration: BGN/PCGN 1947 (simplified: no "·" separators) and ISO 9:1995.
local M = {}
local BGN = { ["а"]='a',["б"]='b',["в"]='v',["г"]='g',["д"]='d',["е"]='e',["ё"]='ë',["ж"]='zh',["з"]='z',["и"]='i',["й"]='y',["к"]='k',["л"]='l',["м"]='m',["н"]='n',["о"]='o',["п"]='p',["р"]='r',["с"]='s',["т"]='t',["у"]='u',["ф"]='f',["х"]='kh',["ц"]='ts',["ч"]='ch',["ш"]='sh',["щ"]='shch',["ъ"]='”',["ы"]='y',["ь"]='’',["э"]='e',["ю"]='yu',["я"]='ya' }
local ISO = { ["а"]='a',["б"]='b',["в"]='v',["г"]='g',["д"]='d',["е"]='e',["ё"]='ë',["ж"]='ž',["з"]='z',["и"]='i',["й"]='j',["к"]='k',["л"]='l',["м"]='m',["н"]='n',["о"]='o',["п"]='p',["р"]='r',["с"]='s',["т"]='t',["у"]='u',["ф"]='f',["х"]='h',["ц"]='c',["ч"]='č',["ш"]='š',["щ"]='ŝ',["ъ"]='ʺ',["ы"]='y',["ь"]='ʹ',["э"]='è',["ю"]='û',["я"]='â' }
local VOWEL_OR_SIGN = {} for c in ('аеёиоуыэюяйъь'):gmatch(utf8.charpattern) do VOWEL_OR_SIGN[c] = true end
local UP = {} -- upper -> lower
do
  local u = 'АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ'
  local l = 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя'
  local lu = {} for c in l:gmatch(utf8.charpattern) do lu[#lu + 1] = c end
  local i = 0 for c in u:gmatch(utf8.charpattern) do i = i + 1 UP[c] = lu[i] end
end
M.UP = UP
local function cap(s) -- capitalise first latin letter
  return (s:gsub('^(%a)', string.upper))
end
function M.bgn(word)
  local out, prev = {}, nil
  for c in word:gmatch(utf8.charpattern) do
    local lc, upper = UP[c] or c, UP[c] ~= nil
    local t = BGN[lc] or c
    if (lc == 'е' or lc == 'ё') and (prev == nil or VOWEL_OR_SIGN[prev]) then t = 'y' .. t end
    if upper then t = cap(t) end
    out[#out + 1] = t
    prev = BGN[lc] and lc or nil
  end
  return table.concat(out)
end
function M.iso9(word)
  local out = {}
  for c in word:gmatch(utf8.charpattern) do
    local lc = UP[c] or c
    local t = ISO[lc] or c
    if UP[c] then t = utf8.char(utf8.codepoint(t)) -- handled below
      local first = t:match(utf8.charpattern)
      local map = { ['ž']='Ž',['č']='Č',['š']='Š',['ŝ']='Ŝ',['è']='È',['û']='Û',['â']='Â',['ë']='Ë' }
      t = (map[first] or first:upper()) .. t:sub(#first + 1)
    end
    out[#out + 1] = t
  end
  return table.concat(out)
end
return M
