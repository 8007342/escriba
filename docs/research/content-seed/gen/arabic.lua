-- Generates arabic.json. Positional presentation forms are DERIVED from the
-- Unicode 16.0 decomposition table (perl's unicore/Decomposition.pl), not typed by hand.
package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'

-- 1. Load <isolated>/<final>/<initial>/<medial> compatibility decompositions.
local pres = {}   -- pres[form][ "0628" or "0644 0627" ] = codepoint
for line in io.lines('/usr/share/perl5/unicore/Decomposition.pl') do
  local cp, form, base = line:match('^(%x+)\t\t<(%a+)> ([%x ]+)$')
  if cp and (form == 'isolated' or form == 'final' or form == 'initial' or form == 'medial') then
    local n = tonumber(cp, 16)
    if n >= 0xFE70 and n <= 0xFEFF then   -- Presentation Forms-B only
      pres[form] = pres[form] or {}
      pres[form][base] = n
    end
  end
end

local function U(n) return string.format('U+%04X', n) end
local ZWJ = utf8.char(0x200D)

local function forms_for(bases)  -- bases: list of code points
  local key = {}
  for i, b in ipairs(bases) do key[i] = string.format('%04X', b) end
  key = table.concat(key, ' ')
  local base_str = ''
  for _, b in ipairs(bases) do base_str = base_str .. utf8.char(b) end
  local out = {}
  for _, f in ipairs { 'isolated', 'initial', 'medial', 'final' } do
    local cp = pres[f] and pres[f][key]
    if cp then
      local ctx = ({ isolated = base_str, initial = base_str .. ZWJ, medial = ZWJ .. base_str .. ZWJ, final = ZWJ .. base_str })[f]
      out[f] = { char = utf8.char(cp), presentation_cp = U(cp), contextual = ctx }
    else
      out[f] = J.null
    end
  end
  return out
end

-- 2. Letter data.
-- fields: base cp, name_ar, name_rom, simple translit, DIN 31635 translit, IPA,
-- anchor {en, fr, es} (reference Latin letter/digraph we show + whether sound is exact),
-- dots {count, position}, family, example {ar, vocalized, translit, en, fr, es}, notes
local L = {
 {0x0627,'ألف','alif','ā / a','ā','/aː/ (also seat of hamza)',{'A','a','a'},'approx',0,'none','alif',
   {'أسد','أَسَد','asad','lion','lion','león'},'Long vowel /aː/ or a silent carrier for hamza (أ إ). Never joins to the following letter.'},
 {0x0628,'باء','bāʾ','b','b','/b/',{'B','b','b'},'exact',1,'below','ba',
   {'باب','بَاب','bāb','door','porte','puerta'},nil},
 {0x062A,'تاء','tāʾ','t','t','/t/',{'T','t','t'},'exact',2,'above','ba',
   {'تمر','تَمْر','tamr','dates (fruit)','dattes','dátiles'},nil},
 {0x062B,'ثاء','thāʾ','th','ṯ','/θ/',{'TH (think)','s (approx.)','Z/C (castellano: zapato)'},'approx',3,'above','ba',
   {'ثعلب','ثَعْلَب','thaʿlab','fox','renard','zorro'},'English "th" in "think"; Castilian Spanish z/ce/ci is the same sound.'},
 {0x062C,'جيم','jīm','j','ǧ (ISO 233: ǧ; some: j)','/d͡ʒ/ (Egypt: /g/)',{'J (jam)','DJ (djinn)','Y/CH (aprox., "yo" enfático)'},'approx',1,'below','jim',
   {'جمل','جَمَل','jamal','camel','chameau','camello'},'Pronounced /g/ in Egyptian Arabic, /ʒ/ in much of the Levant and Maghreb.'},
 {0x062D,'حاء','ḥāʾ','ḥ (h)','ḥ','/ħ/',{'H (breathy)','H (aspiré)','J (suave)'},'none',0,'none','jim',
   {'حليب','حَلِيب','ḥalīb','milk','lait','leche'},'Voiceless pharyngeal fricative; no Latin equivalent. Show H as the nearest anchor but mark as "new sound".'},
 {0x062E,'خاء','khāʾ','kh','ḫ','/x/',{'KH (Scottish loch)','R (approx., gorge)','J (jamón)'},'approx',1,'above','jim',
   {'خبز','خُبْز','khubz','bread','pain','pan'},'Spanish j/ge/gi is an excellent anchor.'},
 {0x062F,'دال','dāl','d','d','/d/',{'D','d','d'},'exact',0,'none','dal',
   {'دب','دُبّ','dubb','bear','ours','oso'},'Non-connector.'},
 {0x0630,'ذال','dhāl','dh','ḏ','/ð/',{'TH (this)','z (approx.)','D (nada, entre vocales)'},'approx',1,'above','dal',
   {'ذهب','ذَهَب','dhahab','gold','or','oro'},'Non-connector. English "th" in "this"; Spanish intervocalic d.'},
 {0x0631,'راء','rāʾ','r','r','/r/ (tap/trill)',{'R (rolled)','R (roulé)','R / RR'},'approx',0,'none','ra',
   {'رجل','رَجُل','rajul','man','homme','hombre'},'Non-connector. Spanish r is a near-exact match.'},
 {0x0632,'زاي','zāy','z','z','/z/',{'Z','z','Z (sonora, approx.)'},'exact',1,'above','ra',
   {'زيت','زَيْت','zayt','oil','huile','aceite'},'Non-connector. Also called zayn.'},
 {0x0633,'سين','sīn','s','s','/s/',{'S','s','s'},'exact',0,'none','sin',
   {'سمك','سَمَك','samak','fish','poisson','pez, pescado'},nil},
 {0x0634,'شين','shīn','sh','š','/ʃ/',{'SH','CH (chat)','SH (approx. CH)'},'approx',3,'above','sin',
   {'شمس','شَمْس','shams','sun','soleil','sol'},nil},
 {0x0635,'صاد','ṣād','ṣ','ṣ','/sˤ/',{'S (emphatic)','S (emphatique)','S (enfática)'},'approx',0,'none','sad',
   {'صقر','صَقْر','ṣaqr','falcon','faucon','halcón'},'Emphatic (pharyngealized) s; darkens neighbouring vowels.'},
 {0x0636,'ضاد','ḍād','ḍ','ḍ','/dˤ/',{'D (emphatic)','D (emphatique)','D (enfática)'},'approx',1,'above','sad',
   {'ضفدع','ضِفْدَع','ḍifdaʿ','frog','grenouille','rana'},'Arabic is called "the language of ḍād".'},
 {0x0637,'طاء','ṭāʾ','ṭ','ṭ','/tˤ/',{'T (emphatic)','T (emphatique)','T (enfática)'},'approx',0,'none','ta',
   {'طبيب','طَبِيب','ṭabīb','doctor','médecin','médico'},nil},
 {0x0638,'ظاء','ẓāʾ','ẓ','ẓ (also ḏ̣)','/ðˤ/ (often [zˤ])',{'TH/Z (emphatic)','Z (emphatique)','Z/D (enfática)'},'approx',1,'above','ta',
   {'ظرف','ظَرْف','ẓarf','envelope','enveloppe','sobre (de carta)'},nil},
 {0x0639,'عين','ʿayn','ʿ (\')','ʿ','/ʕ/',{'(none)','(aucune)','(ninguna)'},'none',0,'none','ayn',
   {'عين','عَيْن','ʿayn','eye','œil','ojo'},'Voiced pharyngeal; no Latin anchor. Teach as a new sound; the letter name itself means "eye".'},
 {0x063A,'غين','ghayn','gh','ġ','/ɣ/',{'GH (approx. gargled R)','R (Paris)','G (lago, suave)'},'approx',1,'above','ayn',
   {'غزال','غَزَال','ghazāl','gazelle','gazelle','gacela'},'French uvular r is a good anchor.'},
 {0x0641,'فاء','fāʾ','f','f','/f/',{'F','f','f'},'exact',1,'above','fa',
   {'فيل','فِيل','fīl','elephant','éléphant','elefante'},'Maghrebi script writes the dot below.'},
 {0x0642,'قاف','qāf','q','q','/q/',{'Q (deep K)','Q (K profond)','K (profunda)'},'approx',2,'above','fa',
   {'قمر','قَمَر','qamar','moon','lune','luna'},'Maghrebi script writes a single dot above.'},
 {0x0643,'كاف','kāf','k','k','/k/',{'K','k / c','k / c'},'exact',0,'none','kaf',
   {'كتاب','كِتَاب','kitāb','book','livre','libro'},'Isolated/final forms carry a small hamza-like mark (not a dot).'},
 {0x0644,'لام','lām','l','l','/l/',{'L','l','l'},'exact',0,'none','lam',
   {'ليمون','لَيْمُون','laymūn','lemon','citron','limón'},'لام + ألف must be written as the ligature لا.'},
 {0x0645,'ميم','mīm','m','m','/m/',{'M','m','m'},'exact',0,'none','mim',
   {'ماء','مَاء','māʾ','water','eau','agua'},nil},
 {0x0646,'نون','nūn','n','n','/n/',{'N','n','n'},'exact',1,'above','ba',
   {'نار','نَار','nār','fire','feu','fuego'},'Initial/medial forms share the ba body; isolated/final is a deeper bowl.'},
 {0x0647,'هاء','hāʾ','h','h','/h/',{'H (hat)','H (aspiré, approx.)','J (suave, approx.)'},'approx',0,'none','ha',
   {'هلال','هِلَال','hilāl','crescent moon','croissant de lune','luna creciente'},'Four quite different positional shapes; teach each form explicitly.'},
 {0x0648,'واو','wāw','w / ū','w / ū','/w/, /uː/',{'W','OU','U (hueso)'},'approx',0,'none','waw',
   {'وردة','وَرْدَة','warda','rose (flower)','rose','rosa'},'Non-connector. Consonant /w/ or long vowel /uː/.'},
 {0x064A,'ياء','yāʾ','y / ī','y / ī','/j/, /iː/',{'Y','Y / I','Y / I'},'approx',2,'below','ba',
   {'يد','يَد','yad','hand','main','mano'},'Initial/medial forms share the ba body (two dots below). Egyptian usage often drops the final dots (= ى).'},
}

local NONCONN = { [0x0627] = true, [0x062F] = true, [0x0630] = true, [0x0631] = true, [0x0632] = true, [0x0648] = true }

-- Teaching order by shape family (see README).
local ORDER = { 0x0627, 0x0628, 0x062A, 0x062B, 0x0646, 0x064A,      -- alif + ba body (teeth)
  0x062F, 0x0630, 0x0631, 0x0632, 0x0648,                            -- non-connectors
  0x062C, 0x062D, 0x062E,                                            -- jim
  0x0633, 0x0634, 0x0635, 0x0636, 0x0637, 0x0638,                    -- teeth / loops
  0x0639, 0x063A, 0x0641, 0x0642, 0x0643, 0x0644, 0x0645, 0x0647 }
local order_of = {}
for i, cp in ipairs(ORDER) do order_of[cp] = i end
assert(#ORDER == 28)

local FAMILY = {
  alif = { 'ا' }, ba = { 'ب', 'ت', 'ث', 'ن', 'ي' }, jim = { 'ج', 'ح', 'خ' }, dal = { 'د', 'ذ' }, ra = { 'ر', 'ز' },
  sin = { 'س', 'ش' }, sad = { 'ص', 'ض' }, ta = { 'ط', 'ظ' }, ayn = { 'ع', 'غ' }, fa = { 'ف', 'ق' },
  kaf = { 'ك' }, lam = { 'ل' }, mim = { 'م' }, ha = { 'ه' }, waw = { 'و' },
}

local letters = {}
for i, r in ipairs(L) do
  local cp = r[1]
  local e = {
    alphabet_index = i,
    order = order_of[cp],
    char = utf8.char(cp),
    base_cp = U(cp),
    name = { ar = r[2], romanized = r[3] },
    translit = { simple = r[4], din31635 = r[5] },
    sound_ipa = r[6],
    latin_anchor = { en = r[7][1], fr = r[7][2], es = r[7][3], match = r[8] },
    dots = { count = r[9], position = r[10] },
    shape_family = r[11],
    connects_left = not NONCONN[cp],
    forms = forms_for { cp },
    example = { ar = r[12][1], vocalized = r[12][2], translit = r[12][3], meaning = { en = r[12][4], fr = r[12][5], es = r[12][6] } },
  }
  if r[13] then e.note = r[13] end
  -- sanity: connectors must have 4 forms, non-connectors exactly isolated+final
  if e.connects_left then assert(e.forms.initial ~= J.null and e.forms.medial ~= J.null, r[3])
  else assert(e.forms.initial == J.null and e.forms.medial == J.null, r[3]) end
  assert(e.forms.isolated ~= J.null and e.forms.final ~= J.null, r[3])
  letters[#letters + 1] = e
end
table.sort(letters, function(a, b) return a.alphabet_index < b.alphabet_index end)

local function hamza_seat(cp, name, note)
  return { char = utf8.char(cp), base_cp = U(cp), name = name, connects_left = not ({ [0x0622]=1,[0x0623]=1,[0x0624]=1,[0x0625]=1 })[cp], forms = forms_for { cp }, note = note }
end

local extras = {
  { id = 'hamza', order = 29, char = 'ء', base_cp = 'U+0621', name = { ar = 'همزة', romanized = 'hamza' },
    translit = { simple = "' (ʾ)", din31635 = 'ʾ' }, sound_ipa = '/ʔ/ (glottal stop)',
    latin_anchor = { en = "(uh-oh catch)", fr = '(coup de glotte)', es = '(golpe glótico)', match = 'none' },
    connects_left = false, dots = { count = 0, position = 'none' }, shape_family = 'hamza',
    forms = forms_for { 0x0621 },
    seats = {
      hamza_seat(0x0623, 'hamza on alif (above)'), hamza_seat(0x0625, 'hamza on alif (below)'),
      hamza_seat(0x0622, 'alif madda (ʾā)'), hamza_seat(0x0624, 'hamza on wāw'),
      hamza_seat(0x0626, 'hamza on yāʾ seat (dotless)', 'Joins on both sides; written without dots.'),
    },
    example = { ar = 'سماء', vocalized = 'سَمَاء', translit = 'samāʾ', meaning = { en = 'sky', fr = 'ciel', es = 'cielo' } },
    note = 'Not counted among the 28 letters. Stand-alone ء never joins; usually it sits on a carrier (seat).' },
  { id = 'taa_marbuta', order = 30, char = 'ة', base_cp = 'U+0629', name = { ar = 'تاء مربوطة', romanized = 'tāʾ marbūṭa' },
    translit = { simple = 'a / at', din31635 = 'a / at (ẗ)' }, sound_ipa = '/a/ (pausal), /at/ in construct',
    latin_anchor = { en = 'A (silent T)', fr = 'A', es = 'A', match = 'approx' },
    connects_left = false, dots = { count = 2, position = 'above' }, shape_family = 'ha',
    forms = forms_for { 0x0629 },
    example = { ar = 'مدرسة', vocalized = 'مَدْرَسَة', translit = 'madrasa', meaning = { en = 'school', fr = 'école', es = 'escuela' } },
    note = 'Only word-final, so only isolated and final forms. Shape = hāʾ + the two dots of tāʾ. Usually marks feminine nouns.' },
  { id = 'alif_maqsura', order = 31, char = 'ى', base_cp = 'U+0649', name = { ar = 'ألف مقصورة', romanized = 'alif maqṣūra' },
    translit = { simple = 'ā / á', din31635 = 'ā (á)' }, sound_ipa = '/aː/',
    latin_anchor = { en = 'A', fr = 'A', es = 'A', match = 'approx' },
    connects_left = true, dots = { count = 0, position = 'none' }, shape_family = 'ba',
    forms = forms_for { 0x0649 },
    example = { ar = 'مقهى', vocalized = 'مَقْهَى', translit = 'maqhā', meaning = { en = 'café', fr = 'café (lieu)', es = 'café (lugar)' } },
    note = 'Dotless yāʾ shape, word-final only in standard spelling (Unicode also defines initial/medial presentation forms U+FBE8/FBE9 for Uighur etc.; not listed here). Do not confuse with ي.' },
  { id = 'lam_alif', order = 32, char = 'لا', base_cp = 'U+0644 U+0627', name = { ar = 'لام ألف', romanized = 'lām-alif' },
    translit = { simple = 'lā', din31635 = 'lā' }, sound_ipa = '/laː/',
    latin_anchor = { en = 'LA', fr = 'LA', es = 'LA', match = 'exact' },
    connects_left = false, dots = { count = 0, position = 'none' }, shape_family = 'ligature',
    forms = forms_for { 0x0644, 0x0627 },
    variants = { { seq = 'لأ', forms = forms_for { 0x0644, 0x0623 } }, { seq = 'لإ', forms = forms_for { 0x0644, 0x0625 } }, { seq = 'لآ', forms = forms_for { 0x0644, 0x0622 } } },
    example = { ar = 'سلام', vocalized = 'سَلَام', translit = 'salām', meaning = { en = 'peace / hello', fr = 'paix / salut', es = 'paz / hola' } },
    note = 'Mandatory ligature: lām followed by alif is always written لا. It is two letters; type them as U+0644 U+0627 and let the font form the ligature. Presentation ligatures exist only in isolated and final forms (alif never joins left).' },
}
for _, x in ipairs(extras) do
  x.extended = true
  x.example.meaning = x.example.meaning
end

J.order { 'meta', 'id', 'alphabet_index', 'order', 'extended', 'char', 'seq', 'base_cp', 'name', 'ar', 'romanized', 'translit', 'simple', 'din31635',
  'sound_ipa', 'latin_anchor', 'en', 'fr', 'es', 'match', 'connects_left', 'dots', 'count', 'position', 'shape_family',
  'forms', 'isolated', 'initial', 'medial', 'final', 'presentation_cp', 'contextual', 'seats', 'variants',
  'example', 'vocalized', 'meaning', 'note', 'letters', 'extras', 'shape_families', 'teaching_order' }

local fam_list = {}
for _, id in ipairs { 'alif', 'ba', 'jim', 'dal', 'ra', 'sin', 'sad', 'ta', 'ayn', 'fa', 'kaf', 'lam', 'mim', 'ha', 'waw' } do
  fam_list[#fam_list + 1] = { id = id, members = FAMILY[id] }
end

local to = {}
for _, cp in ipairs(ORDER) do to[#to + 1] = utf8.char(cp) end

J.write(J.OUT .. 'arabic.json', {
  meta = {
    script = 'Arabic', language = 'ar (Modern Standard Arabic)', direction = 'rtl', version = 1,
    transliteration = 'translit.simple = common English-style romanization (th, kh, sh, dh, gh); translit.din31635 = DIN 31635 scholarly transliteration.',
    forms_source = 'Positional presentation forms derived programmatically from Unicode 16.0 compatibility decompositions (Arabic Presentation Forms-B, U+FE70–U+FEFF).',
    rendering_advice = 'Store and render text with BASE code points; let the font shape it. forms.*.contextual gives a base-letter string with ZERO WIDTH JOINER (U+200D) that renders that positional form in any shaping engine. presentation_cp/char are legacy compatibility characters: fine for display of a lone glyph, never for stored words.',
    non_connectors = { 'ا', 'د', 'ذ', 'ر', 'ز', 'و' },
    teaching_order_rationale = 'Alif, then the ba "tooth" body (ب ت ث ن ي look identical in initial/medial form except for dots), then the six non-connectors (only two forms each), then the remaining families from simple to complex.',
    abjad_order_note = 'alphabet_index is the standard hijāʾī order.',
  },
  teaching_order = to,
  shape_families = fam_list,
  letters = letters,
  extras = extras,
})
print('arabic.json: ' .. #letters .. ' letters, ' .. #extras .. ' extras')
