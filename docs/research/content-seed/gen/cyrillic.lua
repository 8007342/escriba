package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'
local T = require 'translit_ru'

-- upper, lower, name_ru, name_rom, ipa, shape_anchor (Latin look-alike or nil), kind,
-- sound anchor {en, fr, es}, example {ru, en, fr, es}, cursive note
-- kind: true_friend (looks and sounds like a Latin letter), false_friend (looks like a Latin
-- letter but sounds different), new_shape (no Latin look-alike), sign (no sound of its own)
local R = {
 {'А','а','а','a','/a/','A','true_friend',{'A (father)','A','A'},{'арбуз','watermelon','pastèque','sandía'}},
 {'Б','б','бэ','be','/b/',nil,'new_shape',{'B','B','B'},{'банан','banana','banane','plátano'},'Cursive б looks like a 6 / Greek δ.'},
 {'В','в','вэ','ve','/v/','B','false_friend',{'V','V','V (labiodental, not Spanish b)'},{'вода','water','eau','agua'},'Lowercase print в is a small capital B shape.'},
 {'Г','г','гэ','ge','/ɡ/',nil,'new_shape',{'G (go)','G (gare)','G (gato)'},{'гора','mountain','montagne','montaña'},'Cursive г looks like a reversed s / small 2.'},
 {'Д','д','дэ','de','/d/',nil,'new_shape',{'D','D','D'},{'дом','house','maison','casa'},'Cursive lowercase д looks like Latin g (or ∂).'},
 {'Е','е','е','ye','/je/, /e/ after consonants','E','true_friend',{'YE (yes)','IÉ','YE (yema)'},{'ель','fir tree','sapin','abeto'},'Shape matches Latin E, but word-initially and after vowels it is pronounced "ye".'},
 {'Ё','ё','ё','yo','/jo/','Ë','true_friend',{'YO (yonder)','IO','YO'},{'ёж','hedgehog','hérisson','erizo'},'Always stressed. Often printed as е without dots in adult texts; children\'s and learner texts keep the dots.'},
 {'Ж','ж','жэ','zhe','/ʐ/',nil,'new_shape',{'S in "measure"','J (jour)','(no equivalent; approx. Rioplatense y/ll)'},{'жук','beetle','scarabée','escarabajo'}},
 {'З','з','зэ','ze','/z/',nil,'new_shape',{'Z','Z','Z (sonora, approx.)'},{'зонт','umbrella','parapluie','paraguas'},'Looks like the digit 3 — a deliberate contrast with Э.'},
 {'И','и','и','i','/i/',nil,'new_shape',{'EE (see)','I','I'},{'игра','game','jeu','juego'},'Looks like a mirrored N. Cursive и looks like Latin u.'},
 {'Й','й','и краткое','i kratkoye','/j/',nil,'new_shape',{'Y (boy)','Y / IL (paille)','Y (rey)'},{'йогурт','yogurt','yaourt','yogur'}},
 {'К','к','ка','ka','/k/','K','true_friend',{'K','K','K / C'},{'кот','cat (tomcat)','chat','gato'}},
 {'Л','л','эль','el’','/l/ (often dark [ɫ])',nil,'new_shape',{'L','L','L'},{'лампа','lamp','lampe','lámpara'},'Cursive л starts with a small hook from the baseline.'},
 {'М','м','эм','em','/m/','M','true_friend',{'M','M','M'},{'мама','mom','maman','mamá'},'Cursive м, like л, starts with a hook from the baseline.'},
 {'Н','н','эн','en','/n/','H','false_friend',{'N','N','N'},{'нос','nose','nez','nariz'},'Lowercase print н is a small capital H.'},
 {'О','о','о','o','/o/ (unstressed ≈ /a/)','O','true_friend',{'O','O','O'},{'окно','window','fenêtre','ventana'}},
 {'П','п','пэ','pe','/p/',nil,'new_shape',{'P','P','P'},{'папа','dad','papa','papá'},'Looks like Greek π; cursive п looks like Latin n.'},
 {'Р','р','эр','er','/r/ (trill)','P','false_friend',{'R (rolled)','R (roulé)','R / RR'},{'рука','hand / arm','main / bras','mano / brazo'}},
 {'С','с','эс','es','/s/','C','false_friend',{'S','S','S'},{'сок','juice','jus','jugo / zumo'}},
 {'Т','т','тэ','te','/t/','T','true_friend',{'T','T','T'},{'торт','cake','gâteau','pastel / tarta'},'Cursive т looks like Latin m (sometimes written with an overline to distinguish).'},
 {'У','у','у','u','/u/','Y','false_friend',{'OO (food)','OU','U'},{'утка','duck','canard','pato'}},
 {'Ф','ф','эф','ef','/f/',nil,'new_shape',{'F','F','F'},{'флаг','flag','drapeau','bandera'}},
 {'Х','х','ха','kha','/x/','X','false_friend',{'CH (loch)','R (approx., gorge)','J (jamón)'},{'хлеб','bread','pain','pan'}},
 {'Ц','ц','цэ','tse','/t͡s/',nil,'new_shape',{'TS (cats)','TS','TS'},{'цирк','circus','cirque','circo'}},
 {'Ч','ч','че','che','/t͡ɕ/',nil,'new_shape',{'CH (cheese)','TCH','CH'},{'чай','tea','thé','té'},'Looks like a digit 4.'},
 {'Ш','ш','ша','sha','/ʂ/',nil,'new_shape',{'SH','CH (chat)','SH (approx.)'},{'шапка','hat (winter cap)','bonnet','gorro'},'Cursive ш looks like Latin w (sometimes underlined to distinguish from т).'},
 {'Щ','щ','ща','shcha','/ɕː/',nil,'new_shape',{'long soft SH (fresh sheep)','CH long, doux','SH larga, suave'},{'щука','pike (fish)','brochet','lucio'}},
 {'Ъ','ъ','твёрдый знак','tvyordyy znak','(no sound; separates)',nil,'sign',{'(silent)','(muet)','(mudo)'},{'подъезд','building entrance','entrée d\'immeuble','portal (de un edificio)'},'Never starts a word; the capital form exists but is practically unused.'},
 {'Ы','ы','ы','y','/ɨ/',nil,'new_shape',{'(none; i with tongue pulled back)','(aucun)','(ninguno)'},{'сыр','cheese','fromage','queso'},'Never starts a native word.'},
 {'Ь','ь','мягкий знак','myagkiy znak','(no sound; softens previous consonant)',nil,'sign',{'(silent)','(muet)','(mudo)'},{'соль','salt','sel','sal'},'Never starts a word. Looks like a lowercase b without the ascender: contrast with б and ы.'},
 {'Э','э','э','e','/e/',nil,'new_shape',{'E (bed)','È','E'},{'эхо','echo','écho','eco'},'Mirror of З.'},
 {'Ю','ю','ю','yu','/ju/',nil,'new_shape',{'YOU','IOU','YU'},{'юбка','skirt','jupe','falda'}},
 {'Я','я','я','ya','/ja/','R','false_friend',{'YA (yard)','IA','YA'},{'яблоко','apple','pomme','manzana'},'Looks like a mirrored R.'},
}
assert(#R == 33)

local ORDER = { 'А','О','К','М','Т','Е','В','Н','Р','С','У','Х','Я','П','Г','Л','Д','Б','З','Э','И','Й','Ю','Ё','Ф','Ш','Щ','Ж','Ц','Ч','Ы','Ь','Ъ' }
assert(#ORDER == 33)
local ord = {} for i, c in ipairs(ORDER) do ord[c] = i end

local letters = {}
for i, r in ipairs(R) do
  local e = {
    alphabet_index = i, order = assert(ord[r[1]], r[1]),
    upper = r[1], lower = r[2],
    upper_cp = string.format('U+%04X', utf8.codepoint(r[1])), lower_cp = string.format('U+%04X', utf8.codepoint(r[2])),
    name = { ru = r[3], romanized = r[4] },
    sound_ipa = r[5],
    translit = { bgn_pcgn = T.bgn(r[2]), iso9 = T.iso9(r[2]) },
    latin_shape_anchor = r[6] or J.null,
    kind = r[7],
    false_friend = (r[7] == 'false_friend'),
    sound_anchor = { en = r[8][1], fr = r[8][2], es = r[8][3] },
    example = { ru = r[9][1], bgn_pcgn = T.bgn(r[9][1]), iso9 = T.iso9(r[9][1]), meaning = { en = r[9][2], fr = r[9][3], es = r[9][4] } },
  }
  if r[10] then e.note = r[10] end
  letters[i] = e
end
-- BGN for single letters: show the non-initial value of е/ё too
letters[6].translit.bgn_pcgn = 'ye / e' ; letters[7].translit.bgn_pcgn = 'yë / ë'

J.order { 'meta', 'teaching_order', 'teaching_stages', 'letters', 'alphabet_index', 'order', 'upper', 'lower', 'upper_cp', 'lower_cp',
  'name', 'ru', 'romanized', 'sound_ipa', 'translit', 'bgn_pcgn', 'iso9', 'latin_shape_anchor', 'kind', 'false_friend',
  'sound_anchor', 'en', 'fr', 'es', 'example', 'meaning', 'note', 'stage', 'letters_in_stage' }

J.write(J.OUT .. 'cyrillic_ru.json', {
  meta = {
    script = 'Cyrillic', language = 'ru', direction = 'ltr', version = 1,
    transliteration = 'translit.bgn_pcgn = BGN/PCGN 1947 romanization (learner-friendly; the optional "·" separator is omitted); translit.iso9 = ISO 9:1995 (one-to-one, reversible). Both computed by gen/translit_ru.lua from the Cyrillic spelling.',
    spelling = 'Words are given without stress marks (normal Russian spelling); ё is written with its dots.',
    cursive_vs_print = 'Russian schools teach joined cursive (пропись) from first grade and adults handwrite in cursive. Several cursive lowercase letters resemble DIFFERENT Latin letters: т≈m, и≈u, п≈n, д≈g, г≈s (reversed), ш≈w, б≈δ/6; л, м and я start with a small hook at the baseline. Recommendation: teach print first for recognition, then a separate cursive stage; per-letter `note` mentions the main cursive traps.',
    kinds = 'true_friend = same shape and similar sound as a Latin letter; false_friend = Latin look-alike with a different sound (false_friend:true); new_shape = no Latin look-alike; sign = ъ ь, no sound of their own.',
  },
  teaching_order = ORDER,
  teaching_stages = {
    { stage = 'true friends', letters_in_stage = { 'А', 'О', 'К', 'М', 'Т', 'Е' } },
    { stage = 'false friends', letters_in_stage = { 'В', 'Н', 'Р', 'С', 'У', 'Х', 'Я' } },
    { stage = 'new shapes (simple)', letters_in_stage = { 'П', 'Г', 'Л', 'Д', 'Б', 'З', 'Э', 'И', 'Й' } },
    { stage = 'iotated vowels', letters_in_stage = { 'Ю', 'Ё' } },
    { stage = 'new shapes (complex)', letters_in_stage = { 'Ф', 'Ш', 'Щ', 'Ж', 'Ц', 'Ч', 'Ы' } },
    { stage = 'signs', letters_in_stage = { 'Ь', 'Ъ' } },
  },
  letters = letters,
})
for _, l in ipairs(letters) do io.write(l.upper, ' ', l.translit.bgn_pcgn, ' ', l.example.ru, '=', l.example.bgn_pcgn, '/', l.example.iso9, '  ') end
print()
