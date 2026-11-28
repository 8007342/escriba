package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'

-- lower, upper, names {en, fr, es}, examples en/fr/es as {word, english meaning, position}
-- position: "start" (word starts with the letter) or "contains"
local B = {
 {'a','A',{'a','a','a'},{'apple','apple'},{'arbre','tree'},{'agua','water'}},
 {'b','B',{'bee','bé','be'},{'ball','ball'},{'bateau','boat'},{'barco','boat'}},
 {'c','C',{'cee','cé','ce'},{'cat','cat'},{'canard','duck'},{'casa','house'}},
 {'d','D',{'dee','dé','de'},{'dog','dog'},{'dauphin','dolphin'},{'dedo','finger'}},
 {'e','E',{'e','e','e'},{'egg','egg'},{'escargot','snail'},{'estrella','star'}},
 {'f','F',{'ef','effe','efe'},{'fish','fish'},{'fleur','flower'},{'flor','flower'}},
 {'g','G',{'gee','gé','ge'},{'goat','goat'},{'gâteau','cake'},{'gato','cat'}},
 {'h','H',{'aitch','ache','hache'},{'house','house'},{'hibou','owl'},{'helado','ice cream'}},
 {'i','I',{'i','i','i'},{'ink','ink'},{'insecte','insect'},{'isla','island'}},
 {'j','J',{'jay','ji','jota'},{'jam','jam'},{'jardin','garden'},{'jugo','juice'}},
 {'k','K',{'kay','ka','ka'},{'kite','kite'},{'kangourou','kangaroo'},{'koala','koala'}},
 {'l','L',{'el','elle','ele'},{'lion','lion'},{'lune','moon'},{'luna','moon'}},
 {'m','M',{'em','emme','eme'},{'moon','moon'},{'main','hand'},{'mano','hand'}},
 {'n','N',{'en','enne','ene'},{'nose','nose'},{'nez','nose'},{'nariz','nose'}},
 {'o','O',{'o','o','o'},{'orange','orange'},{'oiseau','bird'},{'oso','bear'}},
 {'p','P',{'pee','pé','pe'},{'pig','pig'},{'pomme','apple'},{'perro','dog'}},
 {'q','Q',{'cue','qu (ku)','cu'},{'queen','queen'},{'quatre','four'},{'queso','cheese'}},
 {'r','R',{'ar','erre','erre'},{'rain','rain'},{'robe','dress'},{'rosa','rose'}},
 {'s','S',{'ess','esse','ese'},{'sun','sun'},{'soleil','sun'},{'sol','sun'}},
 {'t','T',{'tee','té','te'},{'tree','tree'},{'table','table'},{'tomate','tomato'}},
 {'u','U',{'u','u','u'},{'umbrella','umbrella'},{'uniforme','uniform'},{'uva','grape'}},
 {'v','V',{'vee','vé','uve'},{'violin','violin'},{'vache','cow'},{'vaca','cow'}},
 {'w','W',{'double-u','double vé','uve doble'},{'water','water'},{'wagon','railway carriage'},{'kiwi','kiwi','contains'}},
 {'x','X',{'ex','ixe','equis'},{'fox','fox','contains'},{'taxi','taxi','contains'},{'taxi','taxi','contains'}},
 {'y','Y',{'wye','i grec','ye (i griega)'},{'yellow','yellow'},{'yaourt','yogurt'},{'yogur','yogurt'}},
 {'z','Z',{'zee (US) / zed (UK)','zède','zeta'},{'zebra','zebra'},{'zèbre','zebra'},{'zapato','shoe'}},
}
assert(#B == 26)

-- extended: lower, upper, langs, names {en, fr, es}, example {lang, word, english}
local X = {
 {'à','À',{'fr'},{'a grave','a accent grave',J.null},{{'fr','là','there'}}},
 {'â','Â',{'fr'},{'a circumflex','a accent circonflexe',J.null},{{'fr','gâteau','cake'}}},
 {'á','Á',{'es'},{'a acute',J.null,'a con tilde'},{{'es','árbol','tree'}}},
 {'æ','Æ',{'fr'},{'ash (a-e ligature)','e dans l\'a',J.null},{{'fr','ex æquo','tied (equal rank)'}},'Rare in French (Latin loanwords only).'},
 {'ç','Ç',{'fr'},{'c cedilla','c cédille',J.null},{{'fr','garçon','boy'}}},
 {'é','É',{'fr','es'},{'e acute','e accent aigu','e con tilde'},{{'fr','école','school'},{'es','café','coffee'}}},
 {'è','È',{'fr'},{'e grave','e accent grave',J.null},{{'fr','mère','mother'}}},
 {'ê','Ê',{'fr'},{'e circumflex','e accent circonflexe',J.null},{{'fr','forêt','forest'}}},
 {'ë','Ë',{'fr'},{'e diaeresis','e tréma',J.null},{{'fr','Noël','Christmas'}}},
 {'í','Í',{'es'},{'i acute',J.null,'i con tilde'},{{'es','país','country'}}},
 {'î','Î',{'fr'},{'i circumflex','i accent circonflexe',J.null},{{'fr','île','island'}}},
 {'ï','Ï',{'fr'},{'i diaeresis','i tréma',J.null},{{'fr','maïs','corn (maize)'}}},
 {'ñ','Ñ',{'es'},{'n tilde (enye)',J.null,'eñe'},{{'es','niño','child (boy)'}},'A separate letter of the Spanish alphabet (sorted after n).'},
 {'ó','Ó',{'es'},{'o acute',J.null,'o con tilde'},{{'es','corazón','heart'}}},
 {'ô','Ô',{'fr'},{'o circumflex','o accent circonflexe',J.null},{{'fr','hôpital','hospital'}}},
 {'œ','Œ',{'fr'},{'o-e ligature','e dans l\'o',J.null},{{'fr','cœur','heart'}}},
 {'ú','Ú',{'es'},{'u acute',J.null,'u con tilde'},{{'es','música','music'}}},
 {'ù','Ù',{'fr'},{'u grave','u accent grave',J.null},{{'fr','où','where'}},'Only in the word "où".'},
 {'û','Û',{'fr'},{'u circumflex','u accent circonflexe',J.null},{{'fr','flûte','flute'}}},
 {'ü','Ü',{'es','fr'},{'u diaeresis','u tréma','u con diéresis'},{{'es','pingüino','penguin'},{'fr','aigüe','sharp (fem., 1990 spelling)'}},'Common in Spanish (güe, güi); rare in French.'},
 {'ÿ','Ÿ',{'fr'},{'y diaeresis','i grec tréma',J.null},{{'fr','L\'Haÿ-les-Roses','(place name)'}},'Practically only in proper names; low priority.'},
}

local function cp(s) local t = {} for _, c in utf8.codes(s) do t[#t + 1] = string.format('U+%04X', c) end return table.concat(t, ' ') end

local letters = {}
for i, r in ipairs(B) do
  local function ex(t) return { word = t[1], meaning_en = t[2], position = t[3] or 'start' } end
  letters[i] = { order = i, lower = r[1], upper = r[2], lower_cp = cp(r[1]), upper_cp = cp(r[2]), extended = false,
    name = { en = r[3][1], fr = r[3][2], es = r[3][3] },
    example = { en = ex(r[4]), fr = ex(r[5]), es = ex(r[6]) } }
end
letters[8].note = 'Silent in French and Spanish (hibou, helado).'
letters[11].note = 'K and W occur almost only in loanwords in French and Spanish.'
letters[23].note = letters[11].note
letters[10].note = 'Sound differs a lot: English /dʒ/, French /ʒ/, Spanish /x/.'
for i, r in ipairs(X) do
  local ex = {}
  for _, e in ipairs(r[5]) do ex[e[1]] = { word = e[2], meaning_en = e[3], position = 'contains' } end
  letters[#letters + 1] = { order = 26 + i, lower = r[1], upper = r[2], lower_cp = cp(r[1]), upper_cp = cp(r[2]), extended = true,
    languages = r[3], name = { en = r[4][1], fr = r[4][2], es = r[4][3] }, example = ex, note = r[6] }
end

J.order { 'meta', 'letters', 'order', 'lower', 'upper', 'lower_cp', 'upper_cp', 'extended', 'languages', 'name', 'en', 'fr', 'es',
  'example', 'word', 'meaning_en', 'position', 'note', 'child_formation_order', 'families', 'id', 'label', 'members', 'source', 'alternatives' }

J.write(J.OUT .. 'latin.json', {
  meta = { script = 'Latin', languages = { 'en', 'fr', 'es' }, version = 1,
    notes = 'Base 26 letters plus French/Spanish accented letters and ligatures as extended:true entries. Accented letters are precomposed (NFC) code points. Spanish digraphs ch, ll, rr are no longer separate letters (RAE 2010) and are not listed. Examples: position "start" = word begins with the letter, "contains" = letter appears prominently. meaning_en is the English gloss.' },
  letters = letters,
  child_formation_order = {
    source = 'Lowercase "letter families" grouped by their starting movement, as used widely in UK primary handwriting teaching (e.g. Twinkl, Letter-join and similar schemes; the family nicknames are folk-pedagogy, membership varies slightly between schemes). Not a single authoritative standard.',
    families = {
      { id = 'curly_caterpillar', label = 'anticlockwise "c" start', members = { 'c', 'a', 'd', 'g', 'o', 'q', 'e', 's', 'f' } },
      { id = 'long_ladder', label = 'straight down', members = { 'l', 'i', 't', 'u', 'j', 'y' } },
      { id = 'one_armed_robot', label = 'down, back up and over', members = { 'r', 'n', 'm', 'h', 'b', 'p', 'k' } },
      { id = 'zigzag', label = 'diagonal strokes', members = { 'v', 'w', 'x', 'z' } },
    },
    alternatives = {
      { id = 'hwt_lowercase', source = 'Handwriting Without Tears (Learning Without Tears) lowercase teaching order, as commonly cited', members = { 'c','o','s','v','w','t','a','d','g','u','i','e','l','k','y','j','p','r','n','m','h','b','f','q','x','z' }, verify = true },
    },
  },
})
print('latin.json: ' .. #letters .. ' entries')
