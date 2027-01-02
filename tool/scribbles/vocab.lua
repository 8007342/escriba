-- What the build step knows besides the writers' and the artist's files.
local M = {}

-- The ten topics Scribbles brings to the Languages page, in their order.
M.topics = {
  { 'chemistry', 'Chemistry', 'Química', 'Chimie' },
  { 'physics', 'Physics', 'Física', 'Physique' },
  { 'biology', 'Biology', 'Biología', 'Biologie' },
  { 'countries', 'Countries', 'Países', 'Pays' },
  { 'business', 'Business', 'Negocios', 'Affaires' },
  { 'technology', 'Technology', 'Tecnología', 'Technologie' },
  { 'money_shopping', 'Money & shopping', 'Dinero y compras', 'Argent et achats' },
  { 'art_books', 'Art & books', 'Arte y libros', 'Art et livres' },
  { 'holidays', 'Celebrations', 'Fiestas', 'Fêtes' },
  { 'sea', 'The sea', 'El mar', 'La mer' },
}

-- packs: where a letter's item may come from. fonts: what the page is written
-- with, `notes` what its hint notes are (their meanings are in Latin letters).
-- How its words behave (text.lua reads it):
--   before        what is written joined before a word ("the", "and")
--   after         what is written joined behind a word: a plural, a particle
--   joins         what else may stand joined behind a gap: a verb made of a noun
--   agglutinates  several of `after` may follow each other
--   solid         no spaces between words; a single character between these two
--                 codes says nothing by itself
local plural = { 's', 'es' }
local particles = {} -- of Korean
for w in ([[은 는 이 가 을 를 에 에서 에게 한테 께 께서 의 도 만 로 으로 와 과 랑 이랑 하고 부터 까지 보다 처럼 마다 밖에 들 나 이나
  이다 다 였다 이었다 입니다 이에요 예요 이야 야 아 이요 요 라고 이라고 이고 고 라서 이라서]]):gmatch('%S+') do particles[#particles + 1] = w end
local latin = { 'assets/fonts/ui/Kalam-Regular.ttf', 'assets/fonts/ui/Caveat-Bold.ttf' }
M.languages = {
  { 'en', track = 'latn-en', packs = { 'latin' }, fonts = latin, after = plural },
  { 'es', track = 'latn-es', packs = { 'latin' }, fonts = latin, after = plural },
  { 'fr', track = 'latn-fr', packs = { 'latin' }, fonts = latin, after = plural },
  { 'ar', track = 'arab', packs = { 'arab' }, fonts = { 'assets/fonts/script/Amiri-Regular.ttf' }, reading = true,
    before = { 'ال', 'و', 'ف', 'ب', 'ك', 'ل', 'وال', 'بال', 'لل', 'فال', 'كال' } },
  { 'ja', track = 'jpan', packs = { 'hira', 'kana', 'jpan-kanji' }, fonts = { 'assets/fonts/script/KleeOne-Regular.ttf' }, reading = true,
    solid = { 0x3040, 0x30FF } },
  { 'he', track = 'hebr', packs = { 'hebr' }, fonts = { 'assets/fonts/script/NotoSansHebrew-Regular.ttf' }, reading = true,
    before = { 'ה', 'ו', 'ב', 'ל', 'מ', 'ש', 'כ', 'וה', 'שה', 'מה', 'כש' } },
  { 'ko', track = 'hang', packs = { 'hang-ko' }, fonts = { 'assets/fonts/script/GowunDodum-Regular.ttf' }, reading = true,
    after = particles, agglutinates = true,
    joins = { '이면', '이라는', '인', '해', '해요', '해야지', '한', '하다', '하는', '드립니다', '드리겠습니다' } },
}
M.notes = latin

-- The numbers of sentences and of further gaps, each below `most`: the app adds
-- 4096 for a wider gap and 8192 for a whole sentence (lib/scribbles/steps.dart).
M.most, M.gapsFrom = 4096, 12288
-- In <lang>.<part>.jsonl the ids of each topic begin here.
M.partsFrom = 101
M.glosses = { 'en', 'es', 'fr' }

-- What the app draws by itself (lib/scribbles/props.dart), by tag.
M.props = { 'question', 'calendar', 'musical note', 'cloud', 'list', 'exclamation' }

-- The writers' words for a drawing → the artist's.
M.alias = {}
for to, from in pairs {
  question = 'question-mark puzzled-face thinking-face',
  cloud = 'clouds',
  list = 'clipboard notepad check-mark',
  ['musical note'] = 'music-note music-notes notes',
  see = 'magnifier magnifying-glass eyes',
  people = 'stick-figure man woman boy girl children girls child waving-hand',
  computer = 'laptop',
  agreement = 'handshake',
  telephone = 'phone headset',
  message = 'letter email mail parcel postman stamp',
  happy = 'wink funny-face laughing-face smiley blush blushing-face',
  friend = 'two-friends friends neighbour',
  shop = 'signboard market-stall shopping-bag',
  market = 'market-stall fruit-basket',
  bag = 'backpack school-bag',
  sleep = 'zzz sleepy-face pillow yawn hammock pyjamas',
  travel = 'plane passport ticket',
  suitcase = 'luggage',
  glass = 'bottle jug teacup',
  tea = 'teacup teapot kettle steam',
  coffee = 'coffee-cup',
  snow = 'snowflake ice',
  weather = 'thermometer rainbow',
  rain = 'drop puddle raincoat splash',
  cook = 'chef frying-pan pan spices whisk blender',
  pot = 'pan stew kettle',
  flask = 'beaker test-tube chemist',
  science = 'test-tube chemist periodic-table',
  mountain = 'hill volcano cave',
  bamboo = 'reeds',
  tree = 'forest wood logs',
  sad = 'sad-face tears tear',
  angry = 'angry-face',
  surprise = 'scared-face',
  birthday = 'party-hat wedding-cake',
  party = 'party-hat balloons garland',
  ['flag garland'] = 'garland',
  balloon = 'balloons',
  clock = 'alarm-clock stopwatch watch',
  idea = 'light-bulb lightbulb',
  grandmother = 'grandma granny',
  street = 'road',
  coin = 'coins wallet purse price-tag',
  money = 'wallet coins price-tag',
  piano = 'keyboard-instrument',
  guitar = 'violin',
  music = 'drum trumpet flute violin saxophone record-player singer microphone',
  voice = 'microphone singer whisper',
  sport = 'running-figure runner medal finish-line dumbbell muscle whistle',
  win = 'medal finish-line',
  run = 'running-figure runner',
  shoe = 'running-shoe',
  boots = 'mittens',
  office = 'tie desk printer boss meeting',
  report = 'clipboard chart',
  business = 'tie boss',
  weight = 'scales scale',
  bath = 'towel shower goggles bucket pool',
  garden = 'spade watering-can gardener shovel flowerpot plant-pot farmer worm caterpillar bench',
  wheelbarrow = 'spade shovel',
  plant = 'plant-pot flowerpot petal vase wheat',
  cactus = 'flowerpot',
  flower = 'petal vase rose',
  desert = 'camel pyramid',
  beach = 'palm-tree sandcastle seagull',
  island = 'palm-tree',
  boat = 'ship sailboat paper-boat diver',
  sea = 'ship fish seagull seahorse',
  astronaut = 'space-suit',
  rocket = 'spaceship',
  light = 'lamp sunrise sunset',
  sun = 'sunrise sunset',
  bread = 'sandwich toast bun baker dough wheat flour',
  food = 'sandwich tomato potato salad plate noodles sushi',
  noodles = 'spaghetti',
  pasta = 'noodles',
  bowl = 'soup-bowl salad',
  cake = 'birthday-cake doughnut cookie cookies',
  vegetable = 'tomato potato cabbage lettuce salad courgette radish',
  fruit = 'banana strawberry pear cherry orange',
  sugar = 'salt candy sweets',
  medicine = 'stethoscope',
  doctor = 'stethoscope vet',
  picture = 'drawing',
  paint = 'drawing crayon',
  photo = 'album',
  read = 'poem-book glasses library',
  school = 'blackboard teacher eraser chalk ruler exam',
  pencil = 'eraser red-pen ruler crayon',
  door = 'gate',
  house = 'home cottage farm village building',
  bed = 'blanket',
  needle = 'needles',
  yarn = 'sock socks gloves mittens',
  sweater = 'coat shirt',
  king = 'castle',
  robot = 'printer',
  electricity = 'plug battery cable',
  button = 'switch',
  tooth = 'toothbrush teeth',
  mouth = 'tongue teeth',
  hand = 'finger glove hand-up',
  walk = 'footprints foot feet stairs',
  duck = 'goose',
  sheep = 'goat shepherd',
  spider = 'spiderweb',
  cheese = 'milk cow',
  planet = 'globe-planet',
  map = 'compass signpost',
  bus = 'car taxi van truck tram bus-stop',
  bicycle = 'wheel',
  train = 'metro station',
  thread = 'button',
  scissors = 'comb',
  paperclip = 'paper-clip',
} do
  for w in from:gmatch('%S+') do
    w = w:gsub('%-', ' ')
    M.alias[w] = M.alias[w] or {}
    table.insert(M.alias[w], to)
  end
end
for _, l in pairs(M.alias) do table.sort(l) end

-- The countries that have a flag, as each language writes them. A sentence that
-- names one gets its flag; one that asks for it never does.
M.countries = {
  France = { en = 'France', es = 'Francia', fr = 'France', ar = 'فرنسا', ja = 'フランス', he = 'צרפת', ko = '프랑스' },
  Italy = { en = 'Italy', es = 'Italia', fr = 'Italie', ar = 'إيطاليا', ja = 'イタリア', he = 'איטליה', ko = '이탈리아' },
  Romania = { en = 'Romania', es = 'Rumanía', fr = 'Roumanie', ar = 'رومانيا', ja = 'ルーマニア', he = 'רומניה', ko = '루마니아' },
  Germany = { en = 'Germany', es = 'Alemania', fr = 'Allemagne', ar = 'ألمانيا', ja = 'ドイツ', he = 'גרמניה', ko = '독일' },
  Russia = { en = 'Russia', es = 'Rusia', fr = 'Russie', ar = 'روسيا', ja = 'ロシア', he = 'רוסיה', ko = '러시아' },
  Ukraine = { en = 'Ukraine', es = 'Ucrania', fr = 'Ukraine', ar = 'أوكرانيا', ja = 'ウクライナ', he = 'אוקראינה', ko = '우크라이나' },
  Colombia = { en = 'Colombia', es = 'Colombia', fr = 'Colombie', ar = 'كولومبيا', ja = 'コロンビア', he = 'קולומביה', ko = '콜롬비아' },
  Spain = { en = 'Spain', es = 'España', fr = 'Espagne', ar = 'إسبانيا', ja = 'スペイン', he = 'ספרד', ko = '스페인' },
  Japan = { en = 'Japan', es = 'Japón', fr = 'Japon', ar = 'اليابان', ja = '日本', he = 'יפן', ko = '일본' },
  Sweden = { en = 'Sweden', es = 'Suecia', fr = 'Suède', ar = 'السويد', ja = 'スウェーデン', he = 'שוודיה', ko = '스웨덴' },
  Switzerland = { en = 'Switzerland', es = 'Suiza', fr = 'Suisse', ar = 'سويسرا', ja = 'スイス', he = 'שווייץ', ko = '스위스' },
  ['United Arab Emirates'] = { en = 'United Arab Emirates', es = 'Emiratos', fr = 'Émirats', ar = 'الإمارات', ja = 'アラブ首長国連邦', he = 'איחוד האמירויות', ko = '아랍에미리트' },
  Chile = { en = 'Chile', es = 'Chile', fr = 'Chili', ar = 'تشيلي', ja = 'チリ', he = "צ'ילה", ko = '칠레' },
  Senegal = { en = 'Senegal', es = 'Senegal', fr = 'Sénégal', ar = 'السنغال', ja = 'セネガル', he = 'סנגל', ko = '세네갈' },
  China = { en = 'China', es = 'China', fr = 'Chine', ar = 'الصين', ja = '中国', he = 'סין', ko = '중국' },
  Greece = { en = 'Greece', es = 'Grecia', fr = 'Grèce', ar = 'اليونان', ja = 'ギリシャ', he = 'יוון', ko = '그리스' },
  ['United Kingdom'] = { en = 'United Kingdom', es = 'Reino Unido', fr = 'Royaume-Uni', ar = 'بريطانيا', ja = 'イギリス', he = 'בריטניה', ko = '영국' },
  ['United States'] = { en = 'United States', es = 'Estados Unidos', fr = 'États-Unis', ar = 'الولايات المتحدة', ja = 'アメリカ', he = 'ארצות הברית', ko = '미국' },
  Canada = { en = 'Canada', es = 'Canadá', fr = 'Canada', ar = 'كندا', ja = 'カナダ', he = 'קנדה', ko = '캐나다' },
  ['North Macedonia'] = { en = 'North Macedonia', es = 'Macedonia del Norte', fr = 'Macédoine du Nord', ar = 'مقدونيا', ja = '北マケドニア', he = 'מקדוניה', ko = '북마케도니아' },
  Morocco = { en = 'Morocco', es = 'Marruecos', fr = 'Maroc', ar = 'المغرب', ja = 'モロッコ', he = 'מרוקו', ko = '모로코' },
  Tunisia = { en = 'Tunisia', es = 'Túnez', fr = 'Tunisie', ar = 'تونس', ja = 'チュニジア', he = 'תוניסיה', ko = '튀니지' },
  Israel = { en = 'Israel', es = 'Israel', fr = 'Israël', ar = 'إسرائيل', ja = 'イスラエル', he = 'ישראל', ko = '이스라엘' },
  India = { en = 'India', es = 'India', fr = 'Inde', ar = 'الهند', ja = 'インド', he = 'הודו', ko = '인도' },
  ['South Korea'] = { en = 'South Korea', es = 'Corea del Sur', fr = 'Corée du Sud', ar = 'كوريا الجنوبية', ja = '韓国', he = 'דרום קוריאה', ko = '한국' },
  ['South Africa'] = { en = 'South Africa', es = 'Sudáfrica', fr = 'Afrique du Sud', ar = 'جنوب أفريقيا', ja = '南アフリカ', he = 'דרום אפריקה', ko = '남아프리카 공화국' },
}

M.kinds = { 'reminder', 'list', 'recipe', 'fact', 'joke', 'pun', 'riddle', 'tongue_twister', 'proverb', 'saying', 'haiku',
  'poem', 'dialogue', 'email', 'sign', 'diary' }
M.moods = { 'funny', 'calm', 'warm', 'excited', 'serious', 'poetic' }

-- Topic words that are not practised in a language, by id.
M.untaught = {
  -- جزيء: its last letter reaches below the writing box.
  ar = { ['chemistry.molecule'] = true },
}

return M
