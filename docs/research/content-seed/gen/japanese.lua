-- Generates hiragana.json, katakana.json, kanji_starter.json
package.path = (arg[0]:match('(.*/)') or './') .. '?.lua;' .. package.path
local J = require 'json'

------------------------------------------------------------------ anchors
-- Nearest reference sound per language, built from consonant + vowel.
local V = {
  a = { 'a (father)', 'a', 'a' }, i = { 'ee (see)', 'i', 'i' }, u = { 'oo (book), lips unrounded', 'ou', 'u' },
  e = { 'e (bed)', 'é', 'e' }, o = { 'o (more, short)', 'o', 'o' },
}
local C = {
  [''] = { '', '', '' }, k = { 'k', 'k', 'k / c' }, s = { 's', 's', 's' }, t = { 't', 't', 't' }, n = { 'n', 'n', 'n' },
  h = { 'h', 'h (aspiré)', 'j suave' }, m = { 'm', 'm', 'm' }, y = { 'y (yes)', 'y / ill', 'y' },
  r = { 'tapped r (US "better")', 'r battu (≈ l/d)', 'r simple (pero)' }, w = { 'w', 'ou', 'u (hueso)' },
  g = { 'g (go)', 'g (gare)', 'g (gato)' }, z = { 'z', 'z', 's sonora' }, d = { 'd', 'd', 'd' },
  b = { 'b', 'b', 'b' }, p = { 'p', 'p', 'p' },
  sh = { 'sh', 'ch', 'sh (≈ ch suave)' }, ch = { 'ch', 'tch', 'ch' }, ts = { 'ts (cats)', 'ts', 'ts' },
  f = { 'soft f / h (lips barely touch)', 'f doux', 'f suave' }, j = { 'j', 'dj', 'y / ch sonora' },
}
local function anchor(cons, vowel)
  local c, v = C[cons], V[vowel]
  local out = {}
  for i, lang in ipairs { 'en', 'fr', 'es' } do
    out[lang] = (c[i] ~= '' and (c[i] .. ' + ') or '') .. v[i]
  end
  return out
end
local function anchor_n() return { en = 'n / ng (syllable-final)', fr = 'n (nasale)', es = 'n' } end

