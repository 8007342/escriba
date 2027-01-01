-- Korean in Latin letters, by the Revised Romanization (2000), for the writers
-- of the Scribbles sentences: the `reading` of ko.jsonl is made with it, so that
-- the same word is always spelled the same.
--
--   lua tool/scribbles/romanize_ko.lua '같이 가요!'        → gachi gayo!
--   lua tool/scribbles/romanize_ko.lua --test             the examples of the taught pack
--
-- Sound changes inside a written word are followed; tensed consonants are not
-- shown, as the standard says. What spelling alone cannot tell (an added ㄴ,
-- compounds, names) is in `M.known`, longest first.
local M = {}

local lead = { [0] = 'g', 'kk', 'n', 'd', 'tt', 'r', 'm', 'b', 'pp', 's', 'ss', '', 'j', 'jj', 'ch', 'k', 't', 'p', 'h' }
local vowel = { [0] = 'a', 'ae', 'ya', 'yae', 'eo', 'e', 'yeo', 'ye', 'o', 'wa', 'wae', 'oe', 'yo', 'u', 'wo', 'we', 'wi', 'yu', 'eu', 'ui', 'i' }
-- A final: how it ends a word, what stays and what moves before a vowel.
local tail = {
  [0] = { '' }, { 'k', '', 'g' }, { 'k', '', 'kk' }, { 'k', 'k', 's' }, { 'n', '', 'n' }, { 'n', 'n', 'j' }, { 'n', '', 'n' },
  { 't', '', 'd' }, { 'l', '', 'r' }, { 'k', 'l', 'g' }, { 'm', 'l', 'm' }, { 'l', 'l', 'b' }, { 'l', 'l', 's' }, { 'l', 'l', 't' },
  { 'p', 'l', 'p' }, { 'l', '', 'r' }, { 'm', '', 'm' }, { 'p', '', 'b' }, { 'p', 'p', 's' }, { 't', '', 's' }, { 't', '', 'ss' },
  { 'ng', 'ng', '' }, { 't', '', 'j' }, { 't', '', 'ch' }, { 'k', '', 'k' }, { 't', '', 't' }, { 'p', '', 'p' }, { 't', '', '' },
}
local I, YEO, H, R, N, MM, NONE = 20, 6, 18, 5, 2, 6, 11
local hard = { g = 'k', d = 't', j = 'ch' }

-- Written → read as if it were written so.
M.known = {
  ['꽃잎'] = '꼰닙', ['나뭇잎'] = '나문닙', ['깻잎'] = '깬닙', ['색연필'] = '생년필', ['한여름'] = '한녀름', ['알약'] = '알략', ['첫인상'] = '처딘상',
  ['맛없'] = '마덦', ['담요'] = '담뇨', ['서울역'] = '서울력', ['지하철역'] = '지하철력', ['기차역'] = '기차역', ['십육'] = '심뉵', ['밭일'] = '반닐',
  ['깻묵'] = '깬묵', ['볼일'] = '볼릴', ['집안일'] = '지반닐', ['생산량'] = '생산냥', ['넓죽'] = '넙죽',
}
-- Nouns whose ㄱ, ㄷ or ㅂ keeps its h apart (chukha), as the standard wants;
-- in verbs and adjectives the two are one sound (haengbokada).
M.apart = {}
for w in ('축하 입학 박하 국화 역할 악화 북한 집합 급행 백합 복합 북해 목화 백화 녹화 맏형 특허 속하 폭핵 육회 막후 학회 국회 낙하 직후 식혜 석회 육하'):gmatch('%S+') do
  M.apart[w] = true
end
-- Written with a capital.
M.names = {}

