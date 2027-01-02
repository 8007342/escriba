-- Generates devanagari_hi.json. Code points are checked against Unicode 16.0 names.
package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'
local UCD = require 'ucd'
local ch, U = utf8.char, UCD.U

local function ex(t) return { hi = t[1], romanized = t[2], iast = t[3], meaning = { en = t[4], fr = t[5], es = t[6] } } end
local function anc(a, m) return { en = a[1], fr = a[2], es = a[3], match = m } end

-- VOWELS: cp, name, matra cp|nil, matra name, iast, hindi_rom, ipa, anchor, match, example
local V = {
 {0x0905,'A',nil,nil,'a','a','[ə]',{'u in "but"','e in "le" (approx.)','a breve (approx.)'},'approx',{'अनार','anaar','anār','pomegranate','grenade','granada'}},
 {0x0906,'AA',0x093E,'AA','ā','aa','[aː]',{'a in "father"','a (pâte)','a'},'exact',{'आम','aam','ām','mango','mangue','mango'}},
 {0x0907,'I',0x093F,'I','i','i','[ɪ]',{'i in "bit"','i (bref)','i'},'approx',{'इमली','imli','imlī','tamarind','tamarin','tamarindo'}},
 {0x0908,'II',0x0940,'II','ī','ee / i','[iː]',{'ee in "see"','i (long)','i'},'exact',{'ईख','eekh','īkh','sugarcane','canne à sucre','caña de azúcar'}},
 {0x0909,'U',0x0941,'U','u','u','[ʊ]',{'u in "put"','ou (bref)','u'},'approx',{'उल्लू','ullu','ullū','owl','hibou','búho'}},
 {0x090A,'UU',0x0942,'UU','ū','oo / u','[uː]',{'oo in "food"','ou','u'},'exact',{'ऊन','oon','ūn','wool','laine','lana'}},
 {0x090B,'VOCALIC R',0x0943,'VOCALIC R','ṛ','ri','[rɪ]',{'ri in "rich"','ri','ri'},'approx',{'ऋषि','rishi','ṛṣi','sage (wise man)','sage (homme sage)','sabio'}},
 {0x090F,'E',0x0947,'E','e','e','[eː]',{'a in "cafe" (no glide)','é','e'},'exact',{'एक','ek','ek','one','un','uno'}},
 {0x0910,'AI',0x0948,'AI','ai','ai','[ɛː]',{'e in "bed", held long','è','e abierta'},'approx',{'ऐनक','ainak','ainak','spectacles','lunettes','gafas'}},
 {0x0913,'O',0x094B,'O','o','o','[oː]',{'o in "go" (no glide)','ô / eau','o'},'exact',{'ओखली','okhli','okhlī','mortar (for grinding)','mortier','mortero'}},
 {0x0914,'AU',0x094C,'AU','au','au','[ɔː]',{'aw in "law"','o ouvert (or)','o abierta'},'approx',{'औरत','aurat','aurat','woman','femme','mujer'}},
}

