import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_file.dart';
import 'package:escriba/bench/bench_page.dart';
import 'package:escriba/bench/bench_reader.dart';
import 'package:escriba/bench/bench_tasks.dart';
import 'package:escriba/bench/pen_notice.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/uji/print_words.dart';
import '../grading/real_ink.dart';
import '../helpers.dart';

Future<Catalog> _catalog() => Catalog.load((f) => File('assets/content/$f').readAsString());

/// [word] by a held-out writer, x-height [share] of the lines', as a record.
Future<BenchRecord> _written(AppServices s, String word, {double share = 1, int writer = 0}) async {
  final MapEntry(key: id, value: hand) = handsOf(heldOut()).entries.elementAt(writer);
  final w = printWord(word, id, hand, math.Random(3))!;
  final frame = benchFrame(s, 'latn-es', word, const Size(900, 300), cell: 141.7);
  final k = 0.536 / 5.2 * frame.unit * share, b = Bounds.of(w.strokes.expand((l) => l))!;
  var t = 0;
  return BenchRecord(
    asked: word,
    track: 'latn-es',
    at: DateTime.utc(2027),
    frame: frame,
    surface: (900, 300),
    said: Said.right,
    strokes: [
      for (final l in w.strokes)
        InkStroke(InkPointerKind.pen, samples: [
          for (final p in l)
            InkSample(x: frame.centerX + (p.x - b.centerX) * k, y: frame.baselineY + p.y * k, tMicros: t += 7500, pressure: .4, tilt: .3),
        ]),
    ],
  );
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    installScriptFonts();
    AppServices.handFontsByThemselves = false;
  });

  test('opened by the address alone', () {
    expect(benchAsked(Uri.parse('https://x/?bench')), isTrue);
    expect(benchAsked(Uri.parse('https://x/?bench=1')), isTrue);
    expect(benchAsked(Uri.parse('https://x/')), isFalse);
  });

  test('the lists have every letter and sign, once each', () {
    final short = shortList.map((t) => t.text).join();
    for (final c in 'abcdefghijklmnopqrstuvwxyzñáéíóúü¿¡'.split('')) {
      expect(short, contains(c));
    }
    final all = [for (final t in [...shortList, ...longList]) (t.text, t.track)];
    expect(all.toSet().length, all.length);
    expect(shortList.length, inInclusiveRange(55, 75));
  });

  test('a pen without pressure is told of, and how to mend it', () {
    const windows = {'userAgent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)', 'secure': true}, linux = {'userAgent': 'X11; Linux x86_64', 'secure': true};
    expect(penNotice(windows, {'pointerTypes': ['mouse'], 'pressure': [.5, .5]}), contains('Windows Ink'));
    expect(penNotice(windows, {'pointerTypes': ['pen'], 'pressure': [.5, .5]}), contains('Windows Ink'));
    expect(penNotice(linux, {'pointerTypes': ['pen'], 'pressure': [.5, .5]}), isNot(contains('Windows')));
    expect(penNotice(windows, {'pointerTypes': ['pen'], 'pressure': [.1, .8]}), isNull);
    expect(penNotice(linux, {'pointerTypes': ['touch'], 'pressure': [1, 1]}), isNull);
  });

  testWidgets('a file is read back as it was written, and graded alike', (tester) async {
    await tester.runAsync(() async {
      final s = await benchServices(await _catalog());
      final r = await _written(s, 'niño', share: 0.5);
      final back = BenchFile.parse(BenchFile(device: const {'app': 'x'}, records: [r]).encode()).records.single;
      expect(back.asked, 'niño');
      expect(back.said, Said.right);
      expect(back.strokes.length, r.strokes.length);
      expect(back.strokes.first.samples.last.x, closeTo(r.strokes.first.samples.last.x, .01));
      expect(back.strokes.first.samples.last.pressure, .4);
      expect(back.strokes.first.samples.last.tilt, .3);
      final was = benchResult(await readBench(s, r)), now = benchResult(await readBench(s, back));
      expect(now['answer'], was['answer']);
      expect((was['measures']! as Map)['size'], closeTo(.5, .15));
      expect(jsonEncode(was), isNotEmpty);
    });
  });

  testWidgets('write, check, say, and it is still there after a reload', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = MemoryRepository();
    final catalog = (await tester.runAsync(_catalog))!;
    Future<void> open() async {
      await tester.pumpWidget(BenchApp(key: UniqueKey(), catalog: () async => catalog, repository: () => repo, device: const {'userAgent': 'test'}));
      for (var i = 0; i < 20 && find.byKey(const Key('bench-canvas')).evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
    }

    await open();
    expect(find.text(shortList.first.text), findsOneWidget);
    final box = tester.getRect(find.byKey(const Key('bench-canvas')));
    await drawStroke(tester, [for (var i = 0; i <= 10; i++) box.center + Offset(i * 4, (i % 3) * 9)], kind: PointerDeviceKind.stylus);
    await tester.tap(find.byKey(const Key('bench-check')));
    for (var i = 0; i < 100 && find.byKey(const Key('bench-answer')).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    expect(find.byKey(const Key('bench-answer')), findsOneWidget);
    await tester.tap(find.byKey(const Key('bench-wrong')));
    await tester.pump();
    expect(find.text('2 of ${shortList.length}'), findsOneWidget);
    await open();
    expect(find.text('2 of ${shortList.length}'), findsOneWidget);
    expect(find.text('Save the file (1)'), findsOneWidget);
  });
}
