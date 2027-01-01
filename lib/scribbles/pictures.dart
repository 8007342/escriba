/// Which drawings show the word a scribble asks for (`r2-scribbles` D7): the
/// last hint, one picture among others. The `avoid` tags of the sentences keep
/// drawings away for many weaker reasons ("eat" for garlic), so what really
/// shows the word is listed here.
library;

import 'library.dart';
import 'model.dart';

/// Things and the drawings that show them.
const Map<String, List<String>> _shows = {
  'cat': ['cat-box', 'cat-yarn'], 'dog': ['dog-bath'], 'sheep': ['sheep-knit'], 'mouse': ['mouse-cheese'], //
  'bear': ['bear-honey'], 'panda': ['panda-bamboo'], 'whale': ['whale-tiny'], 'octopus': ['octopus-cook'], 'owl': ['owl-book'],
  'duck': ['duck-boots'], 'lion': ['lion-smile'], 'dragon': ['dragon-toast'], 'snail': ['snail-traveller'],
  'penguin': ['penguin-scarf'], 'rabbit': ['rabbit-carrot'], 'hedgehog': ['hedgehog-balloon'],
  'honey': ['bear-honey'], 'carrot': ['rabbit-carrot'], 'fruit': ['shop-fruit'], 'pizza': ['pizza-slice'], 'tea': ['tea-glass'],
  'soup': ['soup-pot'], 'pot': ['soup-pot'], 'cake': ['cake-candles'], 'coffee': ['laptop-coffee'],
  'house': ['house-crooked'], 'bed': ['bed-messy'], 'clock': ['clock-alarm'], 'lamp': ['light-bulb'], 'umbrella': ['umbrella-rain'],
  'tooth': ['tooth-smile'], 'heart': ['heart-scribbled'], 'hearts': ['hearts-floating'], 'eyes': ['eyes-peek'], 'smile': ['smiley'],
  'baby': ['baby-crawl'], 'mother': ['mother-hug'], 'grandmother': ['grandma-cake'],
  'tree': ['land-lone-tree'], 'mountain': ['land-mountain'], 'branch': ['land-branch'], 'island': ['island-palm'], 'bridge': ['land-bridge'],
  'bamboo': ['land-bamboo', 'panda-bamboo'], 'sunflower': ['sunflower'], 'cactus': ['cactus-pot'],
  'moon': ['moon-sleep'], 'sun': ['sun-shades'], 'star': ['star-puffy'], 'stars': ['stars-shower'], 'planet': ['planet-ring'],
  'globe': ['globe-stand'], 'rocket': ['rocket-launch'], 'night': ['tent-night'],
  'snow': ['land-snow'], 'rain': ['umbrella-rain', 'land-roof-rain'],
  'yarn': ['yarn-needles', 'cat-yarn'], 'sweater': ['sweater-ugly'], 'scissors': ['scissors-thread'], 'thread': ['scissors-thread'],
  'scarf': ['penguin-scarf'], 'boots': ['duck-boots'], 'bag': ['bag-smile'],
  'book': ['owl-book', 'books-pile'], 'pencil': ['pencil-short'], 'envelope': ['letter-envelope'], 'map': ['map-pin'],
  'gift': ['gift-box'], 'piano': ['cat-piano'], 'guitar': ['guitar-acoustic'], 'football': ['football-net'], 'bicycle': ['bicycle'],
  'train': ['train-steam'], 'bus': ['bus-friends'], 'lighthouse': ['land-lighthouse'], 'robot': ['robot-dog'],
};

