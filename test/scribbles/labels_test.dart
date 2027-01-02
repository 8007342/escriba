// What stands over the words (`r4-page` D3, D4), on pages of every size.
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/labels.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:escriba/scribbles/spoken_place.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });

  test('most meanings find room; none covers a word, the box or another', () {
    final library = loadShippedLibrary();
    for (final lang in scribbleLangs) {
      final all = withSteps(loadShippedSentences(lang), const ['en', 'es']);
      final help = loadShippedHelp(lang, lang == 'en' ? 'es' : 'en');
      final none = <String>[];
      var asked = 0, over = 0, sounded = 0, sounds = 0, rights = 0, pages = 0;
      for (var i = 0; i < all.length; i += 11) {
        final s = all[i], h = help[s.number % 4096];
        if (s.isWhole || h == null) continue;
        final read = transliterationOf(s);
        for (final name in ['ipad', 'portrait', 'phone']) {
          final base = testPage(name), size = name == 'portrait' ? 18.0 : 12.8;
          final room = LabelRoom(size, sounds: read.any((w) => !w.inTitle));
          final page = ScribblePage(base.size, margin: base.margin, leastBox: base.leastBox, rail: base.rail, keepOut: base.keepOut, lines: 3, above: room.above, foot: 44);
          final spec = compose(s, library, page, i);
          final labels = Labels(spec, s, room, area: Rect.fromLTRB(page.margin * 0.5, 0, page.size.width - 4, page.size.height));
          final right = labels.answer(spec.box, [s.answer]);
          final said = labels.sounds(read);
          final (:low, :more, :without) = labels.meanings(h.before(s));
          final text = [for (final k in h.before(s)) if (!k.inTitle) k];
          expect(low.length, lessThanOrEqualTo(3));
          asked += text.length;
          over += low.length + more.length;
          sounded += read.where((w) => !w.inTitle).length;
          sounds += said.length;
          expect(low.length + more.length + without.length, h.before(s).length, reason: 'none is lost');
          pages++;
          right != null ? rights++ : none.add('$name ${s.id} ${spec.template} ${s.answer} ${spec.box.bounds}');
          final placed = [?right, ...said, ...low, ...more];
          for (final (k, l) in placed.indexed) {
            for (final t in [
              ...spec.readings.map((r) => r.grow(-r.size.height * 0.03)),
              ?spec.buttons,
              for (final t in spec.texts) Turned(t.place.center, Size(t.place.size.width, t.size * 0.88), t.place.angle),
              for (final o in placed.take(k)) o.place,
            ]) {
              expect(l.place.hits(t), isFalse, reason: '${s.id} $name: ${l.text}');
            }
          }
        }
      }
      // ignore: avoid_print
      print('$lang: meanings over $over of $asked words, sounds over $sounds of $sounded, the right form on $rights of $pages pages');
      expect(over / asked, greaterThan(0.6), reason: lang);
      if (sounded > 0) expect(sounds / sounded, greaterThan(0.75), reason: lang);
      expect(rights / pages, greaterThan(0.9), reason: '$lang $none');
    }
  });

  test('a tap finds the word under it', () {
    final library = loadShippedLibrary();
    for (final lang in scribbleLangs) {
      final all = loadShippedSentences(lang);
      var found = 0, asked = 0;
      for (var i = 0; i < all.length; i += 40) {
        final s = all[i];
        final spec = compose(s, library, testPage('phone'), i), places = SpokenPlaces.of(spec, s);
        if (places == null) continue;
        final words = wordsIn(s);
        for (final w in words) {
          final ink = places.strokes(w.$1.toDouble(), w.$2.toDouble());
          if (ink.isEmpty) continue;
          asked++;
          if (places.wordAt(ink.first.center, words) == w) found++;
        }
        expect(places.wordAt(const Offset(-500, -500), words), isNull);
      }
      expect(found / asked, greaterThan(0.95), reason: lang);
    }
  });
}
