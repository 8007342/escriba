-- Generates hangul_ko.json: Korean Hangul jamo (consonants, vowels) and the
-- syllable blocks used by the Korean short words, in teaching order.
--   lua gen/hangul.lua            (writes ../hangul_ko.json next to gen/)
-- Romanization: Revised Romanization of Korean (2000). Names: South Korean
-- standard letter names (기역, 니은, 디귿 ...). Code points are computed
-- (compatibility jamo U+3131..U+318E; syllables U+AC00 + (L*21 + V)*28 + T).
-- Research notes and sources: docs/research/hangul.md.
package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'
local DIR = (arg[0]:match('(.*/)') or './')
local OUT = DIR .. '../hangul_ko.json'

local function chars(s) local t = {} for _, c in utf8.codes(s) do t[#t + 1] = utf8.char(c) end return t end
local function M(en, fr, es) return { en = en, fr = fr, es = es } end

-- Jamo order inside the Unicode syllable formula.
local L_ = chars('ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ')
local V_ = chars('ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ')
local T_ = chars('ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ')
local RR_L = { 'g', 'kk', 'n', 'd', 'tt', 'r', 'm', 'b', 'pp', 's', 'ss', '', 'j', 'jj', 'ch', 'k', 't', 'p', 'h' }
local RR_V = { 'a', 'ae', 'ya', 'yae', 'eo', 'e', 'yeo', 'ye', 'o', 'wa', 'wae', 'oe', 'yo', 'u', 'wo', 'we', 'wi', 'yu', 'eu', 'ui', 'i' }
local RR_T = { 'k', 'k', 'k', 'n', 'n', 'n', 't', 'l', 'k', 'm', 'l', 'l', 'l', 'p', 'l', 'm', 'p', 'p', 't', 't', 'ng', 't', 't', 'k', 't', 'p', 't' }
local Li, Vi, Ti = {}, {}, {}
for i, c in ipairs(L_) do Li[c] = i - 1 end
for i, c in ipairs(V_) do Vi[c] = i - 1 end
for i, c in ipairs(T_) do Ti[c] = i end

local function decompose(syl)
  local s = utf8.codepoint(syl) - 0xAC00
  assert(s >= 0 and s < 11172, 'not a Hangul syllable: ' .. syl)
  local l, v, t = s // (21 * 28), (s % (21 * 28)) // 28, s % 28
  return L_[l + 1], V_[v + 1], t > 0 and T_[t] or nil, l, v, t
end
local function compose(l, v, t)
  return utf8.char(0xAC00 + (Li[l] * 21 + Vi[v]) * 28 + (t and Ti[t] or 0))
end
local function rr_syllable(syl)
  local _, _, _, l, v, t = decompose(syl)
  return RR_L[l + 1] .. RR_V[v + 1] .. (t > 0 and RR_T[t] or '')
end

-- Consonants: char, name (ko), name (RR), RR initial / final, IPA, kind,
-- strokes, sound anchor {en, fr, es, match}, Latin sound letter, example
-- {word, RR, meaning}, note.
local C = {
 {'ㄱ','기역','giyeok','g','k','[k] ~ [g]','basic',1,{'G (go), between g and k','G (gare), entre g et k','G (gato), entre g y k','approx'},'g',{'가방','gabang',M('bag','sac','bolso')}},
 {'ㄴ','니은','nieun','n','n','[n]','basic',1,{'N','N','N','exact'},'n',{'나무','namu',M('tree','arbre','árbol')}},
 {'ㄷ','디귿','digeut','d','t','[t] ~ [d]','basic',2,{'D, between d and t','D, entre d et t','D, entre d y t','approx'},'d',{'도시','dosi',M('city','ville','ciudad')}},
 {'ㄹ','리을','rieul','r','l','[ɾ] ~ [l]','basic',3,{'R (flapped, as in "butter") / L at the end','R roulé bref / L en fin de syllabe','R suave (pero) / L al final','approx'},'r',{'사랑','sarang',M('love','amour','amor')},
   'One letter for two sounds: a flap [ɾ] between vowels, [l] at the end of a syllable.'},
 {'ㅁ','미음','mieum','m','m','[m]','basic',3,{'M','M','M','exact'},'m',{'머리','meori',M('head','tête','cabeza')}},
 {'ㅂ','비읍','bieup','b','p','[p] ~ [b]','basic',4,{'B, between b and p','B, entre b et p','B, entre b y p','approx'},'b',{'바다','bada',M('sea','mer','mar')}},
 {'ㅅ','시옷','siot','s','t','[s]; [ɕ] before i','basic',2,{'S (sun); SH before i','S (sol); CH léger devant i','S (sol)','approx'},'s',{'사과','sagwa',M('apple','pomme','manzana')}},
 {'ㅇ','이응','ieung','','ng','silent at the start; [ŋ] at the end','basic',1,{'silent at the start; NG (sing) at the end','muet au début ; NG (parking) à la fin','muda al principio; NG (inglés "sing") al final','none'},nil,{'아이','ai',M('child','enfant','niño')},
   'Silent as a first consonant (it fills the empty place of a block that starts with a vowel); ng as a final consonant.'},
 {'ㅈ','지읒','jieut','j','t','[tɕ] ~ [dʑ]','basic',2,{'J (jeans), soft','DJ (djinn), doux','Y (yo, rioplatense) / CH suave','approx'},'j',{'지도','jido',M('map','carte (géographique)','mapa')}},
 {'ㅊ','치읓','chieut','ch','t','[tɕʰ]','aspirated',3,{'CH (church) with a puff of air','TCH (tchèque) avec un souffle','CH (chico) con aire','approx'},nil,{'친구','chingu',M('friend','ami','amigo')}},
 {'ㅋ','키읔','kieuk','k','k','[kʰ]','aspirated',2,{'K (kite) with a puff of air','K avec un souffle','K con aire','approx'},'k',{'코','ko',M('nose','nez','nariz')}},
 {'ㅌ','티읕','tieut','t','t','[tʰ]','aspirated',3,{'T (top) with a puff of air','T avec un souffle','T con aire','approx'},'t',{'토마토','tomato',M('tomato','tomate','tomate')}},
 {'ㅍ','피읖','pieup','p','p','[pʰ]','aspirated',4,{'P (pie) with a puff of air','P avec un souffle','P con aire','approx'},'p',{'포도','podo',M('grapes','raisin','uvas')}},
 {'ㅎ','히읗','hieut','h','t','[h]','basic',3,{'H (hat)','H aspiré (anglais "hat")','J suave (jamón, aspirada)','approx'},'h',{'하나','hana',M('one','un','uno')}},
 {'ㄲ','쌍기역','ssanggiyeok','kk','k','[k͈] (tense)','tense',2,{'tense K (as in "sky")','K tendu, sans souffle','K tensa, sin aire','approx'},nil,{'꽃','kkot',M('flower','fleur','flor')}},
 {'ㄸ','쌍디귿','ssangdigeut','tt','','[t͈] (tense)','tense',4,{'tense T (as in "stop")','T tendu, sans souffle','T tensa, sin aire','approx'},nil,{'딸','ttal',M('daughter','fille (de ses parents)','hija')}},
 {'ㅃ','쌍비읍','ssangbieup','pp','','[p͈] (tense)','tense',8,{'tense P (as in "spin")','P tendu, sans souffle','P tensa, sin aire','approx'},nil,{'빵','ppang',M('bread','pain','pan')}},
 {'ㅆ','쌍시옷','ssangsiot','ss','t','[s͈] (tense)','tense',4,{'tense, hissing S','S tendu','S tensa','approx'},nil,{'쌀','ssal',M('rice (uncooked)','riz (cru)','arroz (crudo)')}},
 {'ㅉ','쌍지읒','ssangjieut','jj','','[t͈ɕ] (tense)','tense',4,{'tense J / CH, no puff','TCH tendu, sans souffle','CH tensa, sin aire','approx'},nil,{'찌개','jjigae',M('stew','ragoût','guiso')}},
}

-- Vowels: char, RR, IPA, layout (vertical: right of the consonant;
-- horizontal: below it; compound: both), strokes, components, anchor, example.
local V = {
 {'ㅏ','a','[a]','vertical',2,nil,{'A (father)','A (papa)','A (casa)','exact'},'a',{'아기','agi',M('baby','bébé','bebé')}},
 {'ㅑ','ya','[ja]','vertical',3,nil,{'YA (yard)','YA (yaourt)','YA (ya)','exact'},nil,{'야구','yagu',M('baseball','baseball','béisbol')}},
 {'ㅓ','eo','[ʌ]','vertical',2,nil,{'U in "cup", O in "son" (approx.)','O ouvert (or), lèvres non arrondies','O abierta, sin redondear los labios','approx'},nil,{'어머니','eomeoni',M('mother','mère','madre')},
   'Mirror image of ㅏ: the short stroke points left, towards the consonant.'},
 {'ㅕ','yeo','[jʌ]','vertical',3,nil,{'YU in "young" (approx.)','YO ouvert (yod + o ouvert)','YO abierta','approx'},nil,{'여자','yeoja',M('woman','femme','mujer')}},
 {'ㅗ','o','[o]','horizontal',2,nil,{'O (more rounded than "go")','O (eau)','O (oso)','exact'},'o',{'오이','oi',M('cucumber','concombre','pepino')}},
 {'ㅛ','yo','[jo]','horizontal',3,nil,{'YO (yoga)','YO (yoga)','YO (yoga)','exact'},nil,{'요리','yori',M('cooking','cuisine','cocina')}},
 {'ㅜ','u','[u]','horizontal',2,nil,{'OO (moon)','OU (loup)','U (luna)','exact'},'u',{'우유','uyu',M('milk','lait','leche')}},
 {'ㅠ','yu','[ju]','horizontal',3,nil,{'YOU (you)','IOU (you anglais)','YU (yuca)','exact'},nil,{'유리','yuri',M('glass (material)','verre (matière)','vidrio')}},
 {'ㅡ','eu','[ɯ]','horizontal',1,nil,{'OO with spread lips (no English equivalent)','OU sans arrondir les lèvres','U sin redondear los labios','none'},nil,{'그림','geurim',M('picture, drawing','dessin, image','dibujo, imagen')}},
 {'ㅣ','i','[i]','vertical',1,nil,{'EE (see)','I (lit)','I (sí)','exact'},'i',{'이름','ireum',M('name','nom','nombre')}},
 {'ㅐ','ae','[ɛ]','vertical',3,{'ㅏ','ㅣ'},{'E (bed)','È (mère)','E abierta','approx'},'e',{'개','gae',M('dog','chien','perro')},
   'ㅐ and ㅔ sound the same for most speakers today; spelling tells them apart.'},
 {'ㅒ','yae','[jɛ]','vertical',4,{'ㅑ','ㅣ'},{'YE (yes)','YÈ','YE','approx'},nil,{'얘기','yaegi',M('talk, story','histoire, conversation','charla, historia')}},
 {'ㅔ','e','[e]','vertical',3,{'ㅓ','ㅣ'},{'E (bed)','É (été)','E (mesa)','approx'},'e',{'게','ge',M('crab','crabe','cangrejo')}},
 {'ㅖ','ye','[je]','vertical',4,{'ㅕ','ㅣ'},{'YE (yes)','YÉ','YE (yeso)','approx'},nil,{'시계','sigye',M('clock, watch','horloge, montre','reloj')}},
 {'ㅘ','wa','[wa]','compound',4,{'ㅗ','ㅏ'},{'WA (wander)','OUA (quoi)','UA (agua)','exact'},nil,{'과자','gwaja',M('snack, biscuit','biscuit, gâteau sec','galleta, golosina')}},
 {'ㅙ','wae','[wɛ]','compound',5,{'ㅗ','ㅐ'},{'WE (wet)','OUÈ (ouais)','UE (fuego)','approx'},nil,{'돼지','dwaeji',M('pig','cochon','cerdo')}},
 {'ㅚ','oe','[we] (older [ø])','compound',3,{'ㅗ','ㅣ'},{'WE (wet)','OUÈ (ouest)','UE (fuego)','approx'},nil,{'회사','hoesa',M('company','entreprise','empresa')}},
 {'ㅝ','wo','[wʌ]','compound',4,{'ㅜ','ㅓ'},{'WO (won), with an open o','OUO (ouah), o ouvert','UO (cuota), o abierta','approx'},nil,{'병원','byeongwon',M('hospital','hôpital','hospital')}},
 {'ㅞ','we','[we]','compound',5,{'ㅜ','ㅔ'},{'WE (wet)','OUÉ (ouest)','UE (fuego)','approx'},nil,{'웨이터','weiteo',M('waiter','serveur','camarero')}},
 {'ㅟ','wi','[wi]','compound',3,{'ㅜ','ㅣ'},{'WEE (week)','OUI (oui)','UI (fui)','exact'},nil,{'귀','gwi',M('ear','oreille','oreja')}},
 {'ㅢ','ui','[ɰi]','compound',2,{'ㅡ','ㅣ'},{'EU-EE glided (no English equivalent)','OU non arrondi + I, liés','U sin redondear + I, unidas','none'},nil,{'의사','uisa',M('doctor','médecin','médico')}},
}

-- Teaching stages (pedagogical order, docs/research/hangul.md §2): the six
-- basic vowels, then consonants by frequency and simplicity, the aspirated
-- consonants next to their plain partners, the y-vowels, the compound
-- vowels, the tense consonants and finally the final consonants (batchim).
-- After each stage come the syllable blocks that use only the jamo taught so far.
local STAGES = {
  { id = 'vowels1', label = { en = 'Basic vowels', fr = 'Voyelles de base', es = 'Vocales básicas' }, jamo = 'ㅏㅓㅗㅜㅡㅣ' },
  { id = 'consonants1', label = { en = 'First consonants', fr = 'Premières consonnes', es = 'Primeras consonantes' }, jamo = 'ㄱㄴㄷㅁㅇ' },
  { id = 'consonants2', label = { en = 'More consonants', fr = 'Autres consonnes', es = 'Más consonantes' }, jamo = 'ㄹㅂㅅㅈㅎ' },
  { id = 'aspirated', label = { en = 'Aspirated consonants', fr = 'Consonnes aspirées', es = 'Consonantes aspiradas' }, jamo = 'ㅊㅋㅌㅍ' },
  { id = 'yvowels', label = { en = 'Y-vowels', fr = 'Voyelles en y', es = 'Vocales con y' }, jamo = 'ㅑㅕㅛㅠ' },
  { id = 'vowels2', label = { en = 'Vowels ㅐ ㅔ', fr = 'Voyelles ㅐ ㅔ', es = 'Vocales ㅐ ㅔ' }, jamo = 'ㅐㅔㅒㅖ' },
  { id = 'wvowels', label = { en = 'Compound vowels', fr = 'Voyelles composées', es = 'Vocales compuestas' }, jamo = 'ㅘㅝㅚㅟㅢㅙㅞ' },
  { id = 'tense', label = { en = 'Tense consonants', fr = 'Consonnes tendues', es = 'Consonantes tensas' }, jamo = 'ㄲㄸㅃㅆㅉ' },
  { id = 'batchim', label = { en = 'Final consonants (batchim)', fr = 'Consonnes finales (batchim)', es = 'Consonantes finales (batchim)' }, jamo = '' },
}

-- Groups of look-alikes (handwriting confusions, docs/research/hangul.md §4).
local CONFUSABLE = {
  'ㄱㅋㄲ', 'ㄷㅌㄸ', 'ㅂㅍㅃ', 'ㅈㅊㅉ', 'ㅅㅆㅈ', 'ㅇㅎ', 'ㄹㄷ', 'ㅁㅂ', 'ㄱㄴ',
  'ㅏㅓ', 'ㅗㅜ', 'ㅑㅕ', 'ㅛㅠ', 'ㅐㅔ', 'ㅒㅖ', 'ㅏㅑ', 'ㅓㅕ', 'ㅗㅛ', 'ㅜㅠ', 'ㅘㅝ', 'ㅚㅟ', 'ㅙㅞ', 'ㅡㅢ',
}

-- Short words (2–3 blocks) for the word tier; their blocks become items.
local SHORT = require 'hangul_words'

-- Build ----------------------------------------------------------------
local stage_of, order_of = {}, {}
for si, s in ipairs(STAGES) do for _, c in ipairs(chars(s.jamo)) do stage_of[c] = si end end
local strokes_of = {}
for _, c in ipairs(C) do strokes_of[c[1]] = c[8] end
for _, v in ipairs(V) do strokes_of[v[1]] = v[5] end
local layout_of = {}
for _, v in ipairs(V) do layout_of[v[1]] = v[4] end

local confusable_of = {}
for _, g in ipairs(CONFUSABLE) do
  local cs = chars(g)
  for _, a in ipairs(cs) do
    confusable_of[a] = confusable_of[a] or {}
    for _, b in ipairs(cs) do
      if a ~= b then
        local dup = false
        for _, x in ipairs(confusable_of[a]) do if x == b then dup = true end end
        if not dup then table.insert(confusable_of[a], b) end
      end
    end
  end
end

local consonants, vowels = {}, {}
for i, c in ipairs(C) do
  assert(stage_of[c[1]], 'no stage for ' .. c[1])
  local ex = c[11]
  consonants[#consonants + 1] = {
    char = c[1], cp = string.format('U+%04X', utf8.codepoint(c[1])), alphabet_index = i,
    name = { ko = c[2], romanized = c[3] }, rr = { initial = c[4], final = c[5] ~= '' and c[5] or J.null },
    sound_ipa = c[6], kind = c[7], stroke_count = c[8], stage = STAGES[stage_of[c[1]]].id,
    latin_anchor = { en = c[9][1], fr = c[9][2], es = c[9][3], match = c[9][4] }, latin_sound = c[10] or J.null,
    example = { ko = ex[1], rr = ex[2], meaning = ex[3] },
    confusable_with = J.arr(confusable_of[c[1]] or {}), note = c[12] or J.null,
    verify = (c[1] == 'ㅈ' or c[1] == 'ㅊ' or c[1] == 'ㅌ') or J.null,
  }
end
for i, v in ipairs(V) do
  assert(stage_of[v[1]], 'no stage for ' .. v[1])
  local ex = v[9]
  vowels[#vowels + 1] = {
    char = v[1], cp = string.format('U+%04X', utf8.codepoint(v[1])), alphabet_index = i,
    name = { ko = compose('ㅇ', v[1]), romanized = v[2] }, rr = v[2], sound_ipa = v[3], layout = v[4],
    stroke_count = v[5], components = v[6] and J.arr(v[6]) or J.null, stage = STAGES[stage_of[v[1]]].id,
    latin_anchor = { en = v[7][1], fr = v[7][2], es = v[7][3], match = v[7][4] }, latin_sound = v[8] or J.null,
    example = { ko = ex[1], rr = ex[2], meaning = ex[3] },
    confusable_with = J.arr(confusable_of[v[1]] or {}), note = v[10] or J.null,
    verify = (v[1] == 'ㅓ' or v[1] == 'ㅡ' or v[1] == 'ㅢ') or J.null,
  }
end

-- Syllable blocks of the short words.
local syl_seen, syllables = {}, {}
local example_of = {}
for _, w in ipairs(SHORT) do
  for _, s in ipairs(chars(w[1])) do
    if not syl_seen[s] then
      syl_seen[s] = true
      local l, v, t = decompose(s)
      local st = math.max(stage_of[l], stage_of[v], t and #STAGES or 0)
      if t then assert(stage_of[t], 'final ' .. t .. ' of ' .. s .. ' is not a taught jamo') end
      local lay = layout_of[v]
      syllables[#syllables + 1] = {
        char = s, cp = string.format('U+%04X', utf8.codepoint(s)), rr = rr_syllable(s),
        jamo = { initial = l, medial = v, final = t or J.null },
        layout = (lay == 'compound' and 'compound' or lay) .. (t and '+final' or ''),
        stroke_count = strokes_of[l] + strokes_of[v] + (t and strokes_of[t] or 0),
        stage = STAGES[st].id, _stage = st,
        example = { ko = w[1], rr = w[2], meaning = w[3] },
      }
    end
  end
end
-- Within a stage: side vowels first, then vowels below, then compound;
-- otherwise first appearance in the word list.
local lay_rank = { vertical = 1, horizontal = 2, compound = 3 }
for i, s in ipairs(syllables) do s._i = i end
table.sort(syllables, function(a, b)
  if a._stage ~= b._stage then return a._stage < b._stage end
  local la, lb = lay_rank[layout_of[a.jamo.medial]], lay_rank[layout_of[b.jamo.medial]]
  if la ~= lb then return la < lb end
  return a._i < b._i
end)

-- Confusable blocks: same block with one jamo swapped for a look-alike.
local by_char = {}
for _, s in ipairs(syllables) do by_char[s.char] = s end
for _, s in ipairs(syllables) do
  local c = {}
  local l, v, t = s.jamo.initial, s.jamo.medial, s.jamo.final ~= J.null and s.jamo.final or nil
  for _, x in ipairs(confusable_of[l] or {}) do if Li[x] then c[#c + 1] = compose(x, v, t) end end
  for _, x in ipairs(confusable_of[v] or {}) do c[#c + 1] = compose(l, x, t) end
  local out = J.arr({})
  for _, x in ipairs(c) do if by_char[x] then out[#out + 1] = x end end
  s.confusable_with = out
end

-- Teaching order: each stage's jamo, then the blocks it unlocks.
local order, teaching = 0, {}
local jamo_items = {}
for _, x in ipairs(consonants) do jamo_items[x.char] = x end
for _, x in ipairs(vowels) do jamo_items[x.char] = x end
for si, s in ipairs(STAGES) do
  local g = J.arr({})
  for _, c in ipairs(chars(s.jamo)) do
    order = order + 1; jamo_items[c].order = order; g[#g + 1] = c
  end
  if #g > 0 then teaching[#teaching + 1] = { id = s.id, label = s.label, kind = 'jamo', items = g } end
  local b = J.arr({})
  for _, y in ipairs(syllables) do
    if y._stage == si then order = order + 1; y.order = order; b[#b + 1] = y.char end
  end
  if #b > 0 then
    teaching[#teaching + 1] = { id = 'blocks-' .. s.id, kind = 'syllables', items = b,
      label = { en = 'Syllable blocks: ' .. table.concat(b, ' '), fr = 'Syllabes : ' .. table.concat(b, ' '), es = 'Sílabas: ' .. table.concat(b, ' ') } }
  end
end
for _, s in ipairs(syllables) do s._stage = nil; s._i = nil end


J.order { 'meta', 'consonants', 'vowels', 'syllables', 'teaching_order', 'short_words', 'char', 'cp', 'alphabet_index', 'order',
  'name', 'ko', 'romanized', 'rr', 'initial', 'medial', 'final', 'sound_ipa', 'kind', 'layout', 'stroke_count', 'components',
  'jamo', 'stage', 'latin_anchor', 'latin_sound', 'en', 'fr', 'es', 'match', 'example', 'meaning', 'confusable_with',
  'note', 'verify', 'id', 'label', 'items', 'text', 'letters' }

J.write(OUT, {
  meta = {
    version = 1,
    script = 'Hang', lang = 'ko',
    notes = {
      'Korean Hangul (South Korean standard). Jamo use the compatibility jamo code points (U+3131..U+318E); blocks are precomposed syllables (U+AC00..U+D7A3).',
      'Romanization: Revised Romanization of Korean (2000). rr.initial / rr.final give the value at the start / end of a syllable; the vowel name is the vowel written with silent ㅇ.',
      'Stroke counts follow the standard school stroke order (top to bottom, left to right; ㄹ 3, ㅈ 2, ㅊ 3, ㅌ 3, ㅍ 4, ㅎ 3). A syllable block is written initial, vowel, final.',
      'Block layout: vertical vowels (ㅏ ㅓ ㅣ ...) sit right of the initial, horizontal vowels (ㅗ ㅜ ㅡ ...) below it, compound vowels wrap it; a final consonant (batchim) goes underneath.',
      'teaching_order: the six basic vowels, consonants by stage, aspirated next to their plain partners, y-vowels, ㅐ/ㅔ, compound vowels, tense consonants, then blocks with a final consonant. After each jamo stage come the blocks that use only jamo taught so far.',
      'verify = true: anchors that approximate a sound foreign languages lack (ㅓ ㅡ ㅢ) and letters whose handwritten form varies (ㅈ ㅊ written with 3 strokes in print style; ㅌ also written ㄷ first). A native speaker should review them.',
    },
    standards = { 'Revised Romanization of Korean (2000)', 'South Korean standard jamo names' },
  },
  consonants = consonants,
  vowels = vowels,
  syllables = syllables,
  teaching_order = teaching,
})
print(('hangul_ko.json: %d consonants, %d vowels, %d syllable blocks, %d groups'):format(#consonants, #vowels, #syllables, #teaching))