-- CONSONANTS: cp, name, iast, hindi_rom, ipa, varga, anchor, match, shape_group, example, extra
local C = {
 {0x0915,'KA','ka','ka','[k]','velar',{'k (unaspirated, as in "skin")','k','k'},'exact','stem_center',{'कमल','kamal','kamal','lotus','lotus','loto'}},
 {0x0916,'KHA','kha','kha','[kʰ]','velar',{'k + puff of air (kh)','k aspiré','k aspirada'},'approx','stem_right_loop',{'खरगोश','khargosh','khargoś','rabbit','lapin','conejo'}},
 {0x0917,'GA','ga','ga','[ɡ]','velar',{'g (go)','g (gare)','g (gato)'},'exact','stem_right',{'गमला','gamla','gamlā','flowerpot','pot de fleurs','maceta'}},
 {0x0918,'GHA','gha','gha','[ɡʱ]','velar',{'g + breath (gh)','g aspiré','g aspirada'},'approx','stem_right_loop',{'घर','ghar','ghar','house','maison','casa'}},
 {0x0919,'NGA','ṅa','nga','[ŋ]','velar',{'ng in "sing"','ng (parking)','n in "tengo"'},'approx','no_stem',{'गङ्गा','ganga','gaṅgā','Ganges (river)','Gange','Ganges'},{position='medial',note='Never word-initial; modern spelling usually uses anusvāra (गंगा).'}},
 {0x091A,'CA','ca','cha','[t͡ʃ]','palatal',{'ch (church)','tch','ch'},'approx','stem_right',{'चम्मच','chammach','cammac','spoon','cuillère','cuchara'}},
 {0x091B,'CHA','cha','chha','[t͡ʃʰ]','palatal',{'ch + puff of air','tch aspiré','ch aspirada'},'approx','no_stem',{'छतरी','chhatri','chatrī','umbrella','parapluie','paraguas'}},
 {0x091C,'JA','ja','ja','[d͡ʒ]','palatal',{'j (jam)','dj','y (aprox., "yo" enfático)'},'approx','stem_right',{'जहाज़','jahaaz','jahāz','ship','navire','barco'}},
 {0x091D,'JHA','jha','jha','[d͡ʒʱ]','palatal',{'j + breath','dj aspiré','y aspirada (aprox.)'},'approx','stem_right',{'झंडा','jhanda','jhaṇḍā','flag','drapeau','bandera'}},
 {0x091E,'NYA','ña','nya','[ɲ]','palatal',{'ny in "canyon"','gn (montagne)','ñ'},'exact','stem_right',{'व्यञ्जन','vyanjan','vyañjan','consonant; dish','consonne ; plat','consonante; plato'},{position='medial',note='Rare; modern spelling often uses anusvāra (व्यंजन).'}},
 {0x091F,'TTA','ṭa','ta (retroflex)','[ʈ]','retroflex',{'t with tongue curled back','t rétroflexe','t retrofleja'},'approx','no_stem',{'टमाटर','tamatar','ṭamāṭar','tomato','tomate','tomate'}},
 {0x0920,'TTHA','ṭha','tha (retroflex)','[ʈʰ]','retroflex',{'retroflex t + puff of air','t rétroflexe aspiré','t retrofleja aspirada'},'approx','no_stem',{'ठंडा','thanda','ṭhaṇḍā','cold','froid','frío'}},
 {0x0921,'DDA','ḍa','da (retroflex)','[ɖ]','retroflex',{'d with tongue curled back','d rétroflexe','d retrofleja'},'approx','no_stem',{'डाकिया','dakiya','ḍākiyā','postman','facteur','cartero'}},
 {0x0922,'DDHA','ḍha','dha (retroflex)','[ɖʱ]','retroflex',{'retroflex d + breath','d rétroflexe aspiré','d retrofleja aspirada'},'approx','no_stem',{'ढोल','dhol','ḍhol','drum','tambour','tambor'}},
 {0x0923,'NNA','ṇa','na (retroflex)','[ɳ]','retroflex',{'n with tongue curled back','n rétroflexe','n retrofleja'},'approx','stem_right',{'बाण','baan','bāṇ','arrow','flèche','flecha'},{position='final',note='Never word-initial in native words.'}},
 {0x0924,'TA','ta','ta','[t̪]','dental',{'t (tongue on teeth)','t','t'},'exact','stem_right',{'तरबूज़','tarbooz','tarbūz','watermelon','pastèque','sandía'}},
 {0x0925,'THA','tha','tha','[t̪ʰ]','dental',{'dental t + puff of air (not "th" of "think")','t aspiré','t aspirada'},'approx','stem_right_loop',{'थाली','thali','thālī','plate (meal platter)','assiette (plateau)','plato (bandeja)'}},
 {0x0926,'DA','da','da','[d̪]','dental',{'d (tongue on teeth)','d','d'},'exact','no_stem',{'दवाई','davai','davāī','medicine','médicament','medicina'}},
 {0x0927,'DHA','dha','dha','[d̪ʱ]','dental',{'dental d + breath','d aspiré','d aspirada'},'approx','stem_right_loop',{'धनुष','dhanush','dhanuṣ','bow (weapon)','arc','arco'}},
 {0x0928,'NA','na','na','[n]','dental',{'n','n','n'},'exact','stem_right',{'नल','nal','nal','tap / faucet','robinet','grifo'}},
 {0x092A,'PA','pa','pa','[p]','labial',{'p (unaspirated, as in "spin")','p','p'},'exact','stem_right',{'पतंग','patang','pataṅg','kite (toy)','cerf-volant','cometa (juguete)'}},
 {0x092B,'PHA','pha','pha','[pʰ]','labial',{'p + puff of air (often [f])','p aspiré','p aspirada'},'approx','stem_right',{'फल','phal','phal','fruit','fruit','fruta'}},
 {0x092C,'BA','ba','ba','[b]','labial',{'b','b','b'},'exact','stem_right',{'बत्तख','battakh','battakh','duck','canard','pato'}},
 {0x092D,'BHA','bha','bha','[bʱ]','labial',{'b + breath','b aspiré','b aspirada'},'approx','stem_right',{'भालू','bhalu','bhālū','bear','ours','oso'}},
 {0x092E,'MA','ma','ma','[m]','labial',{'m','m','m'},'exact','stem_right',{'मछली','machhli','machlī','fish','poisson','pez'}},
 {0x092F,'YA','ya','ya','[j]','semivowel',{'y (yes)','y (yeux)','y (yo)'},'exact','stem_right_loop',{'यात्रा','yatra','yātrā','journey','voyage','viaje'}},
 {0x0930,'RA','ra','ra','[ɾ]','semivowel',{'r (tapped)','r roulé (un battement)','r (pero)'},'approx','no_stem',{'रथ','rath','rath','chariot','char (antique)','carro (de guerra)'}},
 {0x0932,'LA','la','la','[l]','semivowel',{'l','l','l'},'exact','stem_right',{'लट्टू','lattu','laṭṭū','spinning top','toupie','peonza'}},
 {0x0935,'VA','va','va / wa','[ʋ]','semivowel',{'between v and w','v / w','b/v suave'},'approx','stem_right',{'वन','van','van','forest','forêt','bosque'}},
 {0x0936,'SHA','śa','sha','[ʃ]','sibilant',{'sh','ch (chat)','sh (aprox.)'},'approx','stem_right',{'शहर','shahar','śahar','city','ville','ciudad'}},
 {0x0937,'SSA','ṣa','sha (retroflex)','[ʂ] (Hindi usually [ʃ])','sibilant',{'sh','ch (chat)','sh (aprox.)'},'approx','stem_right',{'षट्कोण','shatkon','ṣaṭkoṇ','hexagon','hexagone','hexágono'},{note='In Hindi pronounced like श; mostly in Sanskrit loanwords.'}},
 {0x0938,'SA','sa','sa','[s]','sibilant',{'s','s','s'},'exact','stem_right',{'सेब','seb','seb','apple','pomme','manzana'}},
 {0x0939,'HA','ha','ha','[ɦ]','glottal',{'h (voiced, ahead)','h aspiré','j suave'},'approx','no_stem',{'हाथी','haathi','hāthī','elephant','éléphant','elefante'}},
}

