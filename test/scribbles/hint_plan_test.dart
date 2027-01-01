// The places of every hint of a page, over the sentences as they ship.
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/hint_icons.dart';
import 'package:escriba/scribbles/hint_plan.dart';
import 'package:escriba/scribbles/hints.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });

  test('the icons always find a place; notes and icons touch nothing', () {
    final library = loadShippedLibrary();
    for (final name in ['portrait', 'phone', 'ipad']) {
      final watch = Stopwatch();
      var pages = 0, icons = 0, doodles = 0, gone = 0, low = 0, lowAll = 0, more = 0, moreAll = 0, gloss = 0, pictures = 0;
      for (final lang in scribbleLangs) {
        final all = loadShippedSentences(lang);
        for (var i = 0; i < all.length; i += 7) {
          final s = all[i], base = testPage(name), single = name != 'ipad';
          final page = ScribblePage(base.size, margin: base.margin, leastBox: base.leastBox, rail: base.rail, keepOut: base.keepOut, pictures: true, spare: single ? 0.2 : 0.1);
          final spec = compose(s, library, page, i), notes = notesOf(s, const ['en', 'fr'], seed: i);
          final share = HintShare.split(notes, i, single: single).written;
          final taken = [spec.reading, ?spec.rail, for (final k in page.keepOut) Turned.rect(k), for (final p in spec.parts) if (p is! SpecDrawing || !p.adornment || p.hint) placeOf(p)];
          final loose = [for (final d in spec.drawings) if (d.adornment && !d.hint) d];
          HintPlan make() => HintPlan.make(
            share,
            area: Rect.fromLTRB(page.margin + 4, 0, page.size.width - 6, page.size.height - 6),
            size: name == 'phone' ? 15 : 24,
            icon: name == 'phone' ? 48 : 62,
            seed: i,
            taken: taken,
            doodles: loose,
            lines: spec.texts,
            margin: Rect.fromLTRB(page.margin - kHintTap, 0, page.margin + 2, page.size.height),
          );
          watch.start();
          final plan = make();
          watch.stop();
          final again = make();
          expect([for (final p in plan.taken) p.toJson()], [for (final p in again.taken) p.toJson()]);
          expect(plan.icons.where((x) => !x.toFull), isNotEmpty, reason: '${s.id} $name');
          expect(plan.icons.any((x) => x.toFull), share.icons.any((x) => x.$2), reason: '${s.id} $name');
          expect({for (final x in plan.icons) x.doodle}.length, plan.icons.length);
          final own = [for (final x in plan.icons) x.place, for (final n in [...plan.low, ...plan.more]) n.place];
          for (final (k, p) in own.indexed) {
            for (final t in [...taken, for (final d in loose) if (!plan.gone.contains(d)) d.place, ...own.take(k)]) {
              expect(p.hits(t), isFalse, reason: '${s.id} $name');
            }
          }
          for (final x in plan.icons) {
            expect(x.place.size.shortestSide, greaterThanOrEqualTo(44));
          }
          pages++;
          icons += plan.icons.length;
          doodles += loose.length;
          gone += plan.gone.length;
          low += plan.low.length;
          lowAll += share.low.length;
          more += plan.more.length;
          moreAll += share.more.length;
          if (plan.more.any((n) => n.note.kind == NoteKind.gloss)) gloss++;
          if (spec.drawings.any((d) => d.hint)) pictures++;
        }
      }
      // ignore: avoid_print
      print('$name: $pages pages, ${(watch.elapsedMicroseconds / pages / 1000).toStringAsFixed(1)} ms each, $icons icons, low $low of $lowAll, full $more of $moreAll, translation on $gloss, doodles gone $gone of $doodles, pictures of the word $pictures');
      expect(low / lowAll, greaterThan(0.9));
      if (name != 'ipad') expect(gloss / pages, greaterThan(0.8));
    }
  });
}