local function split(c)
  if c < 0xAC00 or c > 0xD7A3 then return nil end
  c = c - 0xAC00
  return { c // 588, c % 588 // 28, c % 28 }
end

local function word(s)
  for from, to in pairs(M.known) do s = s:gsub(from, to) end
  local a, glyph = {}, {}
  for _, c in utf8.codes(s) do
    glyph[#glyph + 1] = utf8.char(c)
    a[#a + 1] = split(c) or utf8.char(c)
  end
  local out, carry = {}, nil
  for i, x in ipairs(a) do
    if type(x) == 'string' then out[#out + 1] = x carry = nil
    else
      local on = carry or lead[x[1]]
      carry = nil
      local n = type(a[i + 1]) == 'table' and a[i + 1] or nil
      local t = tail[x[3]]
      local off = t[1]
      if n and x[3] ~= 0 then
        local L, f = n[1], x[3]
        local h = f == 27 or f == 6 or f == 15 -- ㅎ, ㄶ, ㅀ
        if L == NONE then
          off, carry = t[2], t[3]
          if (f == 7 or f == 25 or f == 13) and (n[2] == I or f ~= 7 and n[2] == YEO) then carry = f == 7 and 'j' or 'ch' end
          if carry == '' then carry = nil end
        elseif h and hard[lead[L]] then off, carry = f == 27 and '' or t[1], hard[lead[L]]
        elseif h and lead[L] == 's' then off, carry = f == 27 and '' or t[1], 'ss'
        elseif L == H and (off == 't' or off == 'k' or off == 'p') and not M.apart[glyph[i] .. glyph[i + 1]] then
          -- 못하다, 막히다, 잡히다
          carry = off
          off = f == 9 and 'l' or f == 11 and 'l' or ''
          if (f == 7 or f == 22) and (n[2] == I or n[2] == YEO) then carry = 'ch' end
          if f == 5 then off, carry = 'n', 'ch' end
        elseif f == 5 and L == H then off, carry = 'n', 'ch'
        elseif f == 9 and L == 0 then off = 'l' -- 읽고
        elseif L == N or L == MM or L == R then
          local nasal = ({ k = 'ng', t = 'n', p = 'm' })[off]
          if L == R then
            if off == 'n' or off == 'l' then off, carry = 'l', 'l'
            else off, carry = nasal or off, 'n' end
          elseif off == 'l' and L == N then carry = 'l'
          else off = nasal or off end
        end
      end
      out[#out + 1] = on .. vowel[x[2]] .. off
    end
  end
  return table.concat(out)
end

local function upper(s) return (s:gsub('^%l', string.upper)) end

function M.read(s)
  local out, start = {}, true
  for gap, w in (s:gsub('/%s+', '\u{1}')):gmatch('([%s\u{1}]*)([^%s\u{1}]+)') do
    local r = word(w)
    local name = false
    for _, n in ipairs(M.names) do if w:find('^[^\u{AC00}-\u{D7A3}]*' .. n) or w:match('^%p*(.*)$'):sub(1, #n) == n then name = true end end
    if start and w ~= '하고' or name then r = r:gsub('^([^%w]*)(%l)', function(p, c) return p .. c:upper() end) end
    out[#out + 1] = gap .. r
    start = w:find('[.!?][\'"”’)]*$') ~= nil or w:find('^[—-]$') ~= nil
  end
  return table.concat(out)
end
M.word = word

if arg and arg[0]:match('romanize_ko%.lua$') then
  if arg[1] == '--test' then
    local here = arg[0]:match('^(.*)/[^/]*$') or '.'
    package.path = here .. '/../content/?.lua;' .. package.path
    local json = require('json')
    local bad, n = 0, 0
    for _, it in ipairs(json.read(here .. '/../../assets/content/hang-ko.json').items) do
      for _, e in ipairs(type(it.examples) == 'table' and it.examples or {}) do
        n = n + 1
        local r = word(e.text)
        -- The pack leaves the added ㄴ of 담요 (damnyo) out.
        if r ~= e.translit and e.text ~= '담요' then bad = bad + 1 print(e.text, 'pack ' .. tostring(e.translit), 'here ' .. r) end
      end
    end
    for w, r in pairs { ['독립'] = 'dongnip', ['종로'] = 'jongno', ['신라'] = 'silla', ['같이'] = 'gachi', ['굳이'] = 'guji', ['좋고'] = 'joko',
      ['놓다'] = 'nota', ['잡혀'] = 'japyeo', ['낳지'] = 'nachi', ['백마'] = 'baengma', ['왕십리'] = 'wangsimni', ['별내'] = 'byeollae',
      ['축하'] = 'chukha', ['못하다'] = 'motada', ['읽다'] = 'ikda', ['읽고'] = 'ilgo', ['앉아'] = 'anja', ['많이'] = 'mani', ['않는'] = 'anneun',
      ['없어요'] = 'eopseoyo', ['학여울'] = 'hagyeoul', ['해돋이'] = 'haedoji', ['값이'] = 'gapsi', ['꽃잎'] = 'kkonnip', ['붙여'] = 'buchyeo', ['막혀'] = 'makyeo' } do
      n = n + 1
      if word(w) ~= r then bad = bad + 1 print(w, 'should be ' .. r, 'here ' .. word(w)) end
    end
    print(n .. ' words, ' .. bad .. ' differ')
    os.exit(bad == 0 and 0 or 1)
  end
  print(M.read(table.concat(arg, ' ')))
end
return M
