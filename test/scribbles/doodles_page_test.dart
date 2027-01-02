// The page in the app with everything on it: the sentence, its controls, every
// hint, and the doodles. Nothing may lie on anything else, and it rests.
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:escriba/ink/render/pen.dart' show InkColor, PenSettings;
import 'package:escriba/scribbles/hint_layer.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/painter.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_app.dart';
import 'scribble_helpers.dart';

extension on Turned {
  Turned shift(Offset o) => Turned(center + o, size, angle);
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  const tracks = {'en': 'latn-en', 'es': 'latn-es', 'fr': 'latn-fr', 'ar': 'arab', 'he': 'hebr', 'ja': 'jpan', 'ko': 'hang'};
  final library = loadShippedLibrary();
  var pages = 0, doodles = 0, hints = 0;

  for (final MapEntry(key: lang, value: track) in tracks.entries) {
    for (final (name, size) in const [('landscape', ipad), ('portrait', portrait), ('phone', phone)]) {
      testWidgets('$lang, $name: hints, notes, controls and doodles keep apart, and the page rests', (tester) async {
        final all = loadShippedSentences(lang);
        for (var i = 0; i < 3; i++) {
          final x = all[(i * 2 + 1) * all.length ~/ 7], left = i == 2;
          ScribbleController.source = FileScribbles(only: sentenceOf(x.id));
          final s = (await tester.runAsync(
            () => testServices(
              profile: calibratedProfile(targets: [track]).copyWith(settings: {ScribbleKeys.deck: {'seed': 40 + i}, ScribbleKeys.from: ScribbleTask.word.name}),
            ),
          ))!;
          final vms = await pumpReal(tester, size, s);
          vms.practice.setPen(PenSettings(leftHanded: left));
          final c = scribblesOf(vms)..hints = ScribbleHints.full;
          await tester.pump(const Duration(milliseconds: 100));
          await toScribble(tester);
          await tester.pump(const Duration(seconds: 12));
          await tester.pump();
          expect(c.sentence!.id, x.id);

          Rect at(Finder f) => tester.getRect(f);
          final solid = <(String, Turned)>[
            for (final k in ['practice-check', 'scribble-corner', 'scribble-share'])
              for (final e in find.byKey(Key(k)).evaluate()) (k, Turned.rect(at(find.byWidget(e.widget)))),
            for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('hint-icon-')).evaluate())
              ('icon', Turned.rect(at(find.byWidget(e.widget)))),
          ];
          final mine = <(String, Turned)>[];
          for (final e in find.byType(HintLayer).evaluate()) {
            final layer = e.widget as HintLayer, o = at(find.byWidget(layer)).topLeft;
            solid.addAll([for (final t in layer.plan.taken) ('note', t.shift(o))]);
            if (layer.picture case (final p, _)?) solid.addAll([for (final d in p.drawings) ('picture', d.place.shift(o))]);
          }
          final painters = <ScribblePainter>[];
          for (final e in find.byType(RasterizedPaint).evaluate()) {
            final w = e.widget as RasterizedPaint, p = w.painter;
            if (p is! ScribblePainter) continue;
            painters.add(p);
            final o = at(find.byWidget(w)).topLeft;
            // The hint picture has a page of its own.
            if (p.spec.drawings.any((d) => d.hint)) continue;
            if (p.spec.box.size.width > 2) solid.addAll([('box', p.spec.box.shift(o)), if (p.spec.buttons case final r?) ('rail', r.shift(o))]);
            solid.addAll([for (final t in p.spec.texts) ('"${t.text}"', t.place.shift(o))]);
            for (final d in p.spec.parts) {
              if (d is SpecInk) mine.add((d.scene, d.place.shift(o)));
              if (d is SpecDrawing && library.byId[d.id]!.isAccent) mine.add((d.id, d.place.shift(o)));
            }
          }
          expect(mine, isNotEmpty, reason: x.id);
          expect([for (final (a, p) in mine) for (final (b, q) in solid) if (p.hits(q)) '${x.id}: $a on $b'], isEmpty);
          pages++;
          doodles += mine.length;
          hints += solid.where((t) => t.$1 == 'note' || t.$1 == 'icon').length;

          expect(tester.binding.hasScheduledFrame, isFalse, reason: 'it rests');
          vms.practice.setPen(PenSettings(leftHanded: left, color: InkColor.sepia));
          await tester.pump(const Duration(seconds: 1));
          final now = [for (final w in tester.widgetList<RasterizedPaint>(find.byType(RasterizedPaint))) if (w.painter case final ScribblePainter p) p.spec];
          expect(now.map((p) => p.toJson().toString()), painters.map((p) => p.spec.toJson().toString()), reason: 'nothing moves when the page is built again');
          await closeApp(tester, s);
        }
      });
    }
  }
  tearDownAll(() {
    // ignore: avoid_print
    print('$pages pages, $doodles doodles, $hints icons and notes');
  });
}
