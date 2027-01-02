package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'

-- Stroke catalogue. code = Unicode CJK STROKE abbreviation; cp checked against Name.pl below.
local STROKES = {
 {'H',0x31D0,'横','橫','héng','horizontal',true},
 {'S',0x31D1,'竖','豎','shù','vertical',true},
 {'P',0x31D2,'撇','撇','piě','left-falling',true},
 {'N',0x31CF,'捺','捺','nà','right-falling',true},
 {'D',0x31D4,'点','點','diǎn','dot',true},
 {'T',0x31C0,'提','提','tí','rising',true},
 {'HZ',0x31D5,'横折','橫折','héngzhé','horizontal-turn',true},
 {'SZ',0x31D7,'竖折','豎折','shùzhé','vertical-turn',true},
 {'HG',0x31D6,'横钩','橫鉤','hénggōu','horizontal-hook',true},
 {'SG',0x31DA,'竖钩','豎鉤','shùgōu','vertical-hook',true},
 {'HZG',0x31C6,'横折钩','橫折鉤','héngzhégōu','horizontal-turn-hook',true},
 {'SWG',0x31DF,'竖弯钩','豎彎鉤','shùwāngōu','vertical-bend-hook',true},
 -- compound strokes that appear in the starter set
 {'SP',0x31D3,'竖撇','豎撇','shùpiě','vertical-left-falling',false},
 {'HP',0x31C7,'横撇','橫撇','héngpiě','horizontal-left-falling',false},
 {'PZ',0x31DC,'撇折','撇折','piězhé','left-falling-turn',false},
 {'PD',0x31DB,'撇点','撇點','piědiǎn','left-falling-dot',false},
 {'SW',0x31C4,'竖弯','豎彎','shùwān','vertical-bend',false},
 {'WG',0x31C1,'弯钩','彎鉤','wāngōu','bent hook',false},
 {'BXG',0x31C3,'卧钩','臥鉤','wògōu','lying hook',false},
 {'XG',0x31C2,'斜钩','斜鉤','xiégōu','slanting hook',false},
 {'HZWG',0x31C8,'横折弯钩','橫折彎鉤','héngzhéwāngōu','horizontal-turn-bend-hook',false},
}
-- verify code points against Unicode names
local names = {}
do
  local prev
  for line in io.lines('/usr/share/perl5/unicore/Name.pl') do
    if prev and prev:match('^031[CDE]%x$') then names[tonumber(prev, 16)] = line end
    prev = line
  end
end
local SK = {}
local stroke_list = {}
for i, s in ipairs(STROKES) do
  assert(names[s[2]] == 'CJK STROKE ' .. s[1], s[1] .. ' ' .. tostring(names[s[2]]))
  SK[s[1]] = true
  stroke_list[i] = { code = s[1], char = utf8.char(s[2]), cp = string.format('U+%04X', s[2]),
    name = { zh_hans = s[3], zh_hant = s[4], pinyin = s[5], en = s[6] }, core = s[7], order = i }
end

