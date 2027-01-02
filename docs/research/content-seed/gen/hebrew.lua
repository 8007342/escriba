-- Generates hebrew.json. Code points are checked against Unicode 16.0 names.
package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'
local UCD = require 'ucd'

-- cp, unicode-name, name_he, name_rom, translit (Academy 2006 simplified), scholarly (SBL academic consonant),
-- ipa (modern Israeli), anchor {en, fr, es, match}, example {plain, vocalized, translit, en, fr, es},
-- cursive {note, verify?}, note
local L = {
 {0x05D0,'ALEF','אָלֶף','alef',"' (often omitted)",'ʾ','silent / [ʔ]',{'(silent vowel carrier)','(muet, porte la voyelle)','(muda, lleva la vocal)','none'},
   {'אבא','אַבָּא','aba','dad','papa','papá'},{'like a rounded "IC" or a curly κ'},'Silent in modern speech; carries a vowel sign.'},
 {0x05D1,'BET','בֵּית','bet','b / v','b / ḇ','[b] with dagesh, [v] without',{'B / V','B / V','B / V','exact'},
   {'בית','בַּיִת','bayit','house','maison','casa'},{'rounded backward-c with a flat foot (ɔ on a base)',true},nil},
 {0x05D2,'GIMEL','גִּימֶל','gimel','g','g','[g]',{'G (go)','G (gare)','G (gato)','exact'},
   {'גמל','גָּמָל','gamal','camel','chameau','camello'},{'small hooked stroke like a backward c with a tail below',true},nil},
 {0x05D3,'DALET','דָּלֶת','dalet','d','d','[d]',{'D','D','D','exact'},
   {'דג','דָּג','dag','fish','poisson','pez'},{'a backward-3-like hook; top stroke curls left',true},nil},
 {0x05D4,'HE','הֵא','he','h','h','[h] (often silent at word end)',{'H (hat)','H (aspiré)','J suave','approx'},
   {'הר','הַר','har','mountain','montagne','montaña'},{'rounded arch with a separate short stroke on the left, like "จ"/"ก" without closing',true},'Word-final ה is usually silent (a vowel letter).'},
 {0x05D5,'VAV','וָו','vav','v (o / u as vowel letter)','w','[v]; וֹ [o], וּ [u]',{'V','V','V (labiodental, approx.)','approx'},
   {'ורד','וֶרֶד','vered','rose','rose','rosa'},{'a short vertical stroke, like "ı"'},'Also a vowel letter: וֹ = o, וּ = u.'},
 {0x05D6,'ZAYIN','זַיִן','zayin','z','z','[z]',{'Z','Z','Z (sonora, approx.)','exact'},
   {'זאב','זְאֵב','ze\'ev','wolf','loup','lobo'},{'like a "5" without its top bar / a small "ʒ"',true},nil},
 {0x05D7,'HET','חֵית','het','h (also kh / ẖ)','ḥ','[χ] (like כ without dagesh)',{'KH (Scottish loch)','R (gorge, approx.)','J (jamón)','approx'},
   {'חלב','חָלָב','halav','milk','lait','leche'},{'a single rounded arch, like "n" mirrored ("ภ")',true},'Modern Israeli: same sound as כ (khaf).'},
 {0x05D8,'TET','טֵית','tet','t','ṭ','[t]',{'T','T','T','exact'},
   {'טלפון','טֶלֶפוֹן','telefon','telephone','téléphone','teléfono'},{'like a "6" or "G" opening upward',true},'Same sound as ת in modern Hebrew.'},
 {0x05D9,'YOD','יוֹד','yod','y','y','[j]',{'Y (yes)','Y / I (yeux)','Y (yo)','exact'},
   {'יד','יָד','yad','hand','main','mano'},{'a small comma-like stroke above the midline'},'The smallest letter; hangs from the top line.'},
 {0x05DB,'KAF','כַּף','kaf','k / kh','k / ḵ','[k] with dagesh, [χ] without',{'K / KH','K / R (approx.)','K / J','approx'},
   {'כלב','כֶּלֶב','kelev','dog','chien','perro'},{'a backward c ("ɔ")'},nil},
 {0x05DC,'LAMED','לָמֶד','lamed','l','l','[l]',{'L','L','L','exact'},
   {'לב','לֵב','lev','heart','cœur','corazón'},{'a loop that rises above the top line, like a script "ℓ" turned',true},'The only letter that rises above the top line.'},
 {0x05DE,'MEM','מֵם','mem','m','m','[m]',{'M','M','M','exact'},
   {'מים','מַיִם','mayim','water','eau','agua'},{'a curly "N"-like shape',true},nil},
 {0x05E0,'NUN','נוּן','nun','n','n','[n]',{'N','N','N','exact'},
   {'נר','נֵר','ner','candle','bougie','vela'},{'a short reversed-"J"-like stroke',true},nil},
 {0x05E1,'SAMEKH','סָמֶךְ','samekh','s','s','[s]',{'S','S','S','exact'},
   {'ספר','סֵפֶר','sefer','book','livre','libro'},{'a closed circle, like "o"'},nil},
 {0x05E2,'AYIN','עַיִן','ayin',"' (often omitted)",'ʿ','silent / [ʔ] (pharyngeal [ʕ] for some speakers)',{'(silent vowel carrier)','(muet)','(muda)','none'},
   {'עין','עַיִן','ayin','eye','œil','ojo'},{'like a "y" or "ɤ" with the tail dipping below the line',true},nil},
 {0x05E4,'PE','פֵּא','pe','p / f','p / p̄','[p] with dagesh, [f] without',{'P / F','P / F','P / F','exact'},
   {'פרח','פֶּרַח','perah','flower','fleur','flor'},{'a backward c with an inner curl, like a mirrored "∂"/"6"',true},nil},
 {0x05E6,'TSADI','צָדִי','tsadi','ts','ṣ','[t͡s]',{'TS (cats)','TS (tsé-tsé)','TS (aprox.)','approx'},
   {'צב','צָב','tsav','turtle','tortue','tortuga'},{'like a "3"'},'Also spelled tsadik / tzadi.'},
 {0x05E7,'QOF','קוֹף','qof','k','q','[k]',{'K','K / Q','K / QU','exact'},
   {'קוף','קוֹף','kof','monkey','singe','mono'},{'like a mirrored "P" whose stem drops below the line',true},'Same sound as כּ in modern Hebrew; the letter name and the word "monkey" are spelled the same.'},
 {0x05E8,'RESH','רֵישׁ','resh','r','r','[ʁ] (uvular, like French r)',{'R (approx.)','R (Paris)','R (aprox.; no vibrante)','approx'},
   {'ראש','רֹאשׁ','rosh','head','tête','cabeza'},{'a larger backward c ("ɔ") without a foot',true},'French uvular r is the best anchor.'},
 {0x05E9,'SHIN','שִׁין','shin','sh / s','š / ś','[ʃ] with right dot (שׁ), [s] with left dot (שׂ)',{'SH / S','CH / S','SH / S','approx'},
   {'שמש','שֶׁמֶשׁ','shemesh','sun','soleil','sol'},{'a rounded "e"/"C"-like shape with an inner stroke',true},nil},
 {0x05EA,'TAV','תָּו','tav','t','t / ṯ','[t]',{'T','T','T','exact'},
   {'תפוח','תַּפּוּחַ','tapuah','apple','pomme','manzana'},{'like a rounded "ภ" with a small loop at the bottom left',true},nil},
}

