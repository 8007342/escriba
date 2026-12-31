import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/demo_loader.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/app/word_strokes.dart';
import 'package:escriba/content/content.dart' show ScriptDirection;
import 'package:escriba/grading/handwriting_grader.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../grading/ref_loader_test.dart' show SpaFallbackBundle;
import '../helpers.dart';
import 'app_helpers.dart';

/// The strokes of whole words (`r2-word-strokes`): how many words of each
/// language have them, and that they are those of the printed word.
///
/// Sheets of all words over their model font, to look at:
///   mkdir build/word-sheets && flutter test test/app/word_strokes_test.dart
void main() {
  final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
  final sheets = Directory('build/word-sheets');
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  // Words taught, and those with a demo.
  const counts = <String, (int, int)>{
    'latn-en': (312, 312),
    'latn-es': (295, 295),
    'latn-fr': (304, 304),
    'latn-hr': (226, 226),
    'latn-it': (209, 209),
    'latn-nah': (138, 138),
    'latn-pt': (220, 220),
    'latn-ro': (223, 223),
    'cyrl': (263, 263),
    'cyrl-mk': (222, 222),
    'grek': (203, 203),
    // Left out: 13 with vowel points.
    'hebr': (355, 342),
    // Letters whose joined form no source settles (tool/refs/arabic).
    'arab': (352, 265),
    // Letters and signs no source settles (tool/refs/print).
    'deva': (294, 45),
    'hang': (222, 222),
    'jpan': (409, 409),
    'hans': (50, 50),
    'hant': (50, 50),
    // No stroke data at all.
    'telu': (184, 0),
  };

  for (final track in [
    ...['latn-en', 'latn-es', 'latn-fr', 'latn-hr', 'latn-it', 'latn-nah', 'latn-pt', 'latn-ro'],
    ...['cyrl', 'cyrl-mk', 'grek', 'hebr', 'arab', 'deva', 'hang', 'jpan', 'hans', 'hant', 'telu'],
  ]) {
    testWidgets('$track: the strokes of a word lie on it, and leave none of it bare', (tester) async {
      await tester.runAsync(() async {
        final s = await testServices(profile: calibratedProfile(targets: [track]), refFinder: loader.find);
        final info = ScriptInfo.of(track);
        final font = info.demoFont ?? info.trackStyle.fontFamily;
        final rtl = s.catalog.trackOrScript(track)?.direction == ScriptDirection.rtl;
        final words = wordEntriesFor(s.catalog, track, learningItemsFor(s.catalog, track));
        final shown = <StrokeDemoView>[], none = <String>[], wrong = <String>[];
        for (final w in words) {
          StrokeDemoView? demo;
          await loadDemo(
            s,
            learning.Card(itemId: w.item.id, script: track, isWord: true, assistance: learning.Assistance.trace, isNew: true, isReview: false),
            word: w,
            isCurrent: () => true,
            show: (d, {judged}) {
              expect(judged, isNull, reason: 'a word is only shown');
              demo = d;
            },
          );
          if (demo == null) {
            none.add(w.text);
            continue;
          }
          shown.add(demo!);
          // The Chinese and Japanese data draws another hand than the font.
          if (info.cjk && track != 'hang') continue;
          final (off, bare) = await _apart(demo!, font, rtl);
          if (off > 0 || bare > 0) wrong.add('${w.text} off $off bare $bare');
        }
        if (sheets.existsSync()) {
          File('${sheets.path}/$track.txt').writeAsStringSync('${words.length} words, ${shown.length} with a demo\nnone: ${none.join(' ')}\nwrong:\n${wrong.join('\n')}\n');
          await _sheet('${sheets.path}/$track', shown, font, rtl);
        }
        expect(wrong, isEmpty);
        expect((words.length, shown.length), counts[track], reason: none.join(' '));
        s.dispose();
      });
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  test('a kerned pair, a space and right to left', () {
    const dot = [
      [Offset(0.5, 0.5)],
    ];
    double at(({List<List<Offset>> strokes, List<int> starts}) w, int i) => w.strokes[i].single.dx;
    final latin = composeWord('AV A', [dot, dot, dot], font: ScriptFontFamilies.notoSans, direction: TextDirection.ltr);
    expect(latin.starts, [0, 1, 2]);
    expect(at(latin, 0) < at(latin, 1) && at(latin, 1) < at(latin, 2), isTrue);
    expect(at(latin, 2) - at(latin, 1), greaterThan(at(latin, 1) - at(latin, 0)));
    final hebrew = composeWord('אב', [dot, dot], font: ScriptFontFamilies.notoSansHebrew, direction: TextDirection.rtl);
    expect(at(hebrew, 0), greaterThan(at(hebrew, 1)));
  });
}

void _model(Canvas canvas, StrokeDemoView d, String font, bool rtl, Rect em) {
  final tp = TextPainter(
    text: TextSpan(text: d.glyph, style: TextStyle(fontFamily: font, fontSize: em.width, color: const Color(0xFF000000))),
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset(em.center.dx - tp.width / 2, em.top + 0.88 * em.height - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic)));
  tp.dispose();
}

void _pen(Canvas canvas, StrokeDemoView d, Rect em, double width, Paint paint) {
  paint
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = width;
  for (final s in d.strokes) {
    canvas.drawPath(Path()..addPolygon([for (final p in s) Offset(em.left + p.dx * em.width, em.top + p.dy * em.height)], false), paint);
  }
}

/// Pixels of the strokes beside the letters (more than 0.03 em), and pixels
/// of the letters no stroke comes near (0.12 em; Hangul, whose uprights stand
/// closer, 0.1 em), beyond the few of blurred edges and corners.
Future<(int, int)> _apart(StrokeDemoView d, String font, bool rtl) async {
  const em = 60.0;
  final w = em * (d.glyph.runes.length + 1), h = em * 1.9;
  final box = Rect.fromCenter(center: Offset(w / 2, em * 0.9), width: em, height: em);
  Future<int> left(void Function(Canvas) draw) async {
    final r = ui.PictureRecorder(), c = Canvas(r);
    draw(c);
    final p = r.endRecording(), i = await p.toImage(w.ceil(), h.ceil());
    final Uint8List px = (await i.toByteData())!.buffer.asUint8List();
    p.dispose();
    i.dispose();
    var n = 0;
    for (var k = 3; k < px.length; k += 4) {
      if (px[k] > 100) n++;
    }
    return n > 16 ? n : 0;
  }

  final off = await left((c) {
    _pen(c, d, box, 1, Paint());
    c.saveLayer(null, Paint()..blendMode = BlendMode.dstOut);
    for (var a = 0; a < 8; a++) {
      _model(c, d, font, rtl, box.shift(Offset.fromDirection(a * math.pi / 4, 0.03 * em)));
    }
    _model(c, d, font, rtl, box);
    c.restore();
  });
  final bare = await left((c) {
    _model(c, d, font, rtl, box);
    _pen(c, d, box, (font == ScriptFontFamilies.gowunDodum ? 0.2 : 0.24) * em, Paint()..blendMode = BlendMode.dstOut);
  });
  return (off, bare);
}

Future<void> _sheet(String path, List<StrokeDemoView> all, String font, bool rtl) async {
  const cw = 240.0, ch = 110.0, cols = 8, rows = 14;
  for (var n = 0; n * cols * rows < all.length; n++) {
    final part = all.skip(n * cols * rows).take(cols * rows).toList();
    final r = ui.PictureRecorder(), c = Canvas(r)..drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    for (final (i, d) in part.indexed) {
      final em = math.min(66.0, (cw - 16) / d.glyph.runes.length / (ScriptInfo.of('hans').cjk && d.cellSpace ? 1 : 0.75));
      final box = Rect.fromCenter(center: Offset((i % cols + 0.5) * cw, (i ~/ cols + 0.45) * ch), width: em, height: em);
      c.saveLayer(null, Paint()..color = const Color(0x40000000));
      _model(c, d, font, rtl, box);
      c.restore();
      _pen(c, d, box, 1.6, Paint()..color = const Color(0xFFD02020));
      for (final (k, s) in d.strokes.indexed) {
        c.drawCircle(Offset(box.left + s.first.dx * em, box.top + s.first.dy * em), 2, Paint()..color = d.charStarts.contains(k) ? const Color(0xFF1030E0) : const Color(0xFF109040));
      }
    }
    final i = await r.endRecording().toImage((cw * cols).toInt(), (ch * (part.length / cols).ceil()).toInt());
    File('$path-${n + 1}.png').writeAsBytesSync((await i.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
  }
}