-- simp, trad (nil = identical), pinyin, strokes_simp, strokes_trad, kangxi radical, simplified radical form (nil = same),
-- meaning {en, fr, es}, word {simp, trad(nil=same), pinyin, en, fr, es}, stroke sequence, extra flags
local C = {
 {'一',nil,'yī',1,1,'一',nil,{'one','un','uno'},{'一起',nil,'yìqǐ','together','ensemble','juntos'},'H'},
 {'二',nil,'èr',2,2,'二',nil,{'two','deux','dos'},{'二十',nil,'èrshí','twenty','vingt','veinte'},'H H'},
 {'三',nil,'sān',3,3,'一',nil,{'three','trois','tres'},{'三月',nil,'sānyuè','March','mars (mois)','marzo'},'H H H'},
 {'十',nil,'shí',2,2,'十',nil,{'ten','dix','diez'},{'十月',nil,'shíyuè','October','octobre','octubre'},'H S'},
 {'人',nil,'rén',2,2,'人',nil,{'person','personne','persona'},{'人口',nil,'rénkǒu','population','population','población'},'P N'},
 {'八',nil,'bā',2,2,'八',nil,{'eight','huit','ocho'},{'八月',nil,'bāyuè','August','août','agosto'},'P N'},
 {'七',nil,'qī',2,2,'一',nil,{'seven','sept','siete'},{'七天',nil,'qītiān','seven days','sept jours','siete días'},'H SWG'},
 {'儿','兒','ér',2,8,'儿',nil,{'child, son','enfant, fils','niño, hijo'},{'儿子','兒子','érzi','son','fils','hijo'},'SP SWG'},
 {'力',nil,'lì',2,2,'力',nil,{'strength','force','fuerza'},{'力气','力氣','lìqi','physical strength','force physique','fuerza física'},'HZG P'},
 {'口',nil,'kǒu',3,3,'口',nil,{'mouth','bouche','boca'},{'门口','門口','ménkǒu','doorway, entrance','entrée, seuil','entrada, puerta'},'S HZ H'},
 {'山',nil,'shān',3,3,'山',nil,{'mountain','montagne','montaña'},{'火山',nil,'huǒshān','volcano','volcan','volcán'},'S SZ S'},
 {'大',nil,'dà',3,3,'大',nil,{'big','grand','grande'},{'大家',nil,'dàjiā','everyone','tout le monde','todos'},'H P N'},
 {'小',nil,'xiǎo',3,3,'小',nil,{'small','petit','pequeño'},{'小心',nil,'xiǎoxīn','be careful','faire attention','tener cuidado'},'SG D D'},
 {'土',nil,'tǔ',3,3,'土',nil,{'earth, soil','terre','tierra'},{'土地',nil,'tǔdì','land','terre, terrain','tierra, terreno'},'H S H'},
 {'工',nil,'gōng',3,3,'工',nil,{'work','travail','trabajo'},{'工人',nil,'gōngrén','worker','ouvrier','obrero'},'H S H'},
 {'上',nil,'shàng',3,3,'一',nil,{'up, above','haut, dessus','arriba, encima'},{'上午',nil,'shàngwǔ','morning (before noon)','matinée','mañana (antes del mediodía)'},'S H H'},
 {'下',nil,'xià',3,3,'一',nil,{'down, below','bas, dessous','abajo, debajo'},{'下雨',nil,'xiàyǔ','to rain','pleuvoir','llover'},'H S D'},
 {'女',nil,'nǚ',3,3,'女',nil,{'woman','femme','mujer'},{'女儿','女兒','nǚ\'ér','daughter','fille (de ses parents)','hija'},'PD P H'},
 {'门','門','mén',3,8,'門','门',{'door','porte','puerta'},{'开门','開門','kāimén','open the door','ouvrir la porte','abrir la puerta'},'D S HZG'},
 {'个','個','gè',3,10,'人',nil,{'(general measure word)','(classificateur général)','(clasificador general)'},{'一个','一個','yí ge','one (of something)','un (objet)','uno (de algo)'},'P N S'},
 {'日',nil,'rì',4,4,'日',nil,{'sun, day','soleil, jour','sol, día'},{'生日',nil,'shēngrì','birthday','anniversaire','cumpleaños'},'S HZ H H'},
 {'月',nil,'yuè',4,4,'月',nil,{'moon, month','lune, mois','luna, mes'},{'月亮',nil,'yuèliang','the moon','la lune','la luna'},'SP HZG H H'},
 {'水',nil,'shuǐ',4,4,'水',nil,{'water','eau','agua'},{'水果',nil,'shuǐguǒ','fruit','fruit','fruta'},'SG HP P N'},
 {'火',nil,'huǒ',4,4,'火',nil,{'fire','feu','fuego'},{'火车','火車','huǒchē','train','train','tren'},'D P P N'},
 {'木',nil,'mù',4,4,'木',nil,{'tree, wood','arbre, bois','árbol, madera'},{'木头','木頭','mùtou','wood','bois','madera'},'H S P N'},
 {'中',nil,'zhōng',4,4,'丨',nil,{'middle','milieu','medio'},{'中国','中國','Zhōngguó','China','Chine','China'},'S HZ H S'},
 {'天',nil,'tiān',4,4,'大',nil,{'sky, day','ciel, jour','cielo, día'},{'今天',nil,'jīntiān','today','aujourd\'hui','hoy'},'H H P N'},
 {'心',nil,'xīn',4,4,'心',nil,{'heart','cœur','corazón'},{'开心','開心','kāixīn','happy','content','contento'},'D BXG D D'},
 {'手',nil,'shǒu',4,4,'手',nil,{'hand','main','mano'},{'手机','手機','shǒujī','mobile phone','téléphone portable','teléfono móvil'},'P H H SG'},
 {'五',nil,'wǔ',4,4,'二',nil,{'five','cinq','cinco'},{'五月',nil,'wǔyuè','May','mai','mayo'},'H S HZ H'},
 {'六',nil,'liù',4,4,'八',nil,{'six','six','seis'},{'六月',nil,'liùyuè','June','juin','junio'},'D H P D'},
 {'车','車','chē',4,7,'車','车',{'vehicle','véhicule','vehículo'},{'汽车','汽車','qìchē','car','voiture','coche'},'H PZ H S'},
 {'见','見','jiàn',4,7,'見','见',{'to see','voir','ver'},{'再见','再見','zàijiàn','goodbye','au revoir','adiós'},'S HZ P SWG'},
 {'不',nil,'bù',4,4,'一',nil,{'not','ne … pas','no'},{'不要',nil,'búyào','don\'t; not want','ne pas; ne pas vouloir','no; no querer'},'H P S D'},
 {'文',nil,'wén',4,4,'文',nil,{'writing, language','écriture, langue','escritura, lengua'},{'中文',nil,'Zhōngwén','Chinese (language)','chinois (langue)','chino (idioma)'},'D H P N'},
 {'牛',nil,'niú',4,4,'牛',nil,{'cow, ox','vache, bœuf','vaca, buey'},{'牛奶',nil,'niúnǎi','milk','lait','leche'},'P H H S'},
 {'生',nil,'shēng',5,5,'生',nil,{'to be born, life','naître, vie','nacer, vida'},{'学生','學生','xuésheng','student','élève, étudiant','estudiante'},'P H H S H'},
 {'白',nil,'bái',5,5,'白',nil,{'white','blanc','blanco'},{'白天',nil,'báitiān','daytime','journée','día (horas de luz)'},'P S HZ H H'},
 {'田',nil,'tián',5,5,'田',nil,{'field','champ','campo'},{'田地',nil,'tiándì','farmland','terres cultivées','tierra de cultivo'},'S HZ H S H'},
 {'目',nil,'mù',5,5,'目',nil,{'eye','œil','ojo'},{'题目','題目','tímù','title, exercise question','titre, sujet','título, enunciado'},'S HZ H H H'},
 {'四',nil,'sì',5,5,'囗',nil,{'four','quatre','cuatro'},{'四月',nil,'sìyuè','April','avril','abril'},'S HZ P SW H'},
 {'本',nil,'běn',5,5,'木',nil,{'root, origin; (measure word for books)','racine, origine; (classificateur des livres)','raíz, origen; (clasificador de libros)'},{'日本',nil,'Rìběn','Japan','Japon','Japón'},'H S P N H'},
 {'电','電','diàn',5,13,'雨',nil,{'electricity','électricité','electricidad'},{'电话','電話','diànhuà','telephone','téléphone','teléfono'},'S HZ H H SWG'},
 {'石',nil,'shí',5,5,'石',nil,{'stone','pierre','piedra'},{'石头','石頭','shítou','stone, rock','pierre','piedra'},'H P S HZ H'},
 {'东','東','dōng',5,8,'木',nil,{'east','est','este'},{'东西','東西','dōngxi','thing, stuff','chose','cosa'},'H PZ SG P D'},
 {'米',nil,'mǐ',6,6,'米',nil,{'rice (uncooked); metre','riz (cru); mètre','arroz (crudo); metro'},{'米饭','米飯','mǐfàn','cooked rice','riz cuit','arroz cocido'},'D P H S P N'},
 {'年',nil,'nián',6,6,'干',nil,{'year','année','año'},{'今年',nil,'jīnnián','this year','cette année','este año'},'P H H S H S',true},
 {'西',nil,'xī',6,6,'襾',nil,{'west','ouest','oeste'},{'西瓜',nil,'xīguā','watermelon','pastèque','sandía'},'H S HZ P SW H'},
 {'好',nil,'hǎo',6,6,'女',nil,{'good','bon, bien','bueno, bien'},{'你好',nil,'nǐ hǎo','hello','bonjour','hola'},'PD P T HP WG H'},
 {'有',nil,'yǒu',6,6,'月',nil,{'to have','avoir','tener'},{'没有','沒有','méiyǒu','not have','ne pas avoir','no tener'},'H P S HZG H H'},
 {'多',nil,'duō',6,6,'夕',nil,{'many, much','beaucoup','mucho'},{'多少',nil,'duōshao','how many / how much','combien','cuánto'},'P HP D P HP D'},
 {'字',nil,'zì',6,6,'子',nil,{'character, word','caractère, mot','carácter, palabra'},{'汉字','漢字','hànzì','Chinese character','caractère chinois','carácter chino'},'D D HG HP WG H'},
 {'吃',nil,'chī',6,6,'口',nil,{'to eat','manger','comer'},{'吃饭','吃飯','chīfàn','to have a meal','prendre un repas','comer (una comida)'},'S HZ H P H HZWG',true},
 {'你',nil,'nǐ',7,7,'人',nil,{'you','tu, toi','tú'},{'你们','你們','nǐmen','you (plural)','vous','vosotros, ustedes'},'P S P HG SG P D'},
 {'我',nil,'wǒ',7,7,'戈',nil,{'I, me','je, moi','yo'},{'我们','我們','wǒmen','we, us','nous','nosotros'},'P H SG T XG P D'},
 {'男',nil,'nán',7,7,'田',nil,{'male, man','homme, masculin','hombre, varón'},{'男人',nil,'nánrén','man','homme','hombre'},'S HZ H S H HZG P'},
 {'来','來','lái',7,8,'人',nil,{'to come','venir','venir'},{'回来','回來','huílai','to come back','revenir','volver'},'H D P H S P N'},
 {'花',nil,'huā',7,7,'艸','艹',{'flower','fleur','flor'},{'花园','花園','huāyuán','garden','jardin','jardín'},'H S S P S P SWG'},
 {'雨',nil,'yǔ',8,8,'雨',nil,{'rain','pluie','lluvia'},{'雨天',nil,'yǔtiān','rainy day','jour de pluie','día de lluvia'},'H S HZG S D D D D'},
 {'鱼','魚','yú',8,11,'魚','鱼',{'fish','poisson','pez'},{'金鱼','金魚','jīnyú','goldfish','poisson rouge','pez dorado'},'P HP S HZ H S H H'},
 {'明',nil,'míng',8,8,'日',nil,{'bright','clair, lumineux','claro, brillante'},{'明天',nil,'míngtiān','tomorrow','demain','mañana (día siguiente)'},'S HZ H H SP HZG H H'},
 {'林',nil,'lín',8,8,'木',nil,{'woods, grove','bois, bosquet','bosque, arboleda'},{'森林',nil,'sēnlín','forest','forêt','bosque'},'H S P D H S P N'},
 {'国','國','guó',8,11,'囗',nil,{'country','pays','país'},{'国家','國家','guójiā','country, state','pays, État','país, estado'},'S HZ H H S H D H'},
 {'学','學','xué',8,16,'子',nil,{'to study','étudier','estudiar'},{'学校','學校','xuéxiào','school','école','escuela'},'D D P D HG HP WG H'},
 {'看',nil,'kàn',9,9,'目',nil,{'to look, to watch','regarder','mirar'},{'看见','看見','kànjiàn','to see','voir','ver'},'P H H P S HZ H H H'},
 {'星',nil,'xīng',9,9,'日',nil,{'star','étoile','estrella'},{'星星',nil,'xīngxing','star','étoile','estrella'},'S HZ H H P H H S H'},
 {'家',nil,'jiā',10,10,'宀',nil,{'home, family','maison, famille','hogar, familia'},{'家人',nil,'jiārén','family members','membres de la famille','familiares'},'D D HG H P WG P P P N'},
}

