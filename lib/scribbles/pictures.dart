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

/// The drawings of [library] that show the answer of [s], the best first.
List<ScribbleArt> picturesOf(ScribbleSentence s, ScribbleLibrary library) {
  if (s.task != ScribbleTask.word) return const [];
  final what = _ofItem[s.item] ?? _ofWord[s.lang]?[s.answer] ?? _ofWord[s.lang]?[s.answer.toLowerCase()];
  return [for (final id in _shows[what] ?? const <String>[]) ?library.byId[id]];
}
