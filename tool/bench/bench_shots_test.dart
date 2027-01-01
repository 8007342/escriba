// Renders the pen bench into docs/ux/, written on by a held-out writer:
//   flutter test tool/bench/bench_shots_test.dart --update-goldens
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_page.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart' show writeStroke;
import '../../test/grading/real_ink.dart';
import '../../test/helpers.dart';
import '../uji/print_words.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    installScriptFonts();
    // ignore: invalid_use_of_visible_for_testing_member
    AppServices.handFontsByThemselves = false;
  });

  for (final (name, size, asked) in [
    ('desktop', const Size(1440, 860), 'niño'),
    ('ipad', const Size(820, 1180), 'pingüino'),
    ('small-window', const Size(900, 620), 'niño'),
  ]) {
    testWidgets('bench-$name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final catalog = (await tester.runAsync(() => Catalog.load((f) => File('assets/content/$f').readAsString())))!;
      await tester.pumpWidget(BenchApp(
        catalog: () async => catalog,
        repository: MemoryRepository.new,
        device: const {'userAgent': 'Mozilla/5.0 (Windows NT 10.0) Chrome/150', 'secure': true},
      ));
      Future<void> until(Key k) async {
        for (var i = 0; i < 200 && find.byKey(k).evaluate().isEmpty; i++) {
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump();
        }
      }

      await until(const Key('bench-canvas'));
      while (tester.widget<Text>(find.byKey(const Key('bench-asked'))).data != asked) {
        await tester.tap(find.byKey(const Key('bench-skip')));
        await tester.pump();
      }
      final MapEntry(key: id, value: hand) = handsOf(heldOut()).entries.elementAt(2);
      final w = printWord(asked, id, hand, math.Random(1))!, b = Bounds.of(w.strokes.expand((l) => l))!;
      final box = tester.getRect(find.byKey(const Key('bench-canvas')));
      var start = Duration.zero;
      for (final l in w.strokes) {
        await writeStroke(
          tester,
          [for (final p in l) Offset(box.left + box.width * .14 + (p.x - b.minX) * 6, box.center.dy + 30 + p.y * 6)],
          start: start,
          ms: 8,
          kind: PointerDeviceKind.stylus,
        );
        start += Duration(milliseconds: 8 * l.length + 120);
      }
      await tester.tap(find.byKey(const Key('bench-check')));
      await until(const Key('bench-answer'));
      await expectLater(find.byType(BenchApp), matchesGoldenFile('../../docs/ux/bench-$name.png'));
    });
  }
}