/// By the topic word asked for.
const Map<String, String> _ofItem = {
  'animals.cat': 'cat', 'animals.dog': 'dog', 'animals.sheep': 'sheep', 'animals.mouse': 'mouse', 'animals.bear': 'bear', //
  'animals.lion': 'lion', 'animals.duck': 'duck', 'animals.rabbit': 'rabbit', 'world.panda': 'panda', 'sea.whale': 'whale',
  'sea.octopus': 'octopus', 'gardening.fruit': 'fruit', 'food.fruit': 'fruit', 'world.pizza': 'pizza', 'food.tea': 'tea', 'world.tea': 'tea',
  'food.soup': 'soup', 'cooking.pot': 'pot', 'holidays.cake': 'cake', 'world.coffee': 'coffee', 'food.coffee': 'coffee',
  'home.house': 'house', 'home.bed': 'bed', 'home.lamp': 'lamp', 'weather.umbrella': 'umbrella', 'body_health.tooth': 'tooth',
  'body_health.heart': 'heart', 'people_family.baby': 'baby', 'people_family.mother': 'mother', 'people_family.grandmother': 'grandmother',
  'nature.tree': 'tree', 'nature.mountain': 'mountain', 'countries.island': 'island', 'travel_places.bridge': 'bridge',
  'nature.moon': 'moon', 'nature.sun': 'sun', 'nature.star': 'star', 'astronomy.planet': 'planet', 'astronomy.earth': 'globe',
  'astronomy.rocket': 'rocket', 'time_calendar.night': 'night', 'weather.snow': 'snow', 'weather.rain': 'rain',
  'crochet_knitting.yarn': 'yarn', 'crochet_knitting.sweater': 'sweater', 'crochet_knitting.scissors': 'scissors',
  'crochet_knitting.thread': 'thread', 'clothing.scarf': 'scarf', 'school_science.book': 'book', 'school_science.pen': 'pencil',
  'school_science.pencil': 'pencil', 'art_books.letter_written_message': 'envelope', 'travel_places.map': 'map', 'holidays.gift': 'gift',
  'music.piano': 'piano', 'music.guitar': 'guitar', 'sports.football': 'football', 'sports.bicycle': 'bicycle',
  'travel_places.train': 'train', 'travel_places.bus': 'bus', 'world.robot': 'robot', 'physics.light': 'lamp',
};

/// By the answer itself, for words no topic teaches as they stand.
const Map<String, Map<String, String>> _ofWord = {
  'en': {
    'cake': 'cake', 'honey': 'honey', 'houses': 'house', 'home': 'house', 'teeth': 'tooth', 'cats': 'cat', 'hearts': 'hearts', //
    'islands': 'island', 'broth': 'soup', 'pencil': 'pencil', 'smile': 'smile', 'boots': 'boots', 'ducks': 'duck', 'bag': 'bag',
    'carrot': 'carrot', 'bamboo': 'bamboo', 'jumper': 'sweater', 'stars': 'stars', 'lamps': 'lamp',
  },
  'es': {
    'abuela': 'grandmother', 'miel': 'honey', 'reloj': 'clock', 'dientes': 'tooth', 'ojos': 'eyes', 'ramas': 'branch', //
    'estrellas': 'stars', 'lápiz': 'pencil', 'sobres': 'envelope', 'pulpo': 'octopus', 'faro': 'lighthouse', 'pino': 'tree',
  },
  'fr': {
    'dent': 'tooth', 'dents': 'tooth', 'gâteau': 'cake', 'hibou': 'owl', 'moutons': 'sheep', 'canard': 'duck', 'nuits': 'night', //
    'réveil': 'clock', 'fusée': 'rocket', 'îles': 'island', 'dragon': 'dragon', 'maillot': 'sweater',
  },
  'ar': {
    'الأسد': 'lion', 'الدار': 'house', 'الجبل': 'mountain', 'كلبي': 'dog', 'قلوب': 'hearts', 'البومة': 'owl', 'حقيبة': 'bag', //
    'المنبه': 'clock', 'الخريطة': 'map', 'المطر': 'rain', 'الثلج': 'snow', 'دراجتي': 'bicycle', 'الحافلة': 'bus', 'القمر': 'moon',
    'الشمس': 'sun', 'الخيزران': 'bamboo', 'ابتسامة': 'smile', 'الضوء': 'lamp', 'الحوت': 'whale',
  },
  'ja': {
    'いぬ': 'dog', 'ささ': 'bamboo', 'たこ': 'octopus', 'とけい': 'clock', '赤ちゃん': 'baby', 'にんじん': 'carrot', '灯台': 'lighthouse', //
    '心ぞう': 'heart', '石橋': 'bridge', '春雨': 'rain', 'あめ': 'rain', '本': 'book', '北極星': 'star', '光': 'lamp',
  },
  'ko': {'고슴도치': 'hedgehog', '책': 'book', '웃음': 'smile'},
  'he': {
    'העץ': 'tree', 'השיניים': 'tooth', 'כוכבים': 'stars', 'שעון': 'clock', 'הקפה': 'coffee', 'החיוך': 'smile', 'מתנה': 'gift', //
    'השמש': 'sun', 'הלב': 'heart', 'מגף': 'boots', 'חמניות': 'sunflower', 'הסיפור': 'book',
  },
};