-- Teaching order (consonants) by shape family.
local CORD = { 'ग','न','त','म','भ','स','प','ष','फ','व','ब','क','य','थ','ध','घ','च','ज','ख','ल','श','ण','झ','ञ','ट','ठ','ड','ढ','द','ह','र','छ','ङ' }
assert(#CORD == 33)
local cord = {} for i, c in ipairs(CORD) do cord[c] = i end

local VIRAMA = 0x094D
UCD.check(VIRAMA, 'DEVANAGARI SIGN VIRAMA')

local vowels = {}
for i, v in ipairs(V) do
  UCD.check(v[1], 'DEVANAGARI LETTER ' .. v[2])
  local e = { order = i, char = ch(v[1]), cp = U(v[1]), unicode_name = UCD.name(v[1]),
    iast = v[5], hindi_rom = v[6], sound_ipa = v[7], latin_anchor = anc(v[8], v[9]), example = ex(v[10]) }
  assert(v[10][1]:find(ch(v[1]), 1, true), 'vowel example lacks ' .. v[5])
  if v[3] then
    UCD.check(v[3], 'DEVANAGARI VOWEL SIGN ' .. v[4])
    e.matra = { char = ch(v[3]), cp = U(v[3]), unicode_name = UCD.name(v[3]), with_ka = ch(0x0915) .. ch(v[3]), with_ka_seq = UCD.seq { 0x0915, v[3] } }
    if v[3] == 0x093F then e.matra.note = 'Written to the LEFT of the consonant but typed/stored AFTER it (logical order). Write the consonant first, then the i-mātrā, then the headline.' end
  else
    e.matra = J.null
    e.note = 'Inherent vowel: every consonant without a mātrā or virama is read with this vowel (often silent at word end in Hindi: schwa deletion).'
  end
  vowels[#vowels + 1] = e
end

local consonants = {}
for i, c in ipairs(C) do
  UCD.check(c[1], 'DEVANAGARI LETTER ' .. c[2])
  local g = ch(c[1])
  assert(c[10][1]:find(g, 1, true), 'consonant example lacks ' .. c[3])
  local e = { alphabet_index = i, order = #V + cord[g], char = g, cp = U(c[1]), unicode_name = UCD.name(c[1]),
    iast = c[3], hindi_rom = c[4], sound_ipa = c[5], varga = c[6], latin_anchor = anc(c[7], c[8]),
    shape_group = c[9], half_form = g .. ch(VIRAMA), half_form_seq = UCD.seq { c[1], VIRAMA }, example = ex(c[10]) }
  if c[11] then for k, x in pairs(c[11]) do e[k] = x end end
  consonants[#consonants + 1] = e
end
table.sort(consonants, function(a, b) return a.alphabet_index < b.alphabet_index end)

local n = #V + #C
-- EXTRAS (signs and nukta letters)
local X = {
 {'anusvara',{0x0902},'DEVANAGARI SIGN ANUSVARA','ṃ / ṁ','n / m','nasal [n]/[m]/[ŋ] (assimilates to next consonant) or nasalized vowel',{'n / m (nasal)','n (nasal)','n (nasal)'},'approx',{'अंगूर','angoor','aṃgūr','grapes','raisin','uvas'},'Dot above the headline.'},
 {'candrabindu',{0x0901},'DEVANAGARI SIGN CANDRABINDU','m̐ / ̃','n (nasal)','nasalized vowel [ã]',{'(nasal vowel)','an / on (voyelle nasale)','(vocal nasal)'},'approx',{'चाँद','chaand','cā̃d','moon','lune','luna'},'Moon + dot above the headline; replaced by anusvāra when a mātrā sits above the headline.'},
 {'visarga',{0x0903},'DEVANAGARI SIGN VISARGA','ḥ','h','[h] echo after a vowel',{'h (breath)','h','j suave'},'approx',{'दुःख','dukh','duḥkh','sorrow','chagrin','pena'},'Two dots, like a colon, after the letter; rare in Hindi (Sanskrit words).'},
 {'virama',{VIRAMA},'DEVANAGARI SIGN VIRAMA','(none)','(none)','removes the inherent a',{'(no vowel)','(pas de voyelle)','(sin vocal)'},'none',{'जगत्','jagat','jagat','world','monde','mundo'},'Also called halant: a small slash below; between consonants it triggers half forms / conjuncts.'},
 {'nukta',{0x093C},'DEVANAGARI SIGN NUKTA','(modifier)','(modifier)','marks borrowed sounds (Persian/Arabic/English)',{'(dot below)','(point souscrit)','(punto debajo)'},'none',{'ज़मीन','zameen','zamīn','land / ground','terre','tierra'},'A dot below a consonant; type it right after the consonant.'},
 {'za',{0x091C,0x093C},nil,'za','za','[z]',{'z','z','z (sonora)'},'exact',{'ज़मीन','zameen','zamīn','land / ground','terre','tierra'},'ज + nukta.'},
 {'fa',{0x092B,0x093C},nil,'fa','fa','[f]',{'f','f','f'},'exact',{'फ़ोन','fon','fon','phone','téléphone','teléfono'},'फ + nukta.'},
 {'qa',{0x0915,0x093C},nil,'qa','qa','[q]',{'deep k','k profond','k profunda'},'approx',{'क़लम','qalam','qalam','pen','stylo','bolígrafo'},'क + nukta; many speakers say [k].'},
 {'kha_nukta',{0x0916,0x093C},nil,'xa','kha','[x]',{'ch in "loch"','r (gorge, approx.)','j (jamón)'},'approx',{'ख़त','khat','xat','letter (mail)','lettre (courrier)','carta'},'ख + nukta; many speakers say [kʰ].'},
 {'gha_nukta',{0x0917,0x093C},nil,'ġa','gha','[ɣ]',{'gargled g','r (Paris)','g (lago)'},'approx',{'ग़ज़ल','ghazal','ġazal','ghazal (poem)','ghazal','gazal'},'ग + nukta; many speakers say [ɡ].'},
 {'rra',{0x0921,0x093C},nil,'ṛa','ra (flapped)','[ɽ]',{'flapped r with curled tongue','r battu rétroflexe','r retrofleja'},'approx',{'पेड़','ped','peṛ','tree','arbre','árbol'},'ड + nukta; a native Hindi sound, never word-initial.'},
 {'rha',{0x0922,0x093C},nil,'ṛha','rha','[ɽʱ]',{'flapped retroflex r + breath','r rétroflexe aspiré','r retrofleja aspirada'},'approx',{'पढ़ना','padhna','paṛhnā','to read / study','lire / étudier','leer / estudiar'},'ढ + nukta; never word-initial.'},
}
local extras = {}
for i, x in ipairs(X) do
  if x[3] then UCD.check(x[2][1], x[3]) end
  for _, c in ipairs(x[2]) do assert(UCD.name(c), 'unknown cp') end
  local s = UCD.str(x[2])
  assert(x[9][1]:find(s, 1, true), 'extra example lacks ' .. x[1])
  local e = { id = x[1], order = n + i, extended = true, char = s, seq = UCD.seq(x[2]),
    display = (#x[2] == 1 and x[1] ~= 'nukta' and x[1] ~= 'virama') and (ch(0x0915) .. s) or ((x[1] == 'nukta' or x[1] == 'virama') and ch(0x0915) .. s or s),
    iast = x[4], hindi_rom = x[5], sound_ipa = x[6], latin_anchor = anc(x[7], x[8]), example = ex(x[9]), note = x[10] }
  if #x[2] == 2 then e.note = e.note .. ' Store decomposed (consonant + U+093C); the precomposed U+0958–U+095F are excluded from Unicode composition.' end
  extras[#extras + 1] = e
end
n = n + #X

-- CONJUNCTS: components, iast, hindi_rom, example, note
local K = {
 {{0x0915,VIRAMA,0x0937},'kṣa','ksha',{'क्षमा','kshama','kṣamā','forgiveness','pardon','perdón'},'Shape is not built from क + ष; learn as a unit.'},
 {{0x0924,VIRAMA,0x0930},'tra','tra',{'त्रिकोण','trikon','trikoṇ','triangle','triangle','triángulo'},'र after a consonant becomes a small slanted stroke at the foot.'},
 {{0x091C,VIRAMA,0x091E},'jña','gya',{'ज्ञान','gyaan','jñān','knowledge','savoir','conocimiento'},'Pronounced [ɡjə] in Hindi; learn as a unit.'},
 {{0x0936,VIRAMA,0x0930},'śra','shra',{'श्रम','shram','śram','labour','travail','trabajo'},'श takes a special form before र.'},
 {{0x0938,VIRAMA,0x0924},'sta','sta',{'नमस्ते','namaste','namaste','hello','bonjour','hola'},'Half स (stem dropped) + त.'},
 {{0x092A,VIRAMA,0x0930},'pra','pra',{'प्रकाश','prakaash','prakāś','light (that shines)','lumière','luz'},nil},
 {{0x0915,VIRAMA,0x0930},'kra','kra',{'क्रम','kram','kram','order / sequence','ordre','orden'},nil},
 {{0x0926,VIRAMA,0x092F},'dya','dya',{'विद्यालय','vidyaalay','vidyālay','school','école','escuela'},'Often written as a stacked/ligated form; font-dependent.'},
 {{0x0926,VIRAMA,0x0927},'ddha','ddha',{'शुद्ध','shuddh','śuddh','pure','pur','puro'},'Stacked form (ध below द) in most fonts.'},
 {{0x0928,VIRAMA,0x0939},'nha','nha',{'नन्हा','nanha','nanhā','tiny','tout petit','pequeñito'},nil},
 {{0x091F,VIRAMA,0x0930},'ṭra','tra (retroflex)',{'ट्रेन','tren','ṭren','train','train','tren'},'Under round letters (ट ड ठ ढ) र is a small caret (^) below.'},
 {{0x0930,VIRAMA,0x092E},'rma','rma',{'धर्म','dharm','dharm','religion / duty','religion / devoir','religión / deber'},'Reph: र before a consonant becomes a small hook above the headline at the END of the syllable, written last.'},
}
local conjuncts = {}
for i, k in ipairs(K) do
  local s = UCD.str(k[1])
  assert(k[4][1]:find(s, 1, true), 'conjunct example lacks ' .. k[2])
  local comps = {}
  for _, c in ipairs(k[1]) do if c ~= VIRAMA then comps[#comps + 1] = ch(c) end end
  local e = { order = n + i, extended = true, char = s, seq = UCD.seq(k[1]), components = comps,
    iast = k[2], hindi_rom = k[3], example = ex(k[4]) }
  if k[5] then e.note = k[5] end
  conjuncts[#conjuncts + 1] = e
end

local SG = {
  stem_right = 'right vertical stem (पाई) with the body to its left',
  stem_right_loop = 'right stem with a loop/closed body; headline may be broken (ध भ थ)',
  stem_center = 'central vertical stem (क फ-like)',
  no_stem = 'no full vertical stem; rounded body hanging from the headline',
}

J.order { 'meta', 'id', 'alphabet_index', 'order', 'extended', 'char', 'display', 'cp', 'seq', 'unicode_name', 'components',
  'iast', 'hindi_rom', 'sound_ipa', 'varga', 'latin_anchor', 'en', 'fr', 'es', 'match', 'shape_group', 'matra', 'with_ka', 'with_ka_seq',
  'half_form', 'half_form_seq', 'position', 'example', 'hi', 'romanized', 'meaning', 'note', 'verify',
  'teaching_order', 'shape_groups', 'confusables', 'vowels', 'consonants', 'extras', 'conjuncts' }

J.write(J.OUT .. 'devanagari_hi.json', {
  meta = {
    script = 'Devanagari', language = 'hi (Hindi)', direction = 'ltr', version = 1, script_type = 'abugida: consonants carry an inherent "a" [ə]; other vowels attach as mātrā signs.',
    transliteration = 'iast = IAST (International Alphabet of Sanskrit Transliteration), applied to Hindi with final schwa dropped as pronounced (kamal, not kamala). hindi_rom = common informal Hindi romanization (aa/ee/oo, sh, chh); it does not distinguish dental from retroflex.',
    shirorekha_note = 'The headline (शिरोरेखा shirorekhā) joins the letters of a word. Standard handwriting instruction: write each letter body (and its stem) first, then the vowel signs, and draw the headline LAST in one stroke across the word. Some letters have a break in the headline (ध vs घ, भ vs म): drawing the headline last keeps that gap visible. Letters hang from the headline; there is no baseline.',
    stroke_order_note = 'Per letter: body top-left to right, then the right stem top to bottom, then marks (mātrā, nukta, anusvāra), then the headline.',
    teaching_order_rationale = 'Vowels first with their mātrās demonstrated on क (standard Hindi primer order). Consonants then follow SHAPE families rather than varga: simple right-stem letters (ग न त म भ स), the प family, व/ब/क, looped stems (य थ ध घ), other stems, then stemless round letters (ट ठ ड ढ द ह र छ ङ). varga is kept on each consonant for the traditional order (alphabet_index).',
    rendering_advice = 'Store text in logical order with base code points; conjuncts, half forms and i-mātrā reordering are produced by the font/shaper. Use ZWJ (U+200D) after virama to force a half form in a teaching display, ZWNJ (U+200C) to force a visible virama.',
    counts = { vowels = #vowels, consonants = #consonants, extras = #extras, conjuncts = #conjuncts },
  },
  teaching_order = CORD,
  shape_groups = SG,
  confusables = {
    { letters = { 'घ', 'ध' }, tip = 'ध has a gap in the headline over its left part.' },
    { letters = { 'म', 'भ' }, tip = 'भ has a gap in the headline over its left part.' },
    { letters = { 'ख', 'रव' }, tip = 'ख is one letter joined at the bottom; रव is two letters.' },
    { letters = { 'ब', 'व' }, tip = 'ब has a diagonal stroke inside the loop.' },
    { letters = { 'ड', 'ड़' }, tip = 'The nukta dot changes [ɖ] to flapped [ɽ].' },
    { letters = { 'प', 'ष' }, tip = 'ष has a diagonal stroke across the body.' },
    { letters = { 'ड', 'ङ' }, tip = 'ङ is ड with a dot on the right; ङ is rare and never word-initial.' },
  },
  vowels = vowels,
  consonants = consonants,
  extras = extras,
  conjuncts = conjuncts,
})
print(string.format('devanagari_hi.json: %d vowels, %d consonants, %d extras, %d conjuncts', #vowels, #consonants, #extras, #conjuncts))