local STAGE = function(n) if n <= 2 then return 1 elseif n <= 3 then return 2 elseif n <= 4 then return 3 elseif n <= 6 then return 4 else return 5 end end
local chars = {}
for i, c in ipairs(C) do
  local seq = {}
  for code in c[10]:gmatch('%S+') do assert(SK[code], c[1] .. ' unknown stroke ' .. code) seq[#seq + 1] = code end
  assert(#seq == c[4], c[1] .. ': stroke sequence length ' .. #seq .. ' ~= stroke count ' .. c[4])
  local set, used = {}, {}
  for _, s in ipairs(seq) do if not set[s] then set[s] = true used[#used + 1] = s end end
  local e = {
    order = i, simplified = c[1], traditional = c[2] or c[1], identical = (c[2] == nil),
    pinyin = c[3], strokes = { simplified = c[4], traditional = c[5] },
    radical = { kangxi = c[6], simplified_form = c[7] or c[6] },
    meaning = { en = c[8][1], fr = c[8][2], es = c[8][3] },
    word = { simplified = c[9][1], traditional = c[9][2] or c[9][1], pinyin = c[9][3], meaning = { en = c[9][4], fr = c[9][5], es = c[9][6] } },
    stroke_sequence = seq, strokes_used = used, stage = STAGE(c[4]),
  }
  if c[11] then e.verify = true e.verify_note = 'Stroke-type sequence (stroke count is certain) should be checked against GB 13000.1 stroke-order standard.' end
  if c[2] == nil then assert(c[4] == c[5], c[1]) end
  chars[i] = e
end
chars[1].note = 'Tone sandhi: yī alone; yí before a 4th tone, yì before 1st/2nd/3rd (一起 yìqǐ, 一个 yí ge).'
chars[34].note = 'Tone sandhi: bù becomes bú before a 4th tone (不要 búyào).'
chars[43].radical.note = 'Radical of simplified 电 varies by dictionary (田 or 乚); 雨 is the Kangxi radical of 電.'
chars[45].radical.note = 'Simplified 东 is usually filed under 一; 木 is the Kangxi radical of 東.'
chars[57].radical.note = 'Simplified 来 is filed under 一 or 木 depending on the dictionary; 人 is the Kangxi radical of 來.'
chars[20].radical.note = 'Simplified 个 is filed under 人; traditional 個 under 人 (亻).'

J.order { 'meta', 'basic_strokes', 'characters', 'order', 'code', 'char', 'cp', 'simplified', 'traditional', 'identical', 'pinyin',
  'strokes', 'radical', 'kangxi', 'simplified_form', 'name', 'zh_hans', 'zh_hant', 'en', 'fr', 'es', 'core',
  'meaning', 'word', 'stroke_sequence', 'strokes_used', 'stage', 'note', 'verify', 'verify_note' }

J.write(J.OUT .. 'hanzi_starter.json', {
  meta = { script = 'Han', languages = { 'zh-Hans', 'zh-Hant' }, version = 1,
    model = 'For Chinese a "letter" is a starter character. The app should first drill basic_strokes (core:true ones first), then characters in `order`. `stage`: 1 = 1–2 strokes, 2 = 3, 3 = 4, 4 = 5–6, 5 = 7+.',
    stroke_codes = 'Stroke codes are the abbreviations from the Unicode CJK STROKE names (U+31C0–U+31E5), checked programmatically. stroke_sequence follows the PRC simplified form; compound strokes are listed in basic_strokes with core:false. Some sources classify 竖撇 (SP) simply as 撇 (P).',
    traditional = 'traditional = Taiwan/Hong Kong standard form (identical:true when the same code point). Stroke counts for traditional forms are for the traditional character.',
    pinyin = 'Hanyu Pinyin with tone marks; word pinyin shows tone sandhi of 一/不 and neutral tones as given in Xiandai Hanyu Cidian style.' },
  basic_strokes = stroke_list,
  characters = chars,
})
print('hanzi_starter.json: ' .. #stroke_list .. ' strokes, ' .. #chars .. ' characters')
