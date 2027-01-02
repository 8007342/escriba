package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'
local T = require 'translit_ru'
local DIR = (arg[0]:match('(.*/)') or './')

local function trim(s) return (s:gsub('^%s+', ''):gsub('%s+$', '')) end
local function split(line) local t = {} for f in (line .. ' | '):gmatch('(.-) | ') do t[#t + 1] = trim(f) end return t end

-- Letter-count hints (number of characters a learner writes, spaces excluded).
local function count(s, pred)
  local n = 0 for _, c in utf8.codes(s) do if pred(c) then n = n + 1 end end return n
end
local L = {
  ru = function(s) return count(s, function(c) return c >= 0x0400 and c <= 0x04FF end) end,
  -- Arabic: letters only (U+0621–U+064A), harakat/shadda excluded
  ar = function(s) return count(s, function(c) return c >= 0x0621 and c <= 0x064A and c ~= 0x0640 end) end,
  zh = function(s) return count(s, function(c) return c >= 0x3400 end) end,
  -- Japanese: kana in the kana spelling (small kana and ー count as written characters)
  ja = function(s) return count(s, function(c) return c >= 0x3041 and c <= 0x30FF end) end,
  -- Hebrew: letters only (U+05D0–U+05EA), niqqud excluded
  he = function(s) return count(s, function(c) return c >= 0x05D0 and c <= 0x05EA end) end,
  -- Hindi: aksharas ≈ independent vowels + consonants not followed by virama (conjuncts count once)
  hi = function(s)
    local cps = {} for _, c in utf8.codes(s) do cps[#cps + 1] = c end
    local n = 0
    for i, c in ipairs(cps) do
      local cons = (c >= 0x0915 and c <= 0x0939) or (c >= 0x0958 and c <= 0x095F)
      local vow = c >= 0x0904 and c <= 0x0914
      if vow then n = n + 1
      elseif cons then
        local nx = cps[i + 1]; if nx == 0x093C then nx = cps[i + 2] end
        if nx ~= 0x094D then n = n + 1 end
      end
    end
    return n
  end,
}

local domains, cur = {}, nil
for line in io.lines(DIR .. 'domains.txt') do
  if line:match('^#') or line:match('^%s*$') then
  elseif line:match('^@') then
    local f = split(line:sub(2))
    cur = { id = f[1], kind = f[2], name = { en = f[3], fr = f[4], es = f[5] }, words = {} }
    domains[#domains + 1] = cur
  else
    local f = split(line)
    assert(#f == 16, 'bad field count ' .. #f .. ': ' .. line)
    local w = {
      en = f[1], fr = f[2], es = f[3],
      ru = { text = f[4], translit = T.bgn(f[4]) },
      ar = { text = f[5], translit = f[6] },
      ['zh-Hans'] = { text = f[7], pinyin = f[9] },
      ['zh-Hant'] = { text = f[8], pinyin = f[9] },
      ja = { text = f[10], kana = f[11], romaji = f[12] },
      he = { text = f[13], translit = f[14] },
      hi = { text = f[15], romanized = f[16] },
    }
    w.letters = { ru = L.ru(f[4]), ar = L.ar(f[5]), ['zh-Hans'] = L.zh(f[7]), ['zh-Hant'] = L.zh(f[8]),
      ja_kana = L.ja(f[11]), he = L.he(f[13]), hi = L.hi(f[15]) }
    if f[7]:len() ~= f[8]:len() or f[7] ~= f[8] then w['zh-Hant'].differs = true end
    w.id = cur.id .. '.' .. f[1]:gsub('%s*%(.-%)', ''):gsub('^to ', ''):gsub('[^%w]+', '_'):lower()
    cur.words[#cur.words + 1] = w
  end
end
for _, d in ipairs(domains) do assert(#d.words == 10 or d.id == 'world', d.id .. ' has ' .. #d.words) end

-- Korean spellings (gen/domains_ko.txt): ko = {text, romanized}; letters.ko
-- counts syllable blocks (each block is written in one square cell).
do
  local ko = {}
  for line in io.lines(DIR .. 'domains_ko.txt') do
    if not line:match('^#') and not line:match('^%s*$') then
      local f = split(line)
      assert(#f == 3, 'bad Korean line: ' .. line)
      assert(not ko[f[1]], 'duplicate Korean id ' .. f[1])
      ko[f[1]] = { text = f[2], romanized = f[3] }
    end
  end
  for _, d in ipairs(domains) do
    for _, w in ipairs(d.words) do
      local k = assert(ko[w.id], 'no Korean spelling for ' .. w.id)
      w.ko = k
      w.letters.ko = utf8.len(k.text)
      ko[w.id] = nil
    end
  end
  assert(next(ko) == nil, 'Korean spelling for unknown word ' .. tostring(next(ko)))
end

-- ---------- short words ----------
local function M(en, fr, es) return { en = en, fr = fr, es = es } end
local RU = {
 {'да',M('yes','oui','sí')},{'нет',M('no','non','no')},{'я',M('I','je','yo')},{'ты',M('you (informal)','tu','tú')},
 {'он',M('he','il','él')},{'мы',M('we','nous','nosotros')},{'вы',M('you (plural/formal)','vous','vosotros / usted')},
 {'ум',M('mind','esprit','mente')},{'ёж',M('hedgehog','hérisson','erizo')},{'дом',M('house','maison','casa')},
 {'кот',M('cat (tomcat)','chat','gato')},{'сок',M('juice','jus','jugo / zumo')},{'сыр',M('cheese','fromage','queso')},
 {'нос',M('nose','nez','nariz')},{'рот',M('mouth','bouche','boca')},{'лес',M('forest','forêt','bosque')},
 {'мир',M('world; peace','monde; paix','mundo; paz')},{'сад',M('garden','jardin','jardín')},{'мяч',M('ball','ballon','pelota')},
 {'чай',M('tea','thé','té')},{'суп',M('soup','soupe','sopa')},{'лук',M('onion','oignon','cebolla')},
 {'сон',M('sleep; dream','sommeil; rêve','sueño')},{'сын',M('son','fils','hijo')},{'дым',M('smoke','fumée','humo')},
 {'лев',M('lion','lion','león')},{'лёд',M('ice','glace (eau gelée)','hielo')},{'мёд',M('honey','miel','miel')},
 {'рис',M('rice','riz','arroz')},{'ухо',M('ear','oreille','oreja')},{'бык',M('bull','taureau','toro')},
 {'жук',M('beetle','scarabée','escarabajo')},{'кит',M('whale','baleine','ballena')},{'мак',M('poppy','coquelicot','amapola')},
 {'мех',M('fur','fourrure','piel (pelaje)')},{'пол',M('floor','sol, plancher','suelo')},{'шар',M('ball, sphere','boule','bola, esfera')},
 {'год',M('year','année','año')},{'час',M('hour','heure','hora')},{'зуб',M('tooth','dent','diente')},
 {'нож',M('knife','couteau','cuchillo')},{'шум',M('noise','bruit','ruido')},
}
local AR = {
 {'أب','أَب','ab',M('father','père','padre')},{'أم','أُمّ','umm',M('mother','mère','madre')},{'أخ','أَخ','akh',M('brother','frère','hermano')},
 {'يد','يَد','yad',M('hand','main','mano')},{'فم','فَم','fam',M('mouth','bouche','boca')},{'دم','دَم','dam',M('blood','sang','sangre')},
 {'من','مَن','man',M('who','qui','quién')},{'في','فِي','fī',M('in','dans','en')},{'لا','لَا','lā',M('no','non','no')},
 {'نعم','نَعَم','naʿam',M('yes','oui','sí')},{'هو','هُوَ','huwa',M('he','il','él')},{'هي','هِيَ','hiya',M('she','elle','ella')},
 {'أنا','أَنَا','anā',M('I','je','yo')},{'باب','بَاب','bāb',M('door','porte','puerta')},{'بيت','بَيْت','bayt',M('house','maison','casa')},
 {'ماء','مَاء','māʾ',M('water','eau','agua')},{'نار','نَار','nār',M('fire','feu','fuego')},{'نور','نُور','nūr',M('light (that shines)','lumière','luz')},
 {'شمس','شَمْس','shams',M('sun','soleil','sol')},{'قمر','قَمَر','qamar',M('moon','lune','luna')},{'بحر','بَحْر','baḥr',M('sea','mer','mar')},
 {'نهر','نَهْر','nahr',M('river','rivière','río')},{'جبل','جَبَل','jabal',M('mountain','montagne','montaña')},{'ورد','وَرْد','ward',M('roses','roses','rosas')},
 {'قلب','قَلْب','qalb',M('heart','cœur','corazón')},{'كلب','كَلْب','kalb',M('dog','chien','perro')},{'قط','قِطّ','qiṭṭ',M('cat','chat','gato')},
 {'دب','دُبّ','dubb',M('bear','ours','oso')},{'أسد','أَسَد','asad',M('lion','lion','león')},{'فيل','فِيل','fīl',M('elephant','éléphant','elefante')},
 {'سمك','سَمَك','samak',M('fish','poisson','pez, pescado')},{'لحم','لَحْم','laḥm',M('meat','viande','carne')},{'خبز','خُبْز','khubz',M('bread','pain','pan')},
 {'رز','رُزّ','ruzz',M('rice','riz','arroz')},{'شاي','شَاي','shāy',M('tea','thé','té')},{'عين','عَيْن','ʿayn',M('eye','œil','ojo')},
 {'أنف','أَنْف','anf',M('nose','nez','nariz')},{'رأس','رَأْس','raʾs',M('head','tête','cabeza')},{'يوم','يَوْم','yawm',M('day','jour','día')},
 {'ليل','لَيْل','layl',M('night','nuit','noche')},{'قلم','قَلَم','qalam',M('pen','stylo','bolígrafo')},{'درس','دَرْس','dars',M('lesson','leçon','lección')},
 {'حب','حُبّ','ḥubb',M('love','amour','amor')},{'زيت','زَيْت','zayt',M('oil','huile','aceite')},{'ملح','مِلْح','milḥ',M('salt','sel','sal')},
}
local ZH = {
 {'你好','你好','nǐ hǎo',M('hello','bonjour','hola')},{'谢谢','謝謝','xièxie',M('thank you','merci','gracias')},
 {'再见','再見','zàijiàn',M('goodbye','au revoir','adiós')},{'妈妈','媽媽','māma',M('mom','maman','mamá')},
 {'爸爸','爸爸','bàba',M('dad','papa','papá')},{'朋友','朋友','péngyou',M('friend','ami','amigo')},
 {'老师','老師','lǎoshī',M('teacher','professeur','profesor')},{'学生','學生','xuésheng',M('student','élève','estudiante')},
 {'中国','中國','Zhōngguó',M('China','Chine','China')},{'中文','中文','Zhōngwén',M('Chinese language','chinois','chino')},
 {'今天','今天','jīntiān',M('today','aujourd\'hui','hoy')},{'明天','明天','míngtiān',M('tomorrow','demain','mañana (día siguiente)')},
 {'水果','水果','shuǐguǒ',M('fruit','fruit','fruta')},{'米饭','米飯','mǐfàn',M('cooked rice','riz cuit','arroz cocido')},
 {'吃饭','吃飯','chīfàn',M('to eat a meal','manger','comer')},{'喝水','喝水','hē shuǐ',M('to drink water','boire de l\'eau','beber agua')},
 {'大家','大家','dàjiā',M('everyone','tout le monde','todos')},{'小心','小心','xiǎoxīn',M('be careful','attention','cuidado')},
 {'火车','火車','huǒchē',M('train','train','tren')},{'飞机','飛機','fēijī',M('airplane','avion','avión')},
 {'电话','電話','diànhuà',M('telephone','téléphone','teléfono')},{'手机','手機','shǒujī',M('mobile phone','portable','móvil')},
 {'东西','東西','dōngxi',M('thing','chose','cosa')},{'天气','天氣','tiānqì',M('weather','temps (météo)','tiempo (clima)')},
 {'下雨','下雨','xiàyǔ',M('to rain','pleuvoir','llover')},{'太阳','太陽','tàiyáng',M('sun','soleil','sol')},
 {'月亮','月亮','yuèliang',M('moon','lune','luna')},{'星星','星星','xīngxing',M('star','étoile','estrella')},
 {'花园','花園','huāyuán',M('garden','jardin','jardín')},{'森林','森林','sēnlín',M('forest','forêt','bosque')},
 {'开心','開心','kāixīn',M('happy','content','contento')},{'生日','生日','shēngrì',M('birthday','anniversaire','cumpleaños')},
 -- Numbers and longer words spelled with the starter characters, so words
 -- grow past two characters as soon as the first ones are known.
 {'十二','十二','shí\'èr',M('twelve','douze','doce')},{'三十','三十','sānshí',M('thirty','trente','treinta')},
 {'大人','大人','dàren',M('adult','adulte','adulto')},
 {'二十一','二十一','èrshíyī',M('twenty-one','vingt et un','veintiuno')},{'三十二','三十二','sānshí\'èr',M('thirty-two','trente-deux','treinta y dos')},
 {'十二月','十二月','shí\'èryuè',M('December','décembre','diciembre')},{'大门口','大門口','dàménkǒu',M('main entrance','entrée principale','entrada principal')},
 {'日本人','日本人','Rìběnrén',M('Japanese person','Japonais(e)','japonés / japonesa')},{'中国人','中國人','Zhōngguórén',M('Chinese person','Chinois(e)','chino / china')},
 {'小学生','小學生','xiǎoxuéshēng',M('primary school pupil','écolier','alumno de primaria')},{'大学生','大學生','dàxuéshēng',M('university student','étudiant','universitario')},
 {'看不见','看不見','kànbujiàn',M('cannot see','ne pas voir','no poder ver')},{'明天见','明天見','míngtiān jiàn',M('see you tomorrow','à demain','hasta mañana')},
 {'大家好','大家好','dàjiā hǎo',M('hello everyone','bonjour à tous','hola a todos')},{'中国文学','中國文學','Zhōngguó wénxué',M('Chinese literature','littérature chinoise','literatura china')},
}
local HE = {
 {'אב','אָב','av',M('father','père','padre')},{'אם','אֵם','em',M('mother','mère','madre')},{'בן','בֵּן','ben',M('son','fils','hijo')},
 {'בת','בַּת','bat',M('daughter','fille (de ses parents)','hija')},{'יד','יָד','yad',M('hand','main','mano')},{'פה','פֶּה','pe',M('mouth','bouche','boca')},
 {'אף','אַף','af',M('nose','nez','nariz')},{'לב','לֵב','lev',M('heart','cœur','corazón')},{'דג','דָּג','dag',M('fish','poisson','pez')},
 {'ים','יָם','yam',M('sea','mer','mar')},{'הר','הַר','har',M('mountain','montagne','montaña')},{'עץ','עֵץ','ets',M('tree','arbre','árbol')},
 {'אור','אוֹר','or',M('light (that shines)','lumière','luz')},{'יום','יוֹם','yom',M('day','jour','día')},{'כן','כֵּן','ken',M('yes','oui','sí')},
 {'לא','לֹא','lo',M('no','non','no')},{'אני','אֲנִי','ani',M('I','je','yo')},{'בית','בַּיִת','bayit',M('house','maison','casa')},
 {'גן','גַּן','gan',M('garden; kindergarten','jardin; maternelle','jardín; jardín de infancia')},{'שיר','שִׁיר','shir',M('song','chanson','canción')},
 {'חם','חַם','cham',M('hot','chaud','caliente')},{'קר','קַר','kar',M('cold','froid','frío')},
}
local HI = {
 {'घर','ghar',M('house','maison','casa')},{'जल','jal',M('water','eau','agua')},{'फल','phal',M('fruit','fruit','fruta')},
 {'कल','kal',M('tomorrow; yesterday','demain; hier','mañana; ayer')},{'दस','das',M('ten','dix','diez')},{'नल','nal',M('tap, faucet','robinet','grifo')},
 {'बस','bas',M('bus; enough','bus; assez','autobús; basta')},{'हम','ham',M('we','nous','nosotros')},{'मन','man',M('mind','esprit','mente')},
 {'धन','dhan',M('wealth','richesse','riqueza')},{'वन','van',M('forest','forêt','bosque')},{'रथ','rath',M('chariot','char (antique)','carro (de guerra)')},
 {'कप','kap',M('cup','tasse','taza')},{'तुम','tum',M('you (familiar)','tu','tú')},{'आम','ām',M('mango','mangue','mango')},
 {'नाक','nāk',M('nose','nez','nariz')},{'कान','kān',M('ear','oreille','oreja')},{'दूध','dūdh',M('milk','lait','leche')},
 {'माँ','māṁ',M('mother','mère','madre')},{'दिन','din',M('day','jour','día')},{'रात','rāt',M('night','nuit','noche')},
 {'पर','par',M('but; on; feather','mais; sur; plume','pero; sobre; pluma')},
}
local JA = {
 {'いぬ','犬','inu',M('dog','chien','perro')},{'ねこ','猫','neko',M('cat','chat','gato')},{'やま','山','yama',M('mountain','montagne','montaña')},
 {'かわ','川','kawa',M('river','rivière','río')},{'うみ','海','umi',M('sea','mer','mar')},{'そら','空','sora',M('sky','ciel','cielo')},
 {'はな','花','hana',M('flower','fleur','flor')},{'め','目','me',M('eye','œil','ojo')},{'て','手','te',M('hand','main','mano')},
 {'き','木','ki',M('tree','arbre','árbol')},{'ひ','火','hi',M('fire','feu','fuego')},{'つき','月','tsuki',M('moon','lune','luna')},
 {'ほし','星','hoshi',M('star','étoile','estrella')},{'みず','水','mizu',M('water','eau','agua')},{'あめ','雨','ame',M('rain','pluie','lluvia')},
 {'くち','口','kuchi',M('mouth','bouche','boca')},{'みみ','耳','mimi',M('ear','oreille','oreja')},{'あし','足','ashi',M('foot, leg','pied, jambe','pie, pierna')},
 {'いえ','家','ie',M('house','maison','casa')},{'もり','森','mori',M('forest','forêt','bosque')},{'ゆき','雪','yuki',M('snow','neige','nieve')},
 {'さかな','魚','sakana',M('fish','poisson','pez')},
}

local short = { ru = {}, ar = {}, zh = {}, he = {}, hi = {}, ja = {}, ko = {} }
for _, r in ipairs(RU) do short.ru[#short.ru + 1] = { text = r[1], translit = T.bgn(r[1]), letters = L.ru(r[1]), meaning = r[2] } end
for _, r in ipairs(AR) do
  assert(L.ar(r[1]) == L.ar(r[2]), 'harakat mismatch ' .. r[1])
  short.ar[#short.ar + 1] = { text = r[1], vocalized = r[2], translit = r[3], letters = L.ar(r[1]), meaning = r[4] }
end
for _, r in ipairs(ZH) do short.zh[#short.zh + 1] = { simplified = r[1], traditional = r[2], pinyin = r[3], identical = (r[1] == r[2]), meaning = r[4] } end
for _, r in ipairs(HE) do
  assert(L.he(r[1]) == L.he(r[2]), 'niqqud mismatch ' .. r[1])
  short.he[#short.he + 1] = { text = r[1], pointed = r[2], translit = r[3], letters = L.he(r[1]), meaning = r[4] }
end
for _, r in ipairs(HI) do short.hi[#short.hi + 1] = { text = r[1], romanized = r[2], aksharas = L.hi(r[1]), meaning = r[3] } end
for _, r in ipairs(JA) do short.ja[#short.ja + 1] = { kana = r[1], kanji = r[2], romaji = r[3], letters = L.ja(r[1]), meaning = r[4] } end
for _, r in ipairs(require 'hangul_words') do short.ko[#short.ko + 1] = { text = r[1], romanized = r[2], letters = utf8.len(r[1]), meaning = r[3] } end
-- sort by length so the app can take the shortest first
for _, k in ipairs { 'ru', 'ar', 'he', 'ja', 'ko' } do
  table.sort(short[k], function(a, b) return a.letters < b.letters end)
end

J.order { 'meta', 'domains', 'short_words', 'id', 'kind', 'name', 'words', 'en', 'fr', 'es', 'ru', 'ar', 'zh-Hans', 'zh-Hant',
  'ja', 'he', 'hi', 'ko', 'text', 'simplified', 'traditional', 'identical', 'differs', 'vocalized', 'pointed', 'kana', 'kanji',
  'translit', 'pinyin', 'romaji', 'romanized', 'letters', 'ja_kana', 'aksharas', 'meaning', 'zh' }

J.write(J.OUT .. 'domains.json', {
  meta = {
    version = 1,
    languages = { 'en', 'fr', 'es', 'ru', 'ar', 'zh-Hans', 'zh-Hant', 'ja', 'he', 'hi', 'ko' },
    notes = {
      'Each domain has 10 starter words (world: more). kind = generic | hobby.',
      'letters = characters the learner writes in each target spelling (computed by gen/domains.lua): Arabic/Hebrew count letters only (no vowel marks), Japanese counts kana of the kana spelling (ja_kana), Hindi counts aksharas (a conjunct cluster = 1).',
      'Nouns are dictionary forms; verbs are infinitives (en "to …", fr/es/ru/he infinitive, ja dictionary form, hi infinitive in -nā). Arabic verbs are given in the citation form (3rd person masc. singular past, e.g. كتب kataba "he wrote").',
      'Arabic words are unvocalized; Hebrew words are unpointed (ktiv male). Russian translit = BGN/PCGN (computed). Arabic translit = simple scholarly style with macrons (ʿ = ʿayn, ʾ = hamza). Hebrew translit = simplified modern Israeli (ch = ח/כ, ts = צ). Hindi romanization = IAST-based with schwa deletion (ghar, not ghara; ṁ = anusvāra/candrabindu).',
      'zh-Hant.differs = true when the traditional spelling differs from simplified. Chinese words are Mainland vocabulary written in traditional characters; Taiwan sometimes prefers other words (e.g. 公車 for bus, 番茄 also used on the Mainland).',
      'Japanese: text = usual written form (kanji or katakana), kana = reading, romaji = modified Hepburn.',
      'Korean: text = Hangul, romanized = Revised Romanization (pronunciation-based, e.g. 학교 hakgyo); letters.ko counts syllable blocks. Kin terms use the neutral 형제 / 자매.',
    },
  },
  domains = domains,
  short_words = {
    ru = short.ru, ar = short.ar, zh = short.zh, he = short.he, hi = short.hi, ja = short.ja, ko = short.ko,
  },
})
local nw = 0 for _, d in ipairs(domains) do nw = nw + #d.words end
print(('domains.json: %d domains, %d words; short ru %d ar %d zh %d he %d hi %d ja %d ko %d'):format(#domains, nw, #short.ru, #short.ar, #short.zh, #short.he, #short.hi, #short.ja, #short.ko))
