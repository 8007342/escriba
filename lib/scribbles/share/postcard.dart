/// The picture of a scribble to share (`nf-share-scribble` D2): the scribble
/// laid out anew on a card, the learner's own strokes in its gap, and a foot
/// with the axolotl and the address. Made on the device; it holds nothing
/// about the learner but their writing.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter/widgets.dart';

import '../../ink/model.dart';
import '../../ink/render/brushes.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../compose.dart';
import '../doodles.dart';
import '../face.dart';
import '../library.dart';
import '../model.dart';
import '../painter.dart';
import '../spec.dart';

/// A scribble answered, as the postcard needs it.
@immutable
class WrittenScribble {
  const WrittenScribble({
    required this.sentence,
    required this.seed,
    required this.strokes,
    required this.frame,
    required this.brush,
    this.template,
    this.font,
  });

  final ScribbleSentence sentence;

  /// What the page's look was made from, and the template it had.
  final int seed;
  final String? template;

  /// Upright, in the coordinates of [frame], the box they were written in.
  final List<InkStroke> strokes;
  final LessonFrame frame;

  /// The pen as it drew them on the page.
  final Brush brush;

  /// The hand the page is written in (null: the language's usual).
  final String? font;
}

/// Where everything on the card goes.
class PostcardLayout {
  factory PostcardLayout(WrittenScribble w, ScribbleLibrary library) {
    const page = ScribblePage(Size(width, height - foot), margin: margin);
    final bare = compose(
      w.sentence,
      library,
      page,
      w.seed,
      face: ScribbleFace.of(w.sentence.lang, family: w.font),
      template: w.template,
    );
    return PostcardLayout._(w, sprinkle(bare, w.sentence, library, page: page));
  }

  PostcardLayout._(this.written, this.spec);

  static const double width = 1080, height = 1350, foot = 164, margin = 92;
  static const Size size = Size(width, height);

  final WrittenScribble written;

  /// The scribble; it ends where the foot begins.
  final ScribbleSpec spec;

  /// From the strokes' coordinates to the card's: the box they were written in
  /// comes to lie in the scribble's box and turns with it. Ink that went far
  /// over its edges is made smaller, so that it reaches no word.
  late final ({double scale, Offset from, Offset to, double angle}) ink = () {
    final f = written.frame, box = spec.box;
    var scale = math.min(box.size.height / f.height, box.size.width / f.width);
    var from = Offset(f.centerX, f.centerY);
    final seen = inked;
    if (seen != null) {
      final room = spec.reading.size;
      final reach = Size(
        2 * math.max(seen.right - from.dx, from.dx - seen.left),
        2 * math.max(seen.bottom - from.dy, from.dy - seen.top),
      );
      if (reach.width * scale > room.width || reach.height * scale > room.height) {
        from = seen.center;
        scale = math.min(scale, math.min(room.width / seen.width, room.height / seen.height));
      }
    }
    return (scale: scale, from: from, to: box.center, angle: box.angle);
  }();

  /// Around the strokes with the width of the pen, in their coordinates
  /// (null: no ink).
  late final Rect? inked = _inked();

  Rect? _inked() {
    Rect? r;
    for (final s in written.strokes) {
      if (s.cancelled) continue;
      for (final p in s.samples) {
        final dot = Rect.fromCircle(center: Offset(p.x, p.y), radius: written.brush.size / 2);
        r = r?.expandToInclude(dot) ?? dot;
      }
    }
    return r;
  }

  /// Where the point [p] of a stroke lies on the card.
  Offset place(Offset p) {
    final d = (p - ink.from) * ink.scale, c = math.cos(ink.angle), s = math.sin(ink.angle);
    return ink.to + Offset(d.dx * c - d.dy * s, d.dx * s + d.dy * c);
  }
}

/// The axolotl of the cover, packed by `tool/share/axolotl.lua`.
Future<ScribbleLibrary> loadAxolotl({AssetBundle? bundle}) async {
  final lines = Uint8List.sublistView(await (bundle ?? rootBundle).load('assets/icons/axolotl.bin'));
  return ScribbleLibrary(
    art: [
      ScribbleArt(id: _axolotl, tags: const {'axolotl'}, width: 1400, height: 1167, length: lines.length),
    ],
    templates: const [],
    lines: lines,
  );
}

const _axolotl = 'axolotl';

const String stylusLine = 'Grab a stylus!';
const String appAddress = 'https://escriba.tlatoani.net';

class PostcardPainter extends CustomPainter {
  const PostcardPainter(this.layout, this.library, {this.axolotl});

  final PostcardLayout layout;
  final ScribbleLibrary library;

  /// Null: the foot has no drawing.
  final ScribbleLibrary? axolotl;

