/// The drawings and templates as the app holds them. Nothing here parses SVG:
/// the build step packed each drawing's lines as numbers.
library;

import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'model.dart';

const String scribbleAssets = 'assets/scribbles';

/// Lines of one colour.
class ArtLayer {
  const ArtLayer(this.path, this.colour, this.pen);

  final Path path;

  /// Null: the ink of the page.
  final Color? colour;

  /// The width of the pen, in the drawing's units; 0 for a filled shape.
  final double pen;
}

class ScribbleLibrary {
  ScribbleLibrary({required this.art, required this.templates, required this.lines, this.accents = const [], this.kept = 64})
    : byId = {for (final a in accents) a.id: a, for (final a in art) a.id: a};

  factory ScribbleLibrary.parse({required String art, required String templates, required Uint8List lines}) {
    final j = jsonDecode(art) as Map;
    var at = j['from'] as int? ?? 0;
    return ScribbleLibrary(
      art: [for (final a in j['art'] as List) ScribbleArt.fromJson((a as Map).cast())],
      accents: [
        for (final r in j['accents'] as List? ?? const []) ScribbleArt.accent(r as List, (at += r[4] as int) - (r[4] as int)),
      ],
      templates: [
        for (final t in (jsonDecode(templates) as Map)['templates'] as List) ScribbleTemplate.fromJson((t as Map).cast()),
      ],
      lines: lines,
    );
  }

  static Future<ScribbleLibrary> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final (art, templates, lines) = await (
      b.loadString('$scribbleAssets/art.json'),
      b.loadString('$scribbleAssets/templates.json'),
      b.load('$scribbleAssets/art.bin'),
    ).wait;
    return ScribbleLibrary.parse(art: art, templates: templates, lines: Uint8List.sublistView(lines));
  }

  /// One for the whole app, for pages that have only a drawing or two.
  static ScribbleLibrary? shared;
  static Future<ScribbleLibrary?>? _coming;
  static Future<ScribbleLibrary?> share() => _coming ??= load().then<ScribbleLibrary?>((l) => shared = l).catchError((Object _) {
    _coming = null; // not arrived yet: the next page asks again
    return null;
  });

  /// The sentences of [lang] (null: its file has not arrived yet).
  static Future<List<ScribbleSentence>?> loadSentences(String lang, {AssetBundle? bundle}) async {
    try {
      return parseSentences(await (bundle ?? rootBundle).loadString('$scribbleAssets/$lang.json', cache: false));
    } catch (_) {
      return null;
    }
  }

  /// The help with [sentences] of [lang] in the language [within] (see
  /// [helpLanguage]), by their number. Empty: it has not arrived yet.
  static Future<Map<int, ScribbleHelp>> loadHelp(
    String lang,
    String within,
    Iterable<ScribbleSentence> sentences, {
    AssetBundle? bundle,
  }) async {
    try {
      return parseHelp(await (bundle ?? rootBundle).loadString('$scribbleAssets/$lang.$within.json', cache: false), sentences);
    } catch (_) {
      return const {};
    }
  }

  final List<ScribbleArt> art;

  /// The small drawings of idle hands: `doodles.dart` scatters them.
  final List<ScribbleArt> accents;
  final Map<String, ScribbleArt> byId;
  final List<ScribbleTemplate> templates;

  /// `art.bin`.
  final Uint8List lines;

  /// How many drawings stay unpacked.
  final int kept;
  final LinkedHashMap<String, List<ArtLayer>> _open = LinkedHashMap();

  /// The lines of drawing [id], unpacked at the first use.
  List<ArtLayer> layers(String id) {
    final hit = _open.remove(id);
    final l = hit ?? _unpack(byId[id]!);
    _open[id] = l;
    if (_open.length > kept) _open.remove(_open.keys.first);
    return l;
  }

  List<ArtLayer> _unpack(ScribbleArt a) {
    var at = a.offset;
    int number() {
      var n = 0, shift = 1;
      while (true) {
        final b = lines[at++];
        n += (b & 127) * shift;
        if (b < 128) return n;
        shift *= 128;
      }
    }

    double step() {
      final n = number();
      return (n.isEven ? n ~/ 2 : -(n ~/ 2) - 1).toDouble();
    }

    final out = <ArtLayer>[];
    for (var left = number(); left > 0; left--) {
      final colour = number(), pen = number(), even = number() == 1;
      final p = Path()..fillType = even ? PathFillType.evenOdd : PathFillType.nonZero;
      var x = 0.0, y = 0.0, sx = 0.0, sy = 0.0;
      for (var steps = number(); steps > 0; steps--) {
        switch (lines[at++]) {
          case 0:
            sx = x += step();
            sy = y += step();
            p.moveTo(x, y);
          case 1:
            x += step();
            y += step();
            p.lineTo(x, y);
          case 2:
            final a = x + step(), b = y + step(), c = x + step(), d = y + step();
            p.quadraticBezierTo(a, b, x = c, y = d);
          case 3:
            final a = x + step(), b = y + step(), c = x + step(), d = y + step(), e = x + step(), f = y + step();
            p.cubicTo(a, b, c, d, x = e, y = f);
          case 4:
            p.close();
            x = sx;
            y = sy;
        }
      }
      out.add(ArtLayer(p, colour == 0 ? null : Color(0xFF000000 | colour & 0xFFFFFF), pen.toDouble()));
    }
    return out;
  }
}
