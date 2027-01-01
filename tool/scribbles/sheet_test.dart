// Contact sheets of random scribbles, to look at by eye:
//   flutter test --no-pub tool/scribbles/sheet_test.dart --update-goldens
// The pictures go to build/scribbles/. --dart-define=SCRIBBLE_SEED=n shows other pages, SCRIBBLE_LANG=ko one language.
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/notebook_ui/theme.dart';
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/doodles.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/mulberry.dart';
import 'package:escriba/scribbles/painter.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;

/// The three screens and the postcard: page, margin line, what the app keeps.
final pages = <String, ScribblePage>{
  'ipad': const ScribblePage(Size(524, 748), margin: 74, leastBox: 96, rail: Size(40, 96), keepOut: [Rect.fromLTWH(460, 684, 64, 64)]),
  'portrait': const ScribblePage(Size(730, 990), margin: 80, leastBox: 96, keepOut: [Rect.fromLTWH(666, 926, 64, 64)]),
  'phone': const ScribblePage(Size(337, 640), margin: 40, leastBox: 96, rail: Size(40, 96), keepOut: [Rect.fromLTWH(281, 584, 56, 56)]),
  'card': const ScribblePage(Size(1080, 1350), margin: 90, keepOut: [Rect.fromLTWH(0, 1190, 1080, 160)]),
};

void main() {
  late ScribbleLibrary library;
  final langs = <String, List<ScribbleSentence>>{};
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    String read(String f) => File('assets/scribbles/$f').readAsStringSync();
    library = ScribbleLibrary.parse(
      art: read('art.json'),
      templates: read('templates.json'),
      lines: File('assets/scribbles/art.bin').readAsBytesSync(),
    );
    const only = String.fromEnvironment('SCRIBBLE_LANG');
    for (final l in only.isEmpty ? ScribbleIndex.parse(read('index.json')).languages.keys : [only]) {
      langs[l] = parseSentences(read('$l.json'));
    }
  });
  const seed = int.fromEnvironment('SCRIBBLE_SEED', defaultValue: 1);

  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets('sheet $name', (tester) async {
      const across = 4, down = 3;
      final k = 420 / page.size.width;
      final cell = Size(420, page.size.height * k);
      tester.view.physicalSize = Size(cell.width * across, cell.height * down);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final r = Mulberry32(hash32([seed, hashText(name)]));
      final specs = <ScribbleSpec>[];
      final recent = <String>[];
      final watch = Stopwatch();
      var slowest = 0, slowestDoodles = 0;
      final memory = DoodleMemory();
      for (var i = 0; i < across * down; i++) {
        final s = r.pick(langs[langs.keys.elementAt(i % langs.length)]!);
        watch
          ..reset()
          ..start();
        final bare = compose(s, library, page, r.nextInt32(), recent: recent);
        final composed = watch.elapsedMilliseconds;
        final spec = sprinkle(bare, s, library, page: page, memory: memory);
        memory.showed(spec);
        slowestDoodles = math.max(slowestDoodles, watch.elapsedMilliseconds - composed);
        slowest = math.max(slowest, watch.elapsedMilliseconds);
        recent.insert(0, spec.template);
        if (recent.length > 5) recent.removeLast();
        specs.add(spec);
        // ignore: avoid_print
        print('$name $i ${s.id} ${s.kind} ${spec.template}: ${doodlesOf(spec).where((d) => d.startsWith('!')).join(' ')}');
      }
      // ignore: avoid_print
      print('$name slowest $slowest ms, of it doodles $slowestDoodles ms');
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(
            children: [
              for (final s in specs)
                SizedBox.fromSize(
                  size: cell,
                  child: FittedBox(
                    child: SizedBox.fromSize(
                      size: page.size,
                      child: CustomPaint(painter: SheetPaper(page), foregroundPainter: _Page(s, library)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
      await expectLater(find.byType(Wrap), matchesGoldenFile('../../build/scribbles/$name-$seed.png'));
    });
  }
}

class _Page extends CustomPainter {
  _Page(this.spec, this.library);

  final ScribbleSpec spec;
  final ScribbleLibrary library;

  @override
  void paint(Canvas canvas, Size size) {
    ScribblePainter(spec, library).paint(canvas, size);
    if (spec.rail case final q?) {
      canvas.save();
      canvas.translate(q.center.dx, q.center.dy);
      canvas.rotate(q.angle);
      for (var i = -1; i < 2; i++) {
        canvas.drawCircle(Offset(0, i * 30), 9, Paint()..color = const Color(0x33336699));
      }
      canvas.restore();
    }
    final b = spec.box;
    canvas.translate(b.center.dx, b.center.dy);
    canvas.rotate(b.angle);
    final r = Rect.fromCenter(center: Offset.zero, width: b.size.width, height: b.size.height);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(6)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFF6E8FC4),
    );
    for (final y in [0.3, 0.72]) {
      canvas.drawLine(
        Offset(r.left + 6, r.top + r.height * y),
        Offset(r.right - 6, r.top + r.height * y),
        Paint()..color = const Color(0x886E8FC4),
      );
    }
  }

  @override
  bool shouldRepaint(_Page old) => true;
}

class SheetPaper extends CustomPainter {
  const SheetPaper(this.page);

  final ScribblePage page;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = NotebookPalette.paper);
    final m = RuleMetrics.forPage(size);
    final rule = Paint()..color = const Color(0x4D8FB4DC);
    for (var y = m.lineSpacing; y < size.height; y += m.lineSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    canvas.drawLine(Offset(page.margin, 0), Offset(page.margin, size.height), Paint()..color = const Color(0x66E57373));
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x55000000),
    );
  }

  @override
  bool shouldRepaint(SheetPaper old) => false;
}
