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
-- join: the letters around a gap keep their joined shapes.
local latin = { 'assets/fonts/ui/Kalam-Regular.ttf', 'assets/fonts/ui/Caveat-Bold.ttf' }
M.languages = {
  { 'en', track = 'latn-en', packs = { 'latin' }, fonts = latin },
  { 'es', track = 'latn-es', packs = { 'latin' }, fonts = latin },
  { 'fr', track = 'latn-fr', packs = { 'latin' }, fonts = latin },
  { 'ar', track = 'arab', packs = { 'arab' }, fonts = { 'assets/fonts/script/Amiri-Regular.ttf' }, reading = true },
  { 'ja', track = 'jpan', packs = { 'hira', 'kana', 'jpan-kanji' }, fonts = { 'assets/fonts/script/KleeOne-Regular.ttf' }, reading = true },
  { 'he', track = 'hebr', packs = { 'hebr' }, fonts = { 'assets/fonts/script/NotoSansHebrew-Regular.ttf' }, reading = true },
}
M.notes = latin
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
  France = { en = 'France', es = 'Francia', fr = 'France', ar = 'فرنسا', ja = 'フランス', he = 'צרפת' },
  Italy = { en = 'Italy', es = 'Italia', fr = 'Italie', ar = 'إيطاليا', ja = 'イタリア', he = 'איטליה' },
  Romania = { en = 'Romania', es = 'Rumanía', fr = 'Roumanie', ar = 'رومانيا', ja = 'ルーマニア', he = 'רומניה' },
  Germany = { en = 'Germany', es = 'Alemania', fr = 'Allemagne', ar = 'ألمانيا', ja = 'ドイツ', he = 'גרמניה' },
  Russia = { en = 'Russia', es = 'Rusia', fr = 'Russie', ar = 'روسيا', ja = 'ロシア', he = 'רוסיה' },
  Ukraine = { en = 'Ukraine', es = 'Ucrania', fr = 'Ukraine', ar = 'أوكرانيا', ja = 'ウクライナ', he = 'אוקראינה' },
  Colombia = { en = 'Colombia', es = 'Colombia', fr = 'Colombie', ar = 'كولومبيا', ja = 'コロンビア', he = 'קולומביה' },
  Spain = { en = 'Spain', es = 'España', fr = 'Espagne', ar = 'إسبانيا', ja = 'スペイン', he = 'ספרד' },
  Japan = { en = 'Japan', es = 'Japón', fr = 'Japon', ar = 'اليابان', ja = '日本', he = 'יפן' },
  Sweden = { en = 'Sweden', es = 'Suecia', fr = 'Suède', ar = 'السويد', ja = 'スウェーデン', he = 'שוודיה' },
  Switzerland = { en = 'Switzerland', es = 'Suiza', fr = 'Suisse', ar = 'سويسرا', ja = 'スイス', he = 'שווייץ' },
  ['United Arab Emirates'] = { en = 'United Arab Emirates', es = 'Emiratos', fr = 'Émirats', ar = 'الإمارات', ja = 'アラブ首長国連邦', he = 'איחוד האמירויות' },
  Chile = { en = 'Chile', es = 'Chile', fr = 'Chili', ar = 'تشيلي', ja = 'チリ', he = "צ'ילה" },
  Senegal = { en = 'Senegal', es = 'Senegal', fr = 'Sénégal', ar = 'السنغال', ja = 'セネガル', he = 'סנגל' },
  China = { en = 'China', es = 'China', fr = 'Chine', ar = 'الصين', ja = '中国', he = 'סין' },
  Greece = { en = 'Greece', es = 'Grecia', fr = 'Grèce', ar = 'اليونان', ja = 'ギリシャ', he = 'יוון' },
  ['United Kingdom'] = { en = 'United Kingdom', es = 'Reino Unido', fr = 'Royaume-Uni', ar = 'بريطانيا', ja = 'イギリス', he = 'בריטניה' },
  ['United States'] = { en = 'United States', es = 'Estados Unidos', fr = 'États-Unis', ar = 'الولايات المتحدة', ja = 'アメリカ', he = 'ארצות הברית' },
  Canada = { en = 'Canada', es = 'Canadá', fr = 'Canada', ar = 'كندا', ja = 'カナダ', he = 'קנדה' },
  ['North Macedonia'] = { en = 'North Macedonia', es = 'Macedonia del Norte', fr = 'Macédoine du Nord', ar = 'مقدونيا', ja = '北マケドニア', he = 'מקדוניה' },
  Morocco = { en = 'Morocco', es = 'Marruecos', fr = 'Maroc', ar = 'المغرب', ja = 'モロッコ', he = 'מרוקו' },
  Tunisia = { en = 'Tunisia', es = 'Túnez', fr = 'Tunisie', ar = 'تونس', ja = 'チュニジア', he = 'תוניסיה' },
  Israel = { en = 'Israel', es = 'Israel', fr = 'Israël', ar = 'إسرائيل', ja = 'イスラエル', he = 'ישראל' },
  India = { en = 'India', es = 'India', fr = 'Inde', ar = 'الهند', ja = 'インド', he = 'הודו' },
  ['South Korea'] = { en = 'South Korea', es = 'Corea del Sur', fr = 'Corée du Sud', ar = 'كوريا الجنوبية', ja = '韓国', he = 'דרום קוריאה' },
  ['South Africa'] = { en = 'South Africa', es = 'Sudáfrica', fr = 'Afrique du Sud', ar = 'جنوب أفريقيا', ja = '南アフリカ', he = 'דרום אפריקה' },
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