------------------------------------------------------------------ kana tables
-- gojūon basic: { hira, kata, romaji, consonant, vowel, hira_strokes, kata_strokes }
local BASIC = {
  { 'あ','ア','a','','a',3,2 }, { 'い','イ','i','','i',2,2 }, { 'う','ウ','u','','u',2,3 }, { 'え','エ','e','','e',2,3 }, { 'お','オ','o','','o',3,3 },
  { 'か','カ','ka','k','a',3,2 }, { 'き','キ','ki','k','i',4,3 }, { 'く','ク','ku','k','u',1,2 }, { 'け','ケ','ke','k','e',3,3 }, { 'こ','コ','ko','k','o',2,2 },
  { 'さ','サ','sa','s','a',3,3 }, { 'し','シ','shi','sh','i',1,3 }, { 'す','ス','su','s','u',2,2 }, { 'せ','セ','se','s','e',3,2 }, { 'そ','ソ','so','s','o',1,2 },
  { 'た','タ','ta','t','a',4,3 }, { 'ち','チ','chi','ch','i',2,3 }, { 'つ','ツ','tsu','ts','u',1,3 }, { 'て','テ','te','t','e',1,3 }, { 'と','ト','to','t','o',2,2 },
  { 'な','ナ','na','n','a',4,2 }, { 'に','ニ','ni','n','i',3,2 }, { 'ぬ','ヌ','nu','n','u',2,2 }, { 'ね','ネ','ne','n','e',2,4 }, { 'の','ノ','no','n','o',1,1 },
  { 'は','ハ','ha','h','a',3,2 }, { 'ひ','ヒ','hi','h','i',1,2 }, { 'ふ','フ','fu','f','u',4,1 }, { 'へ','ヘ','he','h','e',1,1 }, { 'ほ','ホ','ho','h','o',4,4 },
  { 'ま','マ','ma','m','a',3,2 }, { 'み','ミ','mi','m','i',2,3 }, { 'む','ム','mu','m','u',3,2 }, { 'め','メ','me','m','e',2,2 }, { 'も','モ','mo','m','o',3,3 },
  { 'や','ヤ','ya','y','a',3,2 }, { 'ゆ','ユ','yu','y','u',2,2 }, { 'よ','ヨ','yo','y','o',2,3 },
  { 'ら','ラ','ra','r','a',2,2 }, { 'り','リ','ri','r','i',2,2 }, { 'る','ル','ru','r','u',1,2 }, { 'れ','レ','re','r','e',2,1 }, { 'ろ','ロ','ro','r','o',1,3 },
  { 'わ','ワ','wa','w','a',2,2 }, { 'を','ヲ','o','w','o',3,3 }, { 'ん','ン','n','n','',1,2 },
}
assert(#BASIC == 46)
local ROW = { [''] = 'a', k = 'ka', s = 'sa', sh = 'sa', t = 'ta', ch = 'ta', ts = 'ta', n = 'na', h = 'ha', f = 'ha', m = 'ma', y = 'ya', r = 'ra', w = 'wa' }

-- Common handwriting variants of the stroke count (font/teacher dependent)
local HIRA_VARIANT = { ['き'] = 3, ['さ'] = 2, ['そ'] = 2, ['り'] = 1 }

-- dakuten / handakuten: { hira, kata, romaji, consonant, vowel, base_hira }
local VOICED = {
  { 'が','ガ','ga','g','a','か' }, { 'ぎ','ギ','gi','g','i','き' }, { 'ぐ','グ','gu','g','u','く' }, { 'げ','ゲ','ge','g','e','け' }, { 'ご','ゴ','go','g','o','こ' },
  { 'ざ','ザ','za','z','a','さ' }, { 'じ','ジ','ji','j','i','し' }, { 'ず','ズ','zu','z','u','す' }, { 'ぜ','ゼ','ze','z','e','せ' }, { 'ぞ','ゾ','zo','z','o','そ' },
  { 'だ','ダ','da','d','a','た' }, { 'ぢ','ヂ','ji','j','i','ち' }, { 'づ','ヅ','zu','z','u','つ' }, { 'で','デ','de','d','e','て' }, { 'ど','ド','do','d','o','と' },
  { 'ば','バ','ba','b','a','は' }, { 'び','ビ','bi','b','i','ひ' }, { 'ぶ','ブ','bu','b','u','ふ' }, { 'べ','ベ','be','b','e','へ' }, { 'ぼ','ボ','bo','b','o','ほ' },
  { 'ぱ','パ','pa','p','a','は' }, { 'ぴ','ピ','pi','p','i','ひ' }, { 'ぷ','プ','pu','p','u','ふ' }, { 'ぺ','ペ','pe','p','e','へ' }, { 'ぽ','ポ','po','p','o','ほ' },
}
-- yōon: { base_hira_i_column, romaji_prefix, consonant_for_anchor }
local YOON_BASE = {
  { 'き','キ','ky','k' }, { 'し','シ','sh','sh' }, { 'ち','チ','ch','ch' }, { 'に','ニ','ny','n' }, { 'ひ','ヒ','hy','h' },
  { 'み','ミ','my','m' }, { 'り','リ','ry','r' }, { 'ぎ','ギ','gy','g' }, { 'じ','ジ','j','j' }, { 'び','ビ','by','b' }, { 'ぴ','ピ','py','p' },
}
local SMALL = { { 'ゃ','ャ','a' }, { 'ゅ','ュ','u' }, { 'ょ','ョ','o' } }

local base_strokes_h, base_strokes_k = {}, {}
for _, r in ipairs(BASIC) do base_strokes_h[r[1]] = r[6]; base_strokes_k[r[2]] = r[7] end
for _, r in ipairs(VOICED) do
  local add = (r[4] == 'p') and 1 or 2
  base_strokes_h[r[1]] = base_strokes_h[r[6]] + add
end

------------------------------------------------------------------ examples
-- { kana, kanji_or_nil, romaji, en, fr, es, position('start'|'contains'), verify? }
local function ex(k, kj, ro, en, fr, es, pos, v) return { k, kj, ro, en, fr, es, pos or 'start', v } end
local HEX = {
  ['あ'] = ex('あめ','雨','ame','rain','pluie','lluvia'), ['い'] = ex('いぬ','犬','inu','dog','chien','perro'),
  ['う'] = ex('うみ','海','umi','sea','mer','mar'), ['え'] = ex('えき','駅','eki','station','gare','estación (de tren)'),
  ['お'] = ex('おちゃ','お茶','ocha','(green) tea','thé','té'), ['か'] = ex('かさ','傘','kasa','umbrella','parapluie','paraguas'),
  ['き'] = ex('き','木','ki','tree','arbre','árbol'), ['く'] = ex('くち','口','kuchi','mouth','bouche','boca'),
  ['け'] = ex('けむり','煙','kemuri','smoke','fumée','humo'), ['こ'] = ex('こども','子供','kodomo','child','enfant','niño'),
  ['さ'] = ex('さかな','魚','sakana','fish','poisson','pez'), ['し'] = ex('しお','塩','shio','salt','sel','sal'),
  ['す'] = ex('すし','寿司','sushi','sushi','sushi','sushi'), ['せ'] = ex('せかい','世界','sekai','world','monde','mundo'),
  ['そ'] = ex('そら','空','sora','sky','ciel','cielo'), ['た'] = ex('たまご','卵','tamago','egg','œuf','huevo'),
  ['ち'] = ex('ちず','地図','chizu','map','carte (géographique)','mapa'), ['つ'] = ex('つき','月','tsuki','moon','lune','luna'),
  ['て'] = ex('て','手','te','hand','main','mano'), ['と'] = ex('とり','鳥','tori','bird','oiseau','pájaro'),
  ['な'] = ex('なつ','夏','natsu','summer','été','verano'), ['に'] = ex('にく','肉','niku','meat','viande','carne'),
  ['ぬ'] = ex('ぬの','布','nuno','cloth','tissu','tela'), ['ね'] = ex('ねこ','猫','neko','cat','chat','gato'),
  ['の'] = ex('のり','海苔','nori','nori seaweed','algue nori','alga nori'), ['は'] = ex('はな','花','hana','flower','fleur','flor'),
  ['ひ'] = ex('ひ','火','hi','fire','feu','fuego'), ['ふ'] = ex('ふね','船','fune','ship','bateau','barco'),
  ['へ'] = ex('へや','部屋','heya','room','chambre','habitación'), ['ほ'] = ex('ほし','星','hoshi','star','étoile','estrella'),
  ['ま'] = ex('まど','窓','mado','window','fenêtre','ventana'), ['み'] = ex('みず','水','mizu','water','eau','agua'),
  ['む'] = ex('むし','虫','mushi','insect','insecte','insecto'), ['め'] = ex('め','目','me','eye','œil','ojo'),
  ['も'] = ex('もり','森','mori','forest','forêt','bosque'), ['や'] = ex('やま','山','yama','mountain','montagne','montaña'),
  ['ゆ'] = ex('ゆき','雪','yuki','snow','neige','nieve'), ['よ'] = ex('よる','夜','yoru','night','nuit','noche'),
  ['ら'] = ex('さくら','桜','sakura','cherry blossom','fleur de cerisier','flor de cerezo','contains'),
  ['り'] = ex('りんご','林檎','ringo','apple','pomme','manzana'), ['る'] = ex('はる','春','haru','spring (season)','printemps','primavera','contains'),
  ['れ'] = ex('れきし','歴史','rekishi','history','histoire (le passé)','historia'), ['ろ'] = ex('ろうそく','蝋燭','rōsoku','candle','bougie','vela'),
  ['わ'] = ex('わたし','私','watashi','I, me','je, moi','yo'),
  ['を'] = ex('ほんをよむ','本を読む','hon o yomu','to read a book','lire un livre','leer un libro','contains'),
  ['ん'] = ex('ほん','本','hon','book','livre','libro','contains'),
  ['が'] = ex('がっこう','学校','gakkō','school','école','escuela'), ['ぎ'] = ex('ぎんこう','銀行','ginkō','bank (money)','banque','banco (de dinero)'),
  ['ぐ'] = ex('かぐ','家具','kagu','furniture','meubles','muebles','contains'), ['げ'] = ex('げんき','元気','genki','well, energetic','en forme','sano, con energía'),
  ['ご'] = ex('ごはん','ご飯','gohan','cooked rice, meal','riz, repas','arroz, comida'), ['ざ'] = ex('ざっし','雑誌','zasshi','magazine','magazine','revista'),
  ['じ'] = ex('じしょ','辞書','jisho','dictionary','dictionnaire','diccionario'), ['ず'] = ex('みず','水','mizu','water','eau','agua','contains'),
  ['ぜ'] = ex('かぜ','風','kaze','wind','vent','viento','contains'), ['ぞ'] = ex('ぞう','象','zō','elephant','éléphant','elefante'),
  ['だ'] = ex('だいがく','大学','daigaku','university','université','universidad'), ['ぢ'] = ex('はなぢ','鼻血','hanaji','nosebleed','saignement de nez','hemorragia nasal','contains'),
  ['づ'] = ex('つづく','続く','tsuzuku','to continue','continuer','continuar','contains'), ['で'] = ex('でんしゃ','電車','densha','train','train','tren'),
  ['ど'] = ex('どうぶつ','動物','dōbutsu','animal','animal','animal'), ['ば'] = ex('ばしょ','場所','basho','place','lieu','lugar'),
  ['び'] = ex('えび','海老','ebi','shrimp','crevette','gamba','contains'), ['ぶ'] = ex('ぶた','豚','buta','pig','cochon','cerdo'),
  ['べ'] = ex('べんきょう','勉強','benkyō','study, studying','études','estudio'), ['ぼ'] = ex('ぼうし','帽子','bōshi','hat','chapeau','sombrero'),
  ['ぱ'] = ex('かんぱい','乾杯','kanpai','cheers!','santé !','¡salud!','contains'), ['ぴ'] = ex('えんぴつ','鉛筆','enpitsu','pencil','crayon','lápiz','contains'),
  ['ぷ'] = ex('てんぷら','天ぷら','tenpura','tempura','tempura','tempura','contains'), ['ぺ'] = ex('ぺこぺこ',nil,'pekopeko','starving (hungry)','affamé','hambriento',nil,true),
  ['ぽ'] = ex('さんぽ','散歩','sanpo','walk, stroll','promenade','paseo','contains'),
  ['きゃ'] = ex('きゃく','客','kyaku','guest, customer','invité, client','invitado, cliente'), ['きゅ'] = ex('きゅうり','胡瓜','kyūri','cucumber','concombre','pepino'),
  ['きょ'] = ex('きょう','今日','kyō','today','aujourd’hui','hoy'), ['しゃ'] = ex('しゃしん','写真','shashin','photograph','photo','foto'),
  ['しゅ'] = ex('しゅくだい','宿題','shukudai','homework','devoirs','tarea'), ['しょ'] = ex('としょかん','図書館','toshokan','library','bibliothèque','biblioteca','contains'),
  ['ちゃ'] = ex('おちゃ','お茶','ocha','(green) tea','thé','té','contains'), ['ちゅ'] = ex('ちゅうごく','中国','Chūgoku','China','Chine','China'),
  ['ちょ'] = ex('ちょっと',nil,'chotto','a little','un peu','un poco'), ['にゃ'] = ex('にゃあ',nil,'nyā','meow','miaou','miau',nil,true),
  ['にゅ'] = ex('ぎゅうにゅう','牛乳','gyūnyū','milk','lait','leche','contains'), ['ひゃ'] = ex('ひゃく','百','hyaku','hundred','cent','cien'),
  ['ひょ'] = ex('ひょう','表','hyō','table, chart','tableau (de données)','tabla',nil,true), ['みゃ'] = ex('みゃく','脈','myaku','pulse','pouls','pulso'),
  ['みょ'] = ex('みょうじ','名字','myōji','surname','nom de famille','apellido'), ['りゃ'] = ex('りゃく','略','ryaku','abbreviation','abréviation','abreviatura'),
  ['りゅ'] = ex('りゅう','竜','ryū','dragon','dragon','dragón'), ['りょ'] = ex('りょこう','旅行','ryokō','trip, travel','voyage','viaje'),
  ['ぎゃ'] = ex('ぎゃく','逆','gyaku','reverse, opposite','inverse','inverso'), ['ぎゅ'] = ex('ぎゅうにゅう','牛乳','gyūnyū','milk','lait','leche'),
  ['ぎょ'] = ex('きんぎょ','金魚','kingyo','goldfish','poisson rouge','pez dorado','contains'), ['じゃ'] = ex('じゃま','邪魔','jama','hindrance, nuisance','gêne','estorbo'),
  ['じゅ'] = ex('じゅぎょう','授業','jugyō','class, lesson','cours','clase'), ['じょ'] = ex('じょうず','上手','jōzu','skilful','doué','hábil'),
  ['びょ'] = ex('びょういん','病院','byōin','hospital','hôpital','hospital'), ['ぴょ'] = ex('はっぴょう','発表','happyō','presentation','présentation','presentación','contains'),
  ['っ'] = ex('きって','切手','kitte','postage stamp','timbre','sello','contains'),
}
local KEX = {
  ['ア'] = ex('アイス',nil,'aisu','ice cream','glace (dessert)','helado'), ['イ'] = ex('インク',nil,'inku','ink','encre','tinta'),
  ['ウ'] = ex('ウール',nil,'ūru','wool','laine','lana'), ['エ'] = ex('エアコン',nil,'eakon','air conditioner','climatiseur','aire acondicionado'),
  ['オ'] = ex('オレンジ',nil,'orenji','orange','orange','naranja'), ['カ'] = ex('カメラ',nil,'kamera','camera','appareil photo','cámara'),
  ['キ'] = ex('キウイ',nil,'kiui','kiwi','kiwi','kiwi'), ['ク'] = ex('クラス',nil,'kurasu','class','classe','clase'),
  ['ケ'] = ex('ケーキ',nil,'kēki','cake','gâteau','pastel'), ['コ'] = ex('コーヒー',nil,'kōhī','coffee','café','café'),
  ['サ'] = ex('サラダ',nil,'sarada','salad','salade','ensalada'), ['シ'] = ex('シャツ',nil,'shatsu','shirt','chemise','camisa'),
  ['ス'] = ex('スープ',nil,'sūpu','soup','soupe','sopa'), ['セ'] = ex('セーター',nil,'sētā','sweater','pull','jersey, suéter'),
  ['ソ'] = ex('ソファ',nil,'sofa','sofa','canapé','sofá'), ['タ'] = ex('タクシー',nil,'takushī','taxi','taxi','taxi'),
  ['チ'] = ex('チーズ',nil,'chīzu','cheese','fromage','queso'), ['ツ'] = ex('ツアー',nil,'tsuā','tour','circuit','tour'),
  ['テ'] = ex('テレビ',nil,'terebi','television','télévision','televisión'), ['ト'] = ex('トマト',nil,'tomato','tomato','tomate','tomate'),
  ['ナ'] = ex('ナイフ',nil,'naifu','knife','couteau','cuchillo'), ['ニ'] = ex('テニス',nil,'tenisu','tennis','tennis','tenis','contains'),
  ['ヌ'] = ex('カヌー',nil,'kanū','canoe','canoë','canoa','contains'), ['ネ'] = ex('ネクタイ',nil,'nekutai','necktie','cravate','corbata'),
  ['ノ'] = ex('ノート',nil,'nōto','notebook','cahier','cuaderno'), ['ハ'] = ex('ハンバーガー',nil,'hanbāgā','hamburger','hamburger','hamburguesa'),
  ['ヒ'] = ex('ヒーター',nil,'hītā','heater','radiateur','calefactor'), ['フ'] = ex('フォーク',nil,'fōku','fork','fourchette','tenedor'),
  ['ヘ'] = ex('ヘリコプター',nil,'herikoputā','helicopter','hélicoptère','helicóptero'), ['ホ'] = ex('ホテル',nil,'hoteru','hotel','hôtel','hotel'),
  ['マ'] = ex('マスク',nil,'masuku','mask','masque','mascarilla'), ['ミ'] = ex('ミルク',nil,'miruku','milk','lait','leche'),
  ['ム'] = ex('ゲーム',nil,'gēmu','game','jeu','juego','contains'), ['メ'] = ex('メロン',nil,'meron','melon','melon','melón'),
  ['モ'] = ex('メモ',nil,'memo','memo, note','note','nota','contains'), ['ヤ'] = ex('タイヤ',nil,'taiya','tyre','pneu','neumático','contains'),
  ['ユ'] = ex('ユニフォーム',nil,'yunifōmu','uniform','uniforme','uniforme'), ['ヨ'] = ex('ヨーグルト',nil,'yōguruto','yogurt','yaourt','yogur'),
  ['ラ'] = ex('ラジオ',nil,'rajio','radio','radio','radio'), ['リ'] = ex('リボン',nil,'ribon','ribbon','ruban','cinta'),
  ['ル'] = ex('ルール',nil,'rūru','rule','règle (à suivre)','regla (norma)'), ['レ'] = ex('レモン',nil,'remon','lemon','citron','limón'),
  ['ロ'] = ex('ロボット',nil,'robotto','robot','robot','robot'), ['ワ'] = ex('ワイン',nil,'wain','wine','vin','vino'),
  ['ン'] = ex('パン',nil,'pan','bread','pain','pan','contains'),
  ['ガ'] = ex('ガム',nil,'gamu','chewing gum','chewing-gum','chicle'), ['ギ'] = ex('ギター',nil,'gitā','guitar','guitare','guitarra'),
  ['グ'] = ex('グラス',nil,'gurasu','glass (for drinking)','verre (à boire)','vaso'), ['ゲ'] = ex('ゲーム',nil,'gēmu','game','jeu','juego'),
  ['ゴ'] = ex('ゴルフ',nil,'gorufu','golf','golf','golf'), ['ザ'] = ex('ピザ',nil,'piza','pizza','pizza','pizza','contains'),
  ['ジ'] = ex('ジュース',nil,'jūsu','juice','jus','jugo'), ['ズ'] = ex('チーズ',nil,'chīzu','cheese','fromage','queso','contains'),
  ['ゼ'] = ex('ゼロ',nil,'zero','zero','zéro','cero'), ['ゾ'] = ex('ゾーン',nil,'zōn','zone','zone','zona'),
  ['ダ'] = ex('ダンス',nil,'dansu','dance','danse','baile'), ['デ'] = ex('デパート',nil,'depāto','department store','grand magasin','grandes almacenes'),
  ['ド'] = ex('ドア',nil,'doa','door','porte','puerta'), ['バ'] = ex('バス',nil,'basu','bus','bus','autobús'),
  ['ビ'] = ex('ビール',nil,'bīru','beer','bière','cerveza'), ['ブ'] = ex('ブーツ',nil,'būtsu','boots','bottes','botas'),
  ['ベ'] = ex('ベッド',nil,'beddo','bed','lit','cama'), ['ボ'] = ex('ボール',nil,'bōru','ball','balle','pelota'),
  ['パ'] = ex('パン',nil,'pan','bread','pain','pan'), ['ピ'] = ex('ピアノ',nil,'piano','piano','piano','piano'),
  ['プ'] = ex('プール',nil,'pūru','swimming pool','piscine','piscina'), ['ペ'] = ex('ペン',nil,'pen','pen','stylo','bolígrafo'),
  ['ポ'] = ex('ポスト',nil,'posuto','postbox','boîte aux lettres','buzón'),
  ['キャ'] = ex('キャベツ',nil,'kyabetsu','cabbage','chou','col'), ['キュ'] = ex('キューブ',nil,'kyūbu','cube','cube','cubo (forma)'),
  ['シャ'] = ex('シャツ',nil,'shatsu','shirt','chemise','camisa'), ['シュ'] = ex('シューズ',nil,'shūzu','shoes','chaussures','zapatos'),
  ['ショ'] = ex('ショー',nil,'shō','show','spectacle','espectáculo'), ['チャ'] = ex('チャンス',nil,'chansu','chance, opportunity','occasion','oportunidad'),
  ['チュ'] = ex('チューブ',nil,'chūbu','tube','tube','tubo'), ['チョ'] = ex('チョコ',nil,'choko','chocolate','chocolat','chocolate'),
  ['ニュ'] = ex('ニュース',nil,'nyūsu','news','informations','noticias'), ['ミュ'] = ex('ミュージック',nil,'myūjikku','music','musique','música'),
  ['リュ'] = ex('リュック',nil,'ryukku','backpack','sac à dos','mochila'), ['ギャ'] = ex('ギャラリー',nil,'gyararī','gallery','galerie','galería'),
  ['ジャ'] = ex('ジャム',nil,'jamu','jam','confiture','mermelada'), ['ジュ'] = ex('ジュース',nil,'jūsu','juice','jus','jugo'),
  ['ジョ'] = ex('ジョギング',nil,'jogingu','jogging','jogging','footing'), ['ビュ'] = ex('ビュッフェ',nil,'byuffe','buffet','buffet','bufé',nil,true),
  ['ッ'] = ex('ロボット',nil,'robotto','robot','robot','robot','contains'), ['ー'] = ex('コーヒー',nil,'kōhī','coffee','café','café','contains'),
}

local function mkex(e)
  if not e then return nil end
  local o = { kana = e[1], romaji = e[3], meaning = { en = e[4], fr = e[5], es = e[6] }, position = e[7] }
  o.kanji = e[2] or J.null
  if e[8] then o.verify = true end
  return o
end

------------------------------------------------------------------ confusables
local CONF = {
  hiragana = {
    { set = { 'さ', 'ち' }, why = 'mirror images' }, { set = { 'き', 'さ' }, why = 'き has an extra horizontal stroke' },
    { set = { 'ぬ', 'め' }, why = 'ぬ ends in a small loop, め does not' }, { set = { 'わ', 'ね', 'れ' }, why = 'same left stroke; endings differ (curve / loop / flick)' },
    { set = { 'る', 'ろ' }, why = 'る ends in a loop, ろ does not' }, { set = { 'は', 'ほ' }, why = 'ほ has a closing top stroke' },
    { set = { 'い', 'こ', 'り' }, why = 'two short strokes, different orientation' }, { set = { 'あ', 'お', 'め' }, why = 'similar loop bodies' },
    { set = { 'け', 'は', 'ほ' }, why = 'same left vertical' }, { set = { 'う', 'ら', 'つ' }, why = 'similar single curve' },
  },
  katakana = {
    { set = { 'シ', 'ツ' }, why = 'シ dots stacked on the left, last stroke rises from bottom-left; ツ dots side by side on top, last stroke falls from top-right' },
    { set = { 'ソ', 'ン' }, why = 'ソ: both strokes from the top, long one falls; ン: dot on the left, long one rises' },
    { set = { 'ク', 'ケ', 'タ' }, why = 'same opening stroke' }, { set = { 'ウ', 'ワ', 'フ' }, why = 'same hook body' },
    { set = { 'ス', 'ヌ' }, why = 'ヌ has a crossing stroke' }, { set = { 'チ', 'テ' }, why = 'top stroke slanted (チ) vs flat (テ)' },
    { set = { 'コ', 'ユ', 'ロ' }, why = 'open/closed boxes' }, { set = { 'ナ', 'メ', 'ノ' }, why = 'crossing diagonals' },
    { set = { 'マ', 'ム' }, why = 'similar triangle' }, { set = { 'ヲ', 'ヨ' }, why = 'three-stroke frames' },
  },
  cross_script_lookalikes = {
    { set = { 'か', 'カ' } }, { set = { 'き', 'キ' } }, { set = { 'へ', 'ヘ' }, why = 'nearly identical' }, { set = { 'り', 'リ' } },
    { set = { 'も', 'モ' } }, { set = { 'せ', 'セ' } }, { set = { 'や', 'ヤ' } }, { set = { 'ろ', 'ロ' } },
    { set = { 'カ', '力' }, why = 'katakana ka vs kanji chikara (力)' }, { set = { 'ロ', '口' }, why = 'katakana ro vs kanji kuchi (口)' },
    { set = { 'ニ', '二' }, why = 'katakana ni vs kanji ni (二)' }, { set = { 'エ', '工' }, why = 'katakana e vs kanji (工)' },
  },
}
local function conf_index(list)
  local idx = {}
  for _, g in ipairs(list) do
    for _, a in ipairs(g.set) do
      idx[a] = idx[a] or {}
      for _, b in ipairs(g.set) do
        if a ~= b then
          local dup = false
          for _, x in ipairs(idx[a]) do if x == b then dup = true end end
          if not dup then table.insert(idx[a], b) end
        end
      end
    end
  end
  return idx
end

------------------------------------------------------------------ build kana
local function build(script)
  local isH = script == 'hiragana'
  local col = isH and 1 or 2
  local EX = isH and HEX or KEX
  local cidx = conf_index(CONF[script])
  local items, order = {}, 0
  local function add(e)
    order = order + 1
    e.order = order
    e.confusable_with = cidx[e.char] or J.arr()
    items[#items + 1] = e
  end

  for i, r in ipairs(BASIC) do
    local ch = r[col]
    local e = {
      id = script .. '_' .. r[3] .. (r[3] == 'o' and r[4] == 'w' and '_wo' or ''),
      char = ch, cp = string.format('U+%04X', utf8.codepoint(ch)), gojuon_index = i, row = ROW[r[4]],
      romaji = r[3], stroke_count = isH and r[6] or r[7], extended = false,
      ref_sound = (r[3] == 'n') and anchor_n() or anchor(r[4], r[5]),
    }
    if isH and HIRA_VARIANT[ch] then e.stroke_count_variant = HIRA_VARIANT[ch] end
    if r[1] == 'を' then
      e.romaji_alt = 'wo'
      e.note = 'Pronounced "o"; used almost only as the object particle. Typed "wo" on keyboards.'
      if not isH then e.note = 'Very rare in modern katakana; taught for completeness only.' end
    end
    if r[1] == 'ん' then e.note = 'Syllabic n; never starts a word. Romanised n\' before a vowel or y (e.g. kin\'en).' end
    if r[1] == 'ふ' then e.note = 'Between English f and h: blow gently through barely-touching lips.' end
    if r[4] == 'r' then e.note = 'Japanese r is a single tap, between English r, l and d.' end
    e.example = mkex(EX[ch]) or J.null
    add(e)
  end

  for _, r in ipairs(VOICED) do
    local ch = r[col]
    local hand = r[4] == 'p' and 'handakuten' or 'dakuten'
    local basech = isH and r[6] or nil
    if not isH then for _, b in ipairs(BASIC) do if b[1] == r[6] then basech = b[2] end end end
    local e = {
      id = script .. '_' .. r[3] .. ((ch == 'ぢ' or ch == 'ヂ' or ch == 'づ' or ch == 'ヅ') and '_d' or ''),
      char = ch, cp = string.format('U+%04X', utf8.codepoint(ch)), base = basech, diacritic = hand,
      romaji = r[3], extended = true, ref_sound = anchor(r[4], r[5]),
      stroke_count = (isH and base_strokes_h[r[6]] or base_strokes_k[basech]) + (hand == 'handakuten' and 1 or 2),
    }
    if ch == 'ぢ' or ch == 'づ' or ch == 'ヂ' or ch == 'ヅ' then
      e.note = 'Sounds the same as ' .. (r[3] == 'ji' and (isH and 'じ' or 'ジ') or (isH and 'ず' or 'ズ')) .. '; used only in a few words (rendaku or repeated つ/ち).'
    end
    e.example = mkex(EX[ch]) or J.null
    add(e)
  end

  -- sokuon (small tsu) and, for katakana, the long-vowel mark
  local sk = isH and 'っ' or 'ッ'
  add { id = script .. '_sokuon', char = sk, cp = string.format('U+%04X', utf8.codepoint(sk)), romaji = '(doubles next consonant)', extended = true,
    stroke_count = isH and 1 or 3, ref_sound = { en = 'short pause before the next consonant (as in "bookcase")', fr = 'courte pause, consonne doublée', es = 'pausa breve, consonante doble' },
    note = 'Written small, in the lower-left of the cell (horizontal text).', example = mkex(EX[sk]) or J.null }
  if not isH then
    add { id = 'katakana_choonpu', char = 'ー', cp = 'U+30FC', romaji = '(lengthens previous vowel)', extended = true, stroke_count = 1,
      ref_sound = { en = 'hold the vowel twice as long', fr = 'voyelle allongée', es = 'vocal alargada' },
      note = 'Horizontal bar in horizontal text, vertical bar in vertical text.', example = mkex(EX['ー']) }
  end

  -- yōon
  for _, y in ipairs(YOON_BASE) do
    for _, s in ipairs(SMALL) do
      local big = isH and y[1] or y[2]
      local small = isH and s[1] or s[2]
      local ch = big .. small
      local romaji = y[3] .. s[3]
      local cons = y[4]
      local ref
      if cons == 'sh' or cons == 'ch' or cons == 'j' then ref = anchor(cons, s[3])
      else
        ref = anchor(cons, s[3])
        for _, lang in ipairs { 'en', 'fr', 'es' } do ref[lang] = ref[lang]:gsub(' %+ ', ' + y + ', 1) end
      end
      local bs = isH and base_strokes_h[big] or nil
      if not isH then
        for _, b in ipairs(BASIC) do if b[2] == big then bs = b[7] end end
        for _, r in ipairs(VOICED) do if r[2] == big then
          local bb; for _, b in ipairs(BASIC) do if b[1] == r[6] then bb = b[7] end end
          bs = bb + (r[4] == 'p' and 1 or 2) end end
      end
      local ss = ({ a = isH and 3 or 2, u = 2, o = isH and 2 or 3 })[s[3]]
      add { id = script .. '_' .. romaji, char = ch, romaji = romaji, extended = true, yoon = true,
        components = { big, small }, stroke_count = bs + ss, stroke_count_is_sum = true, ref_sound = ref,
        example = mkex(EX[ch]) or J.null }
    end
  end
  return items
end

J.order { 'meta', 'id', 'order', 'gojuon_index', 'char', 'cp', 'romaji', 'romaji_alt', 'row', 'extended', 'yoon', 'base', 'diacritic', 'components',
  'stroke_count', 'stroke_count_variant', 'stroke_count_is_sum', 'ref_sound', 'en', 'fr', 'es', 'example', 'kana', 'kanji', 'position', 'meaning',
  'confusable_with', 'note', 'verify', 'kana_list', 'confusables', 'set', 'why' }

local META_COMMON = {
  romanization = 'Modified Hepburn (macrons for long vowels: ō, ū). を = "o" (romaji_alt "wo"); ん = n.',
  teaching_order = 'Gojūon rows (a, ka, sa, ta, na, ha, ma, ya, ra, wa), then dakuten/handakuten, sokuon, then yōon.',
  stroke_counts = 'Standard Japanese school (kyōiku) counts. stroke_count_variant gives a common alternative where fonts/teachers differ. Yōon stroke counts are the sum of both kana (stroke_count_is_sum).',
  ref_sound = 'Nearest sound for an English, French or Spanish speaker; approximate.',
}
for _, script in ipairs { 'hiragana', 'katakana' } do
  local items = build(script)
  local nb, ne = 0, 0
  for _, e in ipairs(items) do if e.extended then ne = ne + 1 else nb = nb + 1 end end
  local meta = { script = script, language = 'ja', direction = 'ltr (or vertical ttb)', version = 1 }
  for k, v in pairs(META_COMMON) do meta[k] = v end
  if script == 'katakana' then meta.usage = 'Loanwords, foreign names, emphasis, onomatopoeia. Extended combinations for foreign sounds (ファ ティ ウィ ヴ …) are not included yet.' end
  if script == 'hiragana' then meta.usage = 'Native words, grammatical endings (okurigana) and particles.' end
  J.write(J.OUT .. script .. '.json', { meta = meta, kana_list = items,
    confusables = { within_script = CONF[script], cross_script = CONF.cross_script_lookalikes } })
  print(script .. '.json: ' .. nb .. ' basic, ' .. ne .. ' extended')
end

------------------------------------------------------------------ kanji
local IN_HANZI = {}
for c in ([[一 二 三 十 人 八 七 儿 力 口 山 大 小 土 工 上 下 女 门 个 日 月 水 火 木 中 天 心 手 五 六 车 见 不 文 牛 生 白 田 目 四 本 电 石 东 米 年 西 好 有 多 字 吃 你 我 男 来 花 雨 鱼 明 国 学 看 星 家]]):gmatch('%S+') do IN_HANZI[c] = true end

local function R(s) -- "かな:romaji, かな:romaji"
  local out = J.arr()
  if not s or s == '' then return out end
  for item in s:gmatch('[^,]+') do
    local k, r = item:match('^%s*(.-):(.-)%s*$')
    out[#out + 1] = { kana = k, romaji = r }
  end
  return out
end
-- { kanji, strokes, on, kun, en, fr, es, word{kanji,kana,romaji,en,fr,es}, simp, trad, note, verify }
local K = {
  { '一',1,'イチ:ichi,イツ:itsu','ひと:hito,ひと.つ:hito(tsu)','one','un','uno',{'一つ','ひとつ','hitotsu','one (thing)','un (objet)','uno (una cosa)'} },
  { '二',2,'ニ:ni','ふた:futa,ふた.つ:futa(tsu)','two','deux','dos',{'二月','にがつ','nigatsu','February','février','febrero'} },
  { '三',3,'サン:san','み:mi,みっ.つ:mit(tsu)','three','trois','tres',{'三人','さんにん','sannin','three people','trois personnes','tres personas'} },
  { '十',2,'ジュウ:jū,ジッ:jit','とお:tō,と:to','ten','dix','diez',{'十月','じゅうがつ','jūgatsu','October','octobre','octubre'} },
  { '人',2,'ジン:jin,ニン:nin','ひと:hito','person','personne','persona',{'日本人','にほんじん','nihonjin','Japanese person','Japonais(e)','japonés/japonesa'} },
  { '八',2,'ハチ:hachi','や:ya,やっ.つ:yat(tsu),よう:yō','eight','huit','ocho',{'八月','はちがつ','hachigatsu','August','août','agosto'} },
  { '七',2,'シチ:shichi','なな:nana,なな.つ:nana(tsu),なの:nano','seven','sept','siete',{'七月','しちがつ','shichigatsu','July','juillet','julio'} },
  { '九',2,'キュウ:kyū,ク:ku','ここの:kokono,ここの.つ:kokono(tsu)','nine','neuf','nueve',{'九時','くじ','kuji','nine o’clock','neuf heures','las nueve'} },
  { '口',3,'コウ:kō,ク:ku','くち:kuchi','mouth','bouche','boca',{'入口','いりぐち','iriguchi','entrance','entrée','entrada'} },
  { '山',3,'サン:san','やま:yama','mountain','montagne','montaña',{'富士山','ふじさん','Fujisan','Mount Fuji','mont Fuji','monte Fuji'} },
  { '川',3,'セン:sen','かわ:kawa','river','rivière','río',{'川口','かわぐち','Kawaguchi','Kawaguchi (place/surname, “river mouth”)','Kawaguchi (nom propre)','Kawaguchi (nombre propio)'} },
  { '大',3,'ダイ:dai,タイ:tai','おお:ō,おお.きい:ō(kii)','big','grand','grande',{'大学','だいがく','daigaku','university','université','universidad'} },
  { '小',3,'ショウ:shō','ちい.さい:chii(sai),こ:ko,お:o','small','petit','pequeño',{'小学校','しょうがっこう','shōgakkō','elementary school','école primaire','escuela primaria'} },
  { '上',3,'ジョウ:jō','うえ:ue,あ.がる:a(garu),のぼ.る:nobo(ru)','up, above','haut, dessus','arriba, encima',{'上手','じょうず','jōzu','skilful','doué','hábil'} },
  { '下',3,'カ:ka,ゲ:ge','した:shita,さ.がる:sa(garu),くだ.さる:kuda(saru)','down, below','bas, dessous','abajo, debajo',{'地下鉄','ちかてつ','chikatetsu','subway','métro','metro'} },
  { '土',3,'ド:do,ト:to','つち:tsuchi','earth, soil','terre','tierra',{'土曜日','どようび','doyōbi','Saturday','samedi','sábado'} },
  { '女',3,'ジョ:jo,ニョ:nyo','おんな:onna,め:me','woman','femme','mujer',{'女の子','おんなのこ','onna no ko','girl','fille (enfant)','niña'} },
  { '子',3,'シ:shi,ス:su','こ:ko','child','enfant','niño',{'子供','こども','kodomo','child','enfant','niño'} },
  { '日',4,'ニチ:nichi,ジツ:jitsu','ひ:hi,か:ka','sun, day','soleil, jour','sol, día',{'日本','にほん','Nihon','Japan','Japon','Japón'} },
  { '月',4,'ゲツ:getsu,ガツ:gatsu','つき:tsuki','moon, month','lune, mois','luna, mes',{'月曜日','げつようび','getsuyōbi','Monday','lundi','lunes'} },
  { '火',4,'カ:ka','ひ:hi','fire','feu','fuego',{'火曜日','かようび','kayōbi','Tuesday','mardi','martes'} },
  { '水',4,'スイ:sui','みず:mizu','water','eau','agua',{'水曜日','すいようび','suiyōbi','Wednesday','mercredi','miércoles'} },
  { '木',4,'モク:moku,ボク:boku','き:ki','tree, wood','arbre, bois','árbol, madera',{'木曜日','もくようび','mokuyōbi','Thursday','jeudi','jueves'} },
  { '中',4,'チュウ:chū','なか:naka','middle, inside','milieu, dedans','medio, dentro',{'中国','ちゅうごく','Chūgoku','China','Chine','China'} },
  { '手',4,'シュ:shu','て:te','hand','main','mano',{'手紙','てがみ','tegami','letter (mail)','lettre (courrier)','carta'} },
  { '五',4,'ゴ:go','いつ:itsu,いつ.つ:itsu(tsu)','five','cinq','cinco',{'五月','ごがつ','gogatsu','May','mai','mayo'} },
  { '六',4,'ロク:roku','む:mu,むっ.つ:mut(tsu)','six','six','seis',{'六時','ろくじ','rokuji','six o’clock','six heures','las seis'} },
  { '今',4,'コン:kon,キン:kin','いま:ima','now','maintenant','ahora',{'今日','きょう','kyō','today','aujourd’hui','hoy'} },
  { '生',5,'セイ:sei,ショウ:shō','い.きる:i(kiru),う.まれる:u(mareru),なま:nama','life, birth','vie, naissance','vida, nacimiento',{'先生','せんせい','sensei','teacher','professeur','profesor'} },
  { '白',5,'ハク:haku,ビャク:byaku','しろ:shiro,しろ.い:shiro(i)','white','blanc','blanco',{'白い','しろい','shiroi','white (adj.)','blanc','blanco'} },
  { '田',5,'デン:den','た:ta','rice field','rizière','arrozal',{'田中','たなか','Tanaka','Tanaka (common surname)','Tanaka (nom de famille)','Tanaka (apellido)'} },
  { '目',5,'モク:moku,ボク:boku','め:me','eye','œil','ojo',{'目薬','めぐすり','megusuri','eye drops','collyre','colirio'} },
  { '四',5,'シ:shi','よ:yo,よっ.つ:yot(tsu),よん:yon','four','quatre','cuatro',{'四月','しがつ','shigatsu','April','avril','abril'} },
  { '本',5,'ホン:hon','もと:moto','book, origin','livre, origine','libro, origen',{'日本','にほん','Nihon','Japan','Japon','Japón'} },
  { '出',5,'シュツ:shutsu','で.る:de(ru),だ.す:da(su)','to go out','sortir','salir',{'出口','でぐち','deguchi','exit','sortie','salida'} },
  { '年',6,'ネン:nen','とし:toshi','year','année','año',{'今年','ことし','kotoshi','this year','cette année','este año'} },
  { '名',6,'メイ:mei,ミョウ:myō','な:na','name','nom','nombre',{'名前','なまえ','namae','name','nom','nombre'} },
  { '休',6,'キュウ:kyū','やす.む:yasu(mu)','rest','repos','descanso',{'休み','やすみ','yasumi','holiday, rest','vacances, repos','vacaciones, descanso'} },
  { '気',6,'キ:ki,ケ:ke','','spirit, air','esprit, air','espíritu, aire',{'天気','てんき','tenki','weather','temps (météo)','tiempo (clima)'}, '气','氣','Japanese shinjitai 気 differs from both Chinese forms (simplified 气, traditional 氣).' },
  { '男',7,'ダン:dan,ナン:nan','おとこ:otoko','man','homme','hombre',{'男の子','おとこのこ','otoko no ko','boy','garçon','niño'} },
  { '見',7,'ケン:ken','み.る:mi(ru)','to see','voir','ver',{'見る','みる','miru','to see','voir','ver'}, '见','見','Japanese uses the traditional form 見.' },
  { '来',7,'ライ:rai','く.る:ku(ru)','to come','venir','venir',{'来年','らいねん','rainen','next year','l’année prochaine','el año que viene'}, '来','來','Japanese shinjitai 来 matches simplified, not traditional 來.' },
  { '車',7,'シャ:sha','くるま:kuruma','car, vehicle','voiture, véhicule','coche, vehículo',{'電車','でんしゃ','densha','train','train','tren'}, '车','車','Japanese uses the traditional form 車.' },
  { '雨',8,'ウ:u','あめ:ame','rain','pluie','lluvia',{'大雨','おおあめ','ōame','heavy rain','pluie forte','lluvia fuerte'} },
  { '金',8,'キン:kin,コン:kon','かね:kane','gold, money','or, argent','oro, dinero',{'お金','おかね','okane','money','argent','dinero'} },
  { '東',8,'トウ:tō','ひがし:higashi','east','est','este',{'東京','とうきょう','Tōkyō','Tokyo','Tokyo','Tokio'}, '东','東','Japanese uses the traditional form 東.' },
  { '学',8,'ガク:gaku','まな.ぶ:mana(bu)','to study','étudier','estudiar',{'学生','がくせい','gakusei','student','étudiant','estudiante'}, '学','學','Japanese shinjitai 学 matches simplified, not traditional 學.' },
  { '国',8,'コク:koku','くに:kuni','country','pays','país',{'外国','がいこく','gaikoku','foreign country','pays étranger','país extranjero'}, '国','國','Japanese shinjitai 国 matches simplified, not traditional 國.' },
  { '食',9,'ショク:shoku','た.べる:ta(beru),く.う:ku(u)','to eat','manger','comer',{'食べ物','たべもの','tabemono','food','nourriture','comida'}, '食','食','Same character everywhere; as a left-side component it is 飠 in Japanese/traditional but 饣 in simplified.' },
  { '電',13,'デン:den','','electricity','électricité','electricidad',{'電話','でんわ','denwa','telephone','téléphone','teléfono'}, '电','電','Japanese uses the traditional form 電.' },
  { '語',14,'ゴ:go','かた.る:kata(ru)','language, word','langue, mot','idioma, palabra',{'日本語','にほんご','nihongo','Japanese language','japonais','japonés'}, '语','語','Japanese uses the traditional form 語.' },
}

local kanji = {}
for i, r in ipairs(K) do
  local simp, trad = r[9] or r[1], r[10] or r[1]
  local e = {
    order = i, kanji = r[1], cp = string.format('U+%04X', utf8.codepoint(r[1])), jlpt = 'N5', stroke_count = r[2],
    readings = { on = R(r[3]), kun = R(r[4]) },
    meaning = { en = r[5], fr = r[6], es = r[7] },
    example = { kanji = r[8][1], kana = r[8][2], romaji = r[8][3], meaning = { en = r[8][4], fr = r[8][5], es = r[8][6] } },
    hanzi_link = {
      simplified = simp, traditional = trad,
      shinjitai_differs = (r[1] ~= simp) or (r[1] ~= trad),
      in_hanzi_starter = IN_HANZI[simp] == true,
      note = r[11] or ((simp == trad and simp == r[1]) and 'Same character in Japanese, Simplified and Traditional Chinese.' or J.null),
    },
  }
  if r[12] then e.verify = true end
  kanji[#kanji + 1] = e
end

J.order { 'meta', 'order', 'kanji', 'cp', 'jlpt', 'stroke_count', 'readings', 'on', 'kun', 'kana', 'romaji', 'meaning', 'en', 'fr', 'es',
  'example', 'hanzi_link', 'simplified', 'traditional', 'shinjitai_differs', 'in_hanzi_starter', 'note', 'verify', 'kanji_list' }
J.write(J.OUT .. 'kanji_starter.json', {
  meta = {
    language = 'ja', version = 1, level = 'JLPT N5 (unofficial lists; JLPT has published no official kanji list since 2010)',
    order = 'Ascending stroke count, numerals and pictographic components first.',
    readings = 'on = Sino-Japanese reading (katakana), kun = native reading (hiragana); "." in kana separates the okurigana, shown in parentheses in romaji.',
    romanization = 'Modified Hepburn.',
    hanzi_link = 'simplified/traditional = matching Chinese characters; shinjitai_differs = the Japanese form differs from at least one Chinese form; in_hanzi_starter = the simplified form is an entry (key: simplified) in hanzi_starter.json.',
    stroke_counts = 'Japanese school standard; usually equal to the Traditional Chinese count for the same form.',
  },
  kanji_list = kanji,
})
print('kanji_starter.json: ' .. #kanji .. ' kanji')
