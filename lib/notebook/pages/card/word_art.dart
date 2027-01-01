import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../../../scribbles/library.dart';
import 'card_theme.dart';

/// The drawing of the Scribbles that stands for an English meaning. Only
/// drawings one would name with that word: where none fits, the word stands
/// alone.
const _artOf = {
  'cat': 'cat-box', 'dog': 'dog-bath', 'sheep': 'sheep-knit', 'mouse': 'mouse-cheese', 'bear': 'bear-honey',
  'panda': 'panda-bamboo', 'whale': 'whale-tiny', 'hedgehog': 'hedgehog-balloon', 'octopus': 'octopus-cook',
  'penguin': 'penguin-scarf', 'owl': 'owl-book', 'rabbit': 'rabbit-carrot', 'duck': 'duck-boots', 'lion': 'lion-smile',
  'snail': 'snail-traveller', 'pizza': 'pizza-slice', 'tea': 'tea-glass', 'soup': 'soup-pot', 'pot': 'soup-pot',
  'cake': 'cake-candles', 'bread': 'croissant', 'croissant': 'croissant', 'bicycle': 'bicycle', 'bus': 'bus-friends',
  'train': 'train-steam', 'rocket': 'rocket-launch', 'map': 'map-pin', 'tent': 'tent-night', 'island': 'island-palm',
  'pencil': 'pencil-short', 'book': 'books-pile', 'books': 'books-pile', 'letter (mail)': 'letter-envelope',
  'telescope': 'telescope', 'microscope': 'microscope', 'astronaut': 'astronaut-float', 'planet': 'planet-ring',
  'lamp': 'light-bulb', 'money': 'piggy-bank', 'shop': 'shop-fruit', 'store': 'shop-fruit', 'clock': 'clock-alarm',
  'umbrella': 'umbrella-rain', 'rain': 'umbrella-rain', 'snow': 'land-snow', 'cactus': 'cactus-pot',
  'sunflower': 'sunflower', 'flower': 'daisy', 'house': 'house-crooked', 'home': 'house-crooked', 'bed': 'bed-messy',
  'shoe': 'trainers-pair', 'shoes': 'trainers-pair', 'sweater': 'sweater-ugly', 'yarn (wool)': 'yarn-needles',
  'yarn': 'yarn-needles', 'scissors': 'scissors-thread', 'thread': 'scissors-thread', 'goal': 'football-net',
  'football': 'football-net', 'tennis': 'tennis-racket', 'guitar': 'guitar-acoustic', 'headphones': 'headphones',
  'gift': 'gift-box', 'present': 'gift-box', 'robot': 'robot-dog', 'dragon': 'dragon-toast', 'sun': 'sun-shades',
  'moon': 'moon-sleep', 'star': 'star-one-line', 'heart': 'heart-scribbled', 'mountain': 'land-mountain',
  'bridge': 'land-bridge', 'tree': 'land-lone-tree', 'mother': 'mother-hug', 'friend': 'friends-two', 'baby': 'baby-crawl',
  'grandmother': 'grandma-cake', 'tooth': 'tooth-smile', 'telephone': 'phone-mobile', 'phone': 'phone-mobile',
  'computer': 'laptop-coffee', 'calendar': 'calendar-month', 'crown': 'crown', 'shell': 'shells-star',
  'handshake': 'handshake', 'bag': 'bag-smile', 'lighthouse': 'land-lighthouse', 'atom': 'atom-orbits',
};

/// Which drawing [card] may show now, or null. Never one that tells more
/// than the card already says: the meaning is in the question, or the word
/// itself is in sight.
String? wordArtFor(PromptCardView card) {
  switch (CardTheme.of(card)) {
    case CardTheme.meaning:
    case CardTheme.missing:
      break;
    case CardTheme.copy when card.isWord:
      break;
    default:
      return null;
  }
  final key = card.target.meaningKey.toLowerCase();
  return _artOf[key] ?? _artOf[key.split(RegExp(r'[,/(;]')).first.trim()];
}

/// One drawing of the Scribbles, in the ink of the page, as large as fits.
class WordArt extends StatefulWidget {
  const WordArt(this.id, {super.key, this.alignment = Alignment.center});

  final String id;
  final Alignment alignment;

  /// The drawings, once they have arrived. Pictures of the tests set it.
  static ScribbleLibrary? library;
  static Future<void>? _loading;

  static Future<void> _load() async {
    try {
      library = await ScribbleLibrary.load();
    } catch (_) {
      // The word is there. The next card tries again.
      _loading = null;
    }
  }

  @override
  State<WordArt> createState() => _WordArtState();
}

class _WordArtState extends State<WordArt> {
  @override
  void initState() {
    super.initState();
    if (WordArt.library == null) {
      unawaited((WordArt._loading ??= WordArt._load()).then((_) {
        if (mounted) setState(() {});
      }));
    }
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          key: const Key('word-art'),
          size: Size.infinite,
          painter: WordArt.library?.byId[widget.id] == null ? null : _ArtPainter(WordArt.library!, widget.id, widget.alignment),
        ),
      ),
    ),
  );
}

class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.library, this.id, this.alignment);

  final ScribbleLibrary library;
  final String id;
  final Alignment alignment;

  @override
  void paint(Canvas canvas, Size size) {
    final a = library.byId[id]!;
    final k = math.min(size.width / a.width, size.height / a.height);
    final at = alignment.inscribe(Size(a.width * k, a.height * k), Offset.zero & size);
    canvas
      ..save()
      ..translate(at.left, at.top)
      ..scale(k);
    for (final l in library.layers(id)) {
      final paint = Paint()..color = l.colour ?? NotebookPalette.ink.withValues(alpha: 0.94);
      if (l.pen > 0) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(l.pen, 1.1 / k)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
      }
      canvas.drawPath(l.path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.id != id || old.library != library || old.alignment != alignment;
}
