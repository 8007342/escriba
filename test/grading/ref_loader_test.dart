import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:escriba/grading/grading.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// A bundle over the files on disk that, like a static web server with a
/// single-page fallback, answers a missing path with the app's index.html.
class SpaFallbackBundle extends CachingAssetBundle {
  final requested = <String>[];

  @override
  Future<ByteData> load(String key) async {
    requested.add(key);
    final f = File(key);
    final bytes = f.existsSync()
        ? f.readAsBytesSync()
        : utf8.encode('<!DOCTYPE html><html><head><title>escriba</title></head></html>');
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

/// A bundle that throws a non-Flutter error for missing files.
class ThrowingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final f = File(key);
    if (!f.existsSync()) throw StateError('404 $key');
    return ByteData.sublistView(f.readAsBytesSync());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a missing reference served as an HTML page is "no reference", not an error', () async {
    final bundle = SpaFallbackBundle();
    final loader = RefGlyphLoader(bundle: bundle);
    expect(await loader.find('ب', ['han']), isNull);
    // Not in the han index: the file itself is never requested.
    expect(bundle.requested.where((k) => !k.endsWith('index.json')), isEmpty);
    expect((await loader.find('一', ['han']))!.strokes, hasLength(1));
  });

  test('a set without a readable index still degrades to null on any error', () async {
    final loader = RefGlyphLoader(bundle: ThrowingBundle());
    expect(await loader.load('nope', '一'), isNull);
    expect(await loader.load('han', '㇐'), isNull);
  });

  test('every Han basic stroke of the content packs has a one-stroke reference', () async {
    final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
    for (final pack in ['hans', 'hant']) {
      final j = jsonDecode(File('assets/content/$pack.json').readAsStringSync()) as Map<String, dynamic>;
      final strokes = [
        for (final it in (j['items'] as List).cast<Map>())
          if (it['kind'] == 'stroke') it,
      ];
      expect(strokes, isNotEmpty);
      for (final it in strokes) {
        final ref = await loader.find(it['glyph'] as String, ['han', 'strokes']);
        expect(ref, isNotNull, reason: '${it['id']} ${it['glyph']}');
        expect(ref!.strokes, hasLength(1), reason: '${it['id']}');
        expect(ref.strokes.single.median.length, greaterThanOrEqualTo(3));
        for (final p in ref.strokes.single.median) {
          expect(p.x, inInclusiveRange(0, 1));
          expect(p.y, inInclusiveRange(0, 1));
        }
      }
    }
  });

  test('a basic stroke grades against its stroke reference: direction is checked', () async {
    final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
    for (final g in ['㇐', '㇑', '㇕', '㇟']) {
      final ref = (await loader.find(g, ['han', 'strokes']))!;
      const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 176, unit: 200);
      final grid = GridMapping(frame);
      final mask = ReferenceMask.fromMask(
        g,
        'strokes',
        rasterizeStrokes([
          for (final st in ref.strokes) [for (final p in st.median) grid.toGrid(p.x * 200, p.y * 200)],
        ], penWidth: 4),
      );
      List<GradingStroke> write({bool reversed = false}) {
        final pts = [for (final p in ref.strokes.single.median) P2(p.x * 200 + 1, p.y * 200 - 1)];
        final seq = reversed ? pts.reversed.toList() : pts;
        return [
          GradingStroke([for (final (k, p) in seq.indexed) GPoint(p.x, p.y, tMicros: k * 20000)]),
        ];
      }

      const pipeline = GradingPipeline();
      final ok = pipeline.run(strokes: write(), frame: frame, target: mask, reference: ref);
      expect(ok.legible, isTrue, reason: g);
      expect(ok.order!.directionErrors, isEmpty, reason: g);
      final back = pipeline.run(strokes: write(reversed: true), frame: frame, target: mask, reference: ref);
      expect(back.order!.directionErrors, [0], reason: '$g written backwards');
      expect(back.feedbackKeys, contains(FeedbackKeys.strokeDirection));
    }
  });
}