/// Answers no topic teaches as they stand → a name of a small drawing.
/// `-`: none, though one has that name in another sense.
const Map<String, Map<String, String>> _names = {
  'en': {
    'rings': '-', 'degrees': '-', 'hours': 'clock', 'gold': 'coins', 'bulbs': '-', 'waved': 'waving', 'cloud': 'cloud', 'weed': 'dandelion', 'paid': 'coins', 'bright': 'sun', 'altitude': 'mountains',
  },
  'es': {
    'pera': 'pear', 'naranja': 'orange', 'ajo': 'garlic', 'aguacate': 'avocado', 'llaves': 'key', 'huesos': 'bone', 'lengua': 'tongue', 'gallina': 'hen', 'araña': 'spider', 'tigres': 'tiger', 'pies': 'foot', 'cinturón': 'belt', 'amanece': 'sunrise', 'verano': 'summer', 'Roma': 'colosseum', 'flautas': 'flute', 'panadero': 'bread', 'bombero': 'firefighter', 'zapatos': 'shoe', 'cascabel': 'bell', 'goma': 'eraser', 'imanes': 'magnet', 'risa': 'laugh', 'lombriz': 'worm', 'cebolla': 'onion', 'lechugas': 'lettuce', 'vientos': 'wind', 'agujas': 'needle', 'navaja': 'knife', 'duerme': 'sleep', 'copo': 'snowflake', 'platos': 'plate', 'tortilla': 'omelette', 'madera': 'wood', 'escalera': 'stairs', 'toalla': 'towel', 'imán': 'magnet', 'rana': 'frog', 'celular': 'mobile', 'abeja': 'bee', 'Italia': 'pisa', 'águila': 'eagle', 'volcán': 'volcano', 'carro': 'car', 'velas': 'candle', 'uvas': 'grape', 'basura': 'rubbish', 'marea': 'wave', 'olmo': 'tree',
  },
  'fr': {
    'œufs': 'egg', 'kiwi': 'kiwi', 'omelette': 'omelette', 'crêpes': 'pancakes', 'dessert': 'pudding', 'pleurer': 'cry', 'pouce': 'thumb', 'oreilles': 'ear', 'hirondelle': 'swallow', 'caravane': 'caravan', 'éléphant': 'elephant', 'ceinture': 'belt', 'nuages': 'cloud', 'bateaux': 'boat', 'Rome': 'colosseum', 'chandelle': 'candle', 'boulanger': 'bread', 'pompier': 'firefighter', 'courant': 'socket', 'dors': 'sleep', 'larmes': 'tears', 'papillons': 'butterfly', 'papillon': 'butterfly', 'éclair': 'lightning', 'arroser': 'watering can', 'langue': 'tongue', 'épines': 'thorns', 'coccinelle': 'ladybird', 'oignons': 'onion', 'aiguilles': 'needle', 'bois': 'wood', 'filet': 'net', 'anneaux': 'ring', 'filante': 'shooting star', 'tube': 'test tube', 'racines': 'root', 'poussin': 'chick', 'feuilles': 'leaf', 'plante': 'plant', 'tour': 'eiffel', 'Italie': 'pisa', 'pyramides': 'pyramid', 'kangourou': 'kangaroo', 'satellites': 'satellite', 'ticket': 'ticket', 'rivières': 'river', 'yeux': 'eye', 'or': 'coins', 'pages': 'page', 'bougies': 'candle', 'Noël': 'christmas', 'crabe': 'crab', 'feu': 'fire', 'voiles': 'sail', 'goutte': 'drop', 'salades': 'salad', 'serviette': 'towel', 'boule': 'ball', 'heures': 'clock', 'samedi': 'calendar', 'jeudis': 'calendar', 'février': 'calendar', 'jours': 'calendar', 'tirelire': 'coins', 'euros': 'coins', 'gagné': 'winner', 'lune': 'moon', 'épineux': 'thorns', 'dent': 'tooth',
  },
  'ar': {
    'البصلة': 'onion', 'العنب': 'grape', 'نباتا': 'plant', 'فنجان': 'cup', 'الفم': 'mouth', 'حامض': 'lemon', 'بيضا': 'egg', 'الكرسي': 'chair', 'المفتاح': 'key', 'النوم': 'sleep', 'القفل': 'lock', 'المشط': 'comb', 'العينان': 'eye', 'النهر': 'river', 'العشب': 'grass', 'الخريف': 'autumn', 'قطرة': 'drop', 'السلحفاة': 'tortoise', 'غزال': 'deer', 'ببغاء': 'parrot', 'النافذة': 'window', 'الربيع': 'spring', 'الطريق': 'road', 'الإطفاء': 'firefighter', 'الخباز': 'bread', 'حزينة': 'sad', 'مياو': 'cat', 'القفاز': 'glove', 'الرياح': 'wind', 'الرعد': 'thunder', 'الضباب': 'fog', 'نظارة': 'glasses', 'البذرة': 'seed', 'أشواكه': 'thorns', 'الصوف': 'sheep', 'الإبرة': 'needle', 'جوارب': 'sock', 'بالملعقة': 'spoon', 'الفرن': 'oven', 'فيلما': 'film', 'بخار': 'steam', 'الذهب': 'coins', 'بركان': 'volcano', 'التجربة': 'experiment', 'المرآة': 'mirror', 'جذورها': 'root', 'الفراشة': 'butterfly', 'العظام': 'bone', 'باريس': 'eiffel', 'مصر': 'pyramid', 'بيزا': 'pisa', 'إيطاليا': 'colosseum', 'الكركديه': 'hibiscus', 'كنغر': 'kangaroo', 'جواز': 'passport', 'رسالة': 'letter (mail)', 'النقود': 'money', 'قصة': 'book', 'الحلوى': 'sweets', 'فرحا': 'happy', 'الموجة': 'wave', 'الصدفة': 'shell', 'فيروسا': 'virus', 'يديك': 'hand', 'الوقت': 'clock', 'الحظ': 'luck', 'بالماء': 'water', 'يطير': 'bird', 'أرغفة': 'bread', 'ألوان': 'rainbow', 'المكتبة': 'books',
  },
  'ja': {
    'パパイヤ': 'papaya', 'いちご': 'strawberry', 'フライパン': 'frying', '柿': 'persimmon', 'だんご': 'dango', 'みかん': 'orange', 'ぞう': 'elephant', 'イルカ': 'dolphin', 'にわとり': 'hen', 'かえる': 'frog', '蛙': 'frog', 'さる': 'monkey', '鷹': 'hawk', '小判': 'coins', '道': 'road', '七色': 'rainbow', '時': 'clock', '消防士': 'firefighter', '歯医者': 'dentist', '筆': 'brush', 'なみだ': 'tears', '笑う': 'laugh', '晴れ': 'sun', '梨': 'pear', 'てんとう虫': 'ladybird', 'あみ': 'needles', 'ニャー': 'cat', '玉ねぎ': 'onion', 'ハンマー': 'hammer', 'スキー': 'ski', '実験': 'experiment', 'ひよこ': 'chick', 'タツノオトシゴ': 'seahorse', 'エジプト': 'pyramid', 'イタリア': 'pisa', '夏': 'summer', 'ベル': 'bell', 'マウス': 'mouse (computer)', '衛星': 'satellite', 'ちょきん': 'coins', '金魚': 'goldfish', 'かに': 'crab', '森': 'forest', '寒さ': 'snowflake', 'ふろ': 'bath', '鯛': 'fish', '波': 'wave',
  },
  'he': {
    'ענב': 'grape', 'בסל': 'basket', 'הגרב': 'sock', 'הרגל': 'foot', 'התרופה': 'medicine', 'היער': 'forest', 'יער': 'forest', 'הציפור': 'bird', 'צב': 'tortoise', 'זרועות': 'octopus', 'האף': 'nose', 'חגורה': 'belt', 'טיפה': 'drop', 'הדרך': 'road', 'מכוניות': 'car', 'הבוקר': 'sunrise', 'האופה': 'bread', 'מחברת': 'notebook', 'האהבה': 'heart', 'גרביים': 'sock', 'הדלת': 'door', 'הסערה': 'storm', 'סופה': 'storm', 'ישן': 'sleep', 'תמונות': 'photo', 'התמונות': 'photos', 'ביצים': 'eggs', 'לבכות': 'cry', 'טבעות': 'ring', 'כוכבי': 'star', 'בועות': 'bubbles', 'פריז': 'eiffel', 'איטליה': 'pisa', 'מקלות': 'chopsticks', 'הדרכון': 'passport', 'זהב': 'coins', 'הזמן': 'clock', 'זמן': 'clock', 'צוחקים': 'laugh', 'סבתא': 'grandmother', 'המפתח': 'key',
  },
  'ko': {
    '수박': 'watermelon', '콩': 'beans', '고추': 'hot pepper', '냉장고': 'fridge', '계단': 'stairs', '화산': 'volcano', '바위': 'stone', '코끼리': 'elephant', '거북': 'tortoise', '호랑이': 'tiger', '우물': 'well', '닭': 'hen', '다람쥐': 'squirrel', '사공': 'oars', '소방관': 'firefighter', '눈물': 'tears', '슬픔': 'sad', '여름': 'summer', '번개': 'lightning', '읽어': 'read', '지렁이': 'worm', '봄': 'spring', '일등': 'medal', '토성': 'saturn', '배달': 'delivery', '실험': 'experiment', '파리': 'eiffel', '이탈리아': 'pisa', '이집트': 'pyramid', '마이크': 'microphone', '게': 'crab', '물': 'water', '불꽃': 'fireworks', '잘 자': 'sleep', '목요일': 'calendar',
  },
};

/// The small drawings that show it: by the word a topic teaches, or by their
/// English name.
List<ScribbleArt> smallPicturesOf(ScribbleSentence s, ScribbleLibrary library) {
  final name = s.item != null ? null : _names[s.lang]?[s.answer] ?? _names[s.lang]?[s.answer.toLowerCase()] ?? (s.lang == 'en' ? s.answer.toLowerCase() : null);
  return [
    for (final a in library.accents)
      if (a.group != 'borders' && (s.item != null ? a.spoils.contains(s.item) : name != null && (a.names.contains(name) || a.id == name))) a,
  ];
}

/// The drawings of [library] that show the answer of [s], the best first.
List<ScribbleArt> picturesOf(ScribbleSentence s, ScribbleLibrary library) {
  if (s.task != ScribbleTask.word) return const [];
  final what = _ofItem[s.item] ?? _ofWord[s.lang]?[s.answer] ?? _ofWord[s.lang]?[s.answer.toLowerCase()];
  final small = smallPicturesOf(s, library);
  return [for (final id in _shows[what] ?? const <String>[]) ?library.byId[id], ...small];
}