-- final forms: cp, unicode-name, base cp, name_he, example
local F = {
 {0x05DA,'FINAL KAF',0x05DB,'כַּף סוֹפִית','kaf sofit',{'מלך','מֶלֶךְ','melekh','king','roi','rey'},{'a long straight stroke descending below the line'}},
 {0x05DD,'FINAL MEM',0x05DE,'מֵם סוֹפִית','mem sofit',{'ים','יָם','yam','sea','mer','mar'},{'a closed loop, like "o" with a small tail',true}},
 {0x05DF,'FINAL NUN',0x05E0,'נוּן סוֹפִית','nun sofit',{'גן','גַּן','gan','garden','jardin','jardín'},{'a straight vertical stroke descending below the line'}},
 {0x05E3,'FINAL PE',0x05E4,'פֵּא סוֹפִית','pe sofit (fe sofit)',{'כסף','כֶּסֶף','kesef','money / silver','argent','dinero / plata'},{'a hooked descender, like a mirrored "ʄ"',true}},
 {0x05E5,'FINAL TSADI',0x05E6,'צָדִי סוֹפִית','tsadi sofit',{'עץ','עֵץ','ets','tree','arbre','árbol'},{'like a "3" with a long tail descending below the line (ʒ)'}},
}

local ORDER = { 'ו','י','ז','ר','ד','ב','כ','ך','נ','ן','ג','ה','ח','ת','א','ל','מ','ם','ס','פ','ף','צ','ץ','ק','ט','ע','ש' }
local ord = {} for i, c in ipairs(ORDER) do ord[c] = i end
assert(#ORDER == 27)

-- dagesh / dot variants that change sound in modern Hebrew
local VAR = {
  [0x05D1] = { { cps = { 0x05D1, 0x05BC }, translit = 'b', ipa = '[b]', label = 'bet (with dagesh)' }, { cps = { 0x05D1 }, translit = 'v', ipa = '[v]', label = 'vet (no dagesh)' } },
  [0x05DB] = { { cps = { 0x05DB, 0x05BC }, translit = 'k', ipa = '[k]', label = 'kaf (with dagesh)' }, { cps = { 0x05DB }, translit = 'kh', ipa = '[χ]', label = 'khaf (no dagesh)' } },
  [0x05E4] = { { cps = { 0x05E4, 0x05BC }, translit = 'p', ipa = '[p]', label = 'pe (with dagesh)' }, { cps = { 0x05E4 }, translit = 'f', ipa = '[f]', label = 'fe (no dagesh)' } },
  [0x05E9] = { { cps = { 0x05E9, 0x05C1 }, translit = 'sh', ipa = '[ʃ]', label = 'shin (dot top right)' }, { cps = { 0x05E9, 0x05C2 }, translit = 's', ipa = '[s]', label = 'sin (dot top left)' } },
  [0x05D5] = { { cps = { 0x05D5, 0x05B9 }, translit = 'o', ipa = '[o]', label = 'holam male' }, { cps = { 0x05D5, 0x05BC }, translit = 'u', ipa = '[u]', label = 'shuruk' } },
}

local CONF = {
  { 'ב', 'כ', 'פ', why = 'ב has a foot that sticks out to the right; כ is rounded with no protruding foot; פ has an inner curl.' },
  { 'ד', 'ר', 'ך', why = 'ד has a sharp corner with a small overhang; ר is rounded; ך descends below the line.' },
  { 'ה', 'ח', 'ת', why = 'ה has a gap at the top left; ח is closed at the top; ת has a foot on the left leg.' },
  { 'ו', 'ז', 'ן', why = 'ז has a head that overhangs both sides; ן descends below the line; ו stays on the line.' },
  { 'ס', 'ם', why = 'ס is round; ם is square-cornered (and only word-final).' },
  { 'ג', 'נ', why = 'ג has a separate foot to the left; נ has a base stroke to the left.' },
  { 'ע', 'צ', why = 'Both have two arms; ע is V-like with a slanted tail, צ has a flat base.' },
  { 'י', 'ו', why = 'י is short (half height); ו is full height.' },
  { 'ט', 'מ', why = 'Similar width; ט opens at the top, מ has an opening at the bottom left.' },
}

local function anchor(a) return { en = a[1], fr = a[2], es = a[3], match = a[4] } end
local function ex(e) return { he = e[1], vocalized = e[2], translit = e[3], meaning = { en = e[4], fr = e[5], es = e[6] } } end
local function cur(c) local t = { note = c[1] } if c[2] then t.verify = true end return t end

local final_of = {}
for _, f in ipairs(F) do final_of[f[3]] = f end

local letters = {}
for i, r in ipairs(L) do
  local cp = r[1]
  UCD.check(cp, 'HEBREW LETTER ' .. r[2])
  local ch = utf8.char(cp)
  assert(r[9][1]:find(ch, 1, true) or (cp == 0x05DE and false), 'example lacks letter ' .. r[4])
  local e = {
    alphabet_index = i, order = ord[ch], char = ch, cp = UCD.U(cp), unicode_name = UCD.name(cp),
    name = { he = r[3], romanized = r[4] },
    translit = { academy_2006 = r[5], scholarly = r[6] }, sound_ipa = r[7],
    latin_anchor = anchor(r[8]), cursive = cur(r[10]), example = ex(r[9]),
  }
  if r[11] then e.note = r[11] end
  if final_of[cp] then e.has_final_form = utf8.char(final_of[cp][1]) end
  if VAR[cp] then
    e.variants = {}
    for _, v in ipairs(VAR[cp]) do
      for _, c in ipairs(v.cps) do UCD.name(c) end
      e.variants[#e.variants + 1] = { char = UCD.str(v.cps), seq = UCD.seq(v.cps), label = v.label, translit = v.translit, sound_ipa = v.ipa }
    end
  end
  letters[#letters + 1] = e
end

local finals = {}
for _, f in ipairs(F) do
  UCD.check(f[1], 'HEBREW LETTER ' .. f[2])
  local ch = utf8.char(f[1])
  assert(f[6][1]:sub(-#ch) == ch, 'final example must end in ' .. ch)
  finals[#finals + 1] = {
    order = ord[ch], char = ch, cp = UCD.U(f[1]), unicode_name = UCD.name(f[1]), extended = true,
    final_form_of = utf8.char(f[3]), name = { he = f[4], romanized = f[5] },
    cursive = cur(f[7]), example = ex(f[6]),
    note = 'Used only at the end of a word; same sound as ' .. utf8.char(f[3]) .. '.',
  }
end

-- niqqud: cp, unicode name suffix, name_he, romanized, sound, example {word, translit, en, fr, es}, note
local NQ = {
 {0x05B7,'PATAH','פַּתָח','patah','[a]',{'בַּת','bat','daughter','fille (de ses parents)','hija'}},
 {0x05B8,'QAMATS','קָמָץ','qamats','[a] (qamats qatan: [o])',{'יָד','yad','hand','main','mano'}},
 {0x05B5,'TSERE','צֵירֵה','tsere','[e]',{'לֵב','lev','heart','cœur','corazón'}},
 {0x05B6,'SEGOL','סֶגּוֹל','segol','[e]',{'כֶּלֶב','kelev','dog','chien','perro'}},
 {0x05B4,'HIRIQ','חִירִיק','hiriq','[i]',{'אִמָּא','ima','mom','maman','mamá'}},
 {0x05B9,'HOLAM','חוֹלָם','holam','[o]',{'רֹאשׁ','rosh','head','tête','cabeza'},'With ו it is holam male (וֹ), as in שָׁלוֹם shalom.'},
 {0x05BB,'QUBUTS','קֻבּוּץ','qubuts','[u]',{'סֻכָּר','sukar','sugar','sucre','azúcar'}},
 {0x05BC,'DAGESH OR MAPIQ','שׁוּרוּק','shuruk (dagesh in vav)','[u]',{'סוּס','sus','horse','cheval','caballo'},'The same mark inside other letters is dagesh (בּ כּ פּ change sound).'},
 {0x05B0,'SHEVA','שְׁוָא','sheva','[e] or silent',{'זְאֵב','ze\'ev','wolf','loup','lobo'}},
 {0x05B2,'HATAF PATAH','חֲטַף פַּתָח','hataf patah','[a]',{'חֲתוּל','hatul','cat','chat','gato'}},
 {0x05B1,'HATAF SEGOL','חֲטַף סֶגּוֹל','hataf segol','[e]',{'אֱמֶת','emet','truth','vérité','verdad'}},
 {0x05B3,'HATAF QAMATS','חֲטַף קָמָץ','hataf qamats','[o]',{'צָהֳרַיִם','tsohorayim','noon','midi','mediodía'},nil,true},
 {0x05C1,'SHIN DOT','שִׁין יְמָנִית','shin dot','makes ש = [ʃ]',{'שָׁלוֹם','shalom','peace / hello','paix / bonjour','paz / hola'}},
 {0x05C2,'SIN DOT','שִׂין שְׂמָאלִית','sin dot','makes ש = [s]',{'שָׂמֵחַ','sameah','happy','heureux','feliz'}},
}
local niqqud = {}
for i, n in ipairs(NQ) do
  UCD.check(n[1], 'HEBREW POINT ' .. n[2])
  assert(n[6][1]:find(utf8.char(n[1]), 1, true), 'niqqud example lacks mark: ' .. n[4])
  local e = { order = i, mark = utf8.char(n[1]), cp = UCD.U(n[1]), unicode_name = UCD.name(n[1]),
    display = utf8.char(({[0x05C1]=0x05E9,[0x05C2]=0x05E9,[0x05BC]=0x05D5})[n[1]] or 0x05D0) .. utf8.char(n[1]), name = { he = n[3], romanized = n[4] }, sound_ipa = n[5],
    example = { he = n[6][1], translit = n[6][2], meaning = { en = n[6][3], fr = n[6][4], es = n[6][5] } } }
  if n[7] then e.note = n[7] end
  if n[8] then e.verify = true end
  niqqud[#niqqud + 1] = e
end

local groups = {}
for _, g in ipairs(CONF) do
  local m = {} for _, c in ipairs(g) do m[#m + 1] = c end
  groups[#groups + 1] = { letters = m, tip = g.why }
end

J.order { 'meta', 'id', 'alphabet_index', 'order', 'extended', 'char', 'mark', 'display', 'cp', 'seq', 'unicode_name', 'final_form_of', 'has_final_form',
  'name', 'he', 'romanized', 'label', 'translit', 'academy_2006', 'scholarly', 'sound_ipa', 'latin_anchor', 'en', 'fr', 'es', 'match',
  'variants', 'cursive', 'example', 'vocalized', 'meaning', 'note', 'verify', 'letters', 'tip',
  'teaching_order', 'confusable_groups', 'final_forms', 'niqqud' }

J.write(J.OUT .. 'hebrew.json', {
  meta = {
    script = 'Hebrew', language = 'he (Modern Israeli Hebrew)', direction = 'rtl', version = 1,
    rtl_note = 'Written and read right to left; letters do not join in block print. Store text in logical order; numbers inside Hebrew text still run left to right. Letters hang from an imaginary top line (only ל rises above it; ך ן ף ץ ק descend below).',
    script_type = 'abjad: 22 consonant letters; vowels are optional niqqud marks (used in children\'s books and learner material). Teach block print first; everyday handwriting uses the cursive (script) form.',
    transliteration = 'translit.academy_2006 = Academy of the Hebrew Language simplified (general-purpose) rules, 2006, as used for modern pronunciation; translit.scholarly = SBL academic consonant transliteration. Example translits follow modern Israeli pronunciation in the simplified system (ח and כ = h/kh, צ = ts).',
    sound_note = 'Sounds are modern Israeli: ב/ו and ט/ת and כּ/ק and ח/כ and ס/שׂ pairs are homophones today.',
    cursive_note = 'cursive.note is a brief shape cue for the later cursive stage; entries with cursive.verify = true need checking against a cursive model chart before artwork is drawn.',
    teaching_order_rationale = 'Block print, simple strokes first (ו י ז), then the rounded hook family (ר ד ב כ נ ג) with each final form right after its base letter, then the box/arch family (ה ח ת), then the remaining shapes, most complex last (ט ע ש).',
    counts = { letters = 22, final_forms = 5, niqqud = #NQ },
  },
  teaching_order = ORDER,
  confusable_groups = groups,
  letters = letters,
  final_forms = finals,
  niqqud = niqqud,
})
print('hebrew.json: ' .. #letters .. ' letters, ' .. #finals .. ' finals, ' .. #niqqud .. ' niqqud')