  static const _felt = Color(0xFF26282E);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / PostcardLayout.width, size.height / PostcardLayout.height);
    canvas.clipRect(Offset.zero & PostcardLayout.size);
    _paper(canvas);
    ScribblePainter(layout.spec, library).paint(canvas, layout.spec.size);
    _ink(canvas);
    _foot(canvas);
    canvas.restore();
  }

  void _paper(Canvas canvas) {
    const page = Rect.fromLTWH(0, 0, PostcardLayout.width, PostcardLayout.height - PostcardLayout.foot);
    canvas.drawRect(Offset.zero & PostcardLayout.size, Paint()..color = NotebookPalette.paper);
    // The rules are drawn at the size of a screen's, twice as large.
    canvas
      ..save()
      ..scale(2);
    final r = layout.spec.reading;
    final half = Rect.fromCenter(center: r.center / 2, width: r.size.width / 2, height: r.size.height / 2);
    RulesPainter(spacing: 31, clearings: [RuleClearing(half, angle: r.angle)]).paint(canvas, page.size / 2);
    canvas.restore();
    canvas.drawLine(
      const Offset(PostcardLayout.margin, 0),
      Offset(PostcardLayout.margin, page.bottom),
      Paint()
        ..color = NotebookPalette.margin.withValues(alpha: 0.85)
        ..strokeWidth = 2.6,
    );
  }

  void _ink(Canvas canvas) {
    final i = layout.ink;
    canvas
      ..save()
      ..translate(i.to.dx, i.to.dy)
      ..rotate(i.angle)
      ..scale(i.scale)
      ..translate(-i.from.dx, -i.from.dy);
    for (final s in layout.written.strokes) {
      if (!s.cancelled) layout.written.brush.paintStroke(canvas, s.samples);
    }
    canvas.restore();
    // The box is not drawn, so a pencil line says where the gap was.
    final box = layout.spec.box.size, seen = layout.inked;
    final low = seen == null ? 0.0 : (seen.bottom - i.from.dy) * i.scale + 16;
    final y = math.min(math.max(low, box.height * 0.2), box.height * 0.56), half = box.width / 2;
    final line = Path();
    Hand(layout.spec.seed).line(line, Offset(-half, y), Offset(half, y), wobble: 1.6, overshoot: 0);
    canvas
      ..save()
      ..translate(i.to.dx, i.to.dy)
      ..rotate(i.angle)
      ..drawPath(line, penPaint(NotebookPalette.pencil, width: 3.6))
      ..restore();
  }

  void _foot(Canvas canvas) {
    const top = PostcardLayout.height - PostcardLayout.foot;
    const band = Rect.fromLTWH(0, top, PostcardLayout.width, PostcardLayout.foot);
    canvas.drawRect(band, Paint()..color = const Color(0xFFF1F8DD));
    final edge = Path();
    Hand(7).line(edge, const Offset(-20, top), const Offset(PostcardLayout.width + 20, top), wobble: 2);
    canvas.drawPath(edge, penPaint(_felt, width: 4));

    var x = 60.0;
    if (axolotl case final a?) {
      const h = PostcardLayout.foot - 14;
      final art = a.byId[_axolotl]!;
      canvas
        ..save()
        ..translate(44, top + 9)
        ..scale(h / art.height);
      for (final l in a.layers(_axolotl)) {
        canvas.drawPath(l.path, Paint()..color = _felt);
      }
      canvas.restore();
      x = 44 + h * art.aspect + 34;
    }
    final grab = _words(stylusLine, NotebookFonts.title, 84, _felt);
    final address = _words(appAddress, NotebookFonts.hand, 40, FeedbackInk.blue);
    // The two lines as one block in the middle of what is left.
    final wide = math.max(grab.width, address.width);
    x += math.max(0, (PostcardLayout.width - 40 - x - wide) / 2);
    grab.paint(canvas, Offset(x, top + 8));
    address.paint(canvas, Offset(x, top + 104));
    grab.dispose();
    address.dispose();
  }

  static TextPainter _words(String text, String family, double size, Color ink) => TextPainter(
    text: TextSpan(text: text, style: scribbleStyle(family, size, color: ink)),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  @override
  bool shouldRepaint(PostcardPainter old) =>
      !identical(old.layout, layout) || !identical(old.library, library) || !identical(old.axolotl, axolotl);
}

/// The card as a picture. The caller disposes of it.
Future<ui.Image> drawPostcard(WrittenScribble w, ScribbleLibrary library, {ScribbleLibrary? axolotl}) async {
  final layout = PostcardLayout(w, library);
  final recorder = ui.PictureRecorder();
  PostcardPainter(layout, library, axolotl: axolotl).paint(Canvas(recorder), PostcardLayout.size);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(PostcardLayout.width.toInt(), PostcardLayout.height.toInt());
  } finally {
    picture.dispose();
  }
}

/// [card] as a PNG that holds pixels and colours and nothing else.
Future<Uint8List> encodePostcard(ui.Image card) async {
  final data = await card.toByteData(format: ui.ImageByteFormat.png);
  if (data == null) throw StateError('no picture');
  return barePng(Uint8List.sublistView(data));
}

/// [png] without the parts that could tell more than the picture: texts,
/// times, Exif. Whatever the engine's encoder writes, only these stay.
Uint8List barePng(Uint8List png) {
  const kept = {'IHDR', 'PLTE', 'tRNS', 'IDAT', 'IEND', 'sRGB', 'gAMA', 'cHRM', 'iCCP', 'cICP', 'sBIT'};
  final view = ByteData.sublistView(png);
  final out = BytesBuilder(copy: false)..add(Uint8List.sublistView(png, 0, 8));
  for (var at = 8; at < png.length;) {
    final end = at + 12 > png.length ? at + 12 : at + 12 + view.getUint32(at);
    if (end > png.length) throw const FormatException('a broken PNG');
    if (kept.contains(String.fromCharCodes(png, at + 4, at + 8))) out.add(Uint8List.sublistView(png, at, end));
    at = end;
  }
  return out.takeBytes();
}
