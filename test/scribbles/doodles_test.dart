import 'dart:math' as math;
import 'dart:ui';

import 'package:escriba/scribbles/art_shape.dart';
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/doodles.dart';
import 'package:escriba/scribbles/figures.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/mulberry.dart';
import 'package:escriba/scribbles/pictures.dart';
import 'package:escriba/scribbles/scenes.dart';
import 'package:escriba/scribbles/scribble_config.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

void main() {
  late ScribbleLibrary library;
  late Map<String, List<ScribbleSentence>> sentences;
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    library = loadShippedLibrary();
    sentences = {for (final l in scribbleLangs) l: loadShippedSentences(l)};
  });
  const ink = Color(0xFF000000);

  group('the small drawings', () {
    test('there are more than three hundred, each named, in its group and light', () {
      expect(library.accents.length, greaterThan(400));
      expect({for (final a in library.accents) a.group}.length, greaterThanOrEqualTo(20));
      for (final a in library.accents) {
        expect(a.names, isNotEmpty, reason: a.id);
        expect(a.length, lessThan(3500), reason: a.id);
        expect(library.art.any((b) => b.id == a.id), isFalse, reason: a.id);
      }
      expect(library.accents.fold(0, (n, a) => n + a.length), lessThan(400000));
    });

    test('compose knows nothing of them but as the picture of the word', () {
      for (final s in sentences['en']!.take(80)) {
        final spec = compose(s, library, testPage('ipad'), 5);
        expect(spec.drawings.where((d) => library.byId[d.id]!.isAccent), isEmpty);
      }
    });

    test('at least a third of the first missing words have a picture in every language', () {
      for (final l in scribbleLangs) {
        // A further gap is often a verb or a small word.
        final words = sentences[l]!.where((s) => s.task == ScribbleTask.word && s.gap == 'a').toList();
        final shown = words.where((s) => picturesOf(s, library).isNotEmpty).length;
        expect(shown / words.length, greaterThan(0.33), reason: l);
      }
    });

    test('a word with the same letters and another sense gets no picture', () {
      ScribbleSentence of(String lang, String answer, {String? item}) => ScribbleSentence(lang: lang, number: 1, id: 'x', text: '{}', answer: answer, item: item);
      expect(picturesOf(of('he', 'לתפוח'), library), isEmpty); // to rise
      expect(picturesOf(of('en', 'rings'), library), isEmpty); // of a tree
      expect(picturesOf(of('en', 'home'), library).map((a) => a.id), isNot(contains('chair')));
      expect(picturesOf(of('en', 'fish', item: 'food.fish'), library).map((a) => a.id), isNot(contains('hand')));
      expect(picturesOf(of('fr', 'œufs'), library), isNotEmpty);
    });
  });

  group('figures', () {
    test('thirty poses and more, each with limbs of the same length', () {
      expect(Pose.all.length, greaterThanOrEqualTo(25));
      for (final MapEntry(:key, :value) in Pose.all.entries) {
        final f = Figure(value);
        for (final l in [...f.arms, ...f.legs]) {
          expect((l[1] - l[0]).distance, closeTo((l[2] - l[1]).distance, 1e-9), reason: key);
        }
        expect(drawFigure(f, r: Mulberry32(1)).length, greaterThan(6));
      }
    });

    test('a hand reaches any place within its arm, and stretches only a little', () {
      const from = Offset.zero;
      for (var i = 0; i < 60; i++) {
        final to = Offset(math.cos(i * 0.7), math.sin(i * 0.7)) * (0.02 + i * 0.01);
        final l = reachFor(from, to, 0.18);
        if (to.distance <= 0.36 * 1.35) expect((l[2] - to).distance, lessThan(1e-9));
        expect(l[2].distance, lessThanOrEqualTo(0.36 * 1.35 + 1e-9));
      }
    });
  });

  group('scenes', () {
    Staged? staged(Scene s, int seed, {ScribbleArt? host, bool mirror = false}) {
      Body? it;
      if (s.host == Host.paper) it = Body(const Rect.fromLTWH(-1, -0.8, 2, 0.8));
      if (host != null) {
        final w = math.min(1.3, 1.3 * host.aspect);
        it = Body(Rect.fromLTWH(-w / 2, -w / host.aspect, w, w / host.aspect), art: host, shape: shapeOf(host, library));
      }
      return stage(s, library, Mulberry32(seed), host: it, may: (_) => true, ink: ink, other: ink, mirror: mirror);
    }

    test('there are more than thirty and every one can be staged, both ways round', () {
      expect(allScenes.length, greaterThanOrEqualTo(30));
      expect({for (final s in allScenes) s.id}.length, allScenes.length);
      for (final s in allScenes) {
        for (final id in [for (final t in s.parts.whereType<Thing>()) ...t.want]) {
          expect(library.byId.containsKey(id), isTrue, reason: '${s.id} wants $id');
        }
        final hosts = switch (s.host) {
          null || Host.paper => <ScribbleArt?>[null],
          Host.face => [for (final a in library.art) if (noses.containsKey(a.id)) a],
          _ => [for (final a in library.art) if (a.kind == 'main') a],
        };
        for (final (i, h) in hosts.indexed) {
          final x = staged(s, i, host: h);
          expect(x, isNotNull, reason: s.id);
          expect(x!.bounds.longestSide, lessThan(4.5), reason: '${s.id} on ${h?.id}');
        }
        // Notes of music are never drawn the wrong way round.
        if (s.host == null && !const {'two-dancing', 'street-music'}.contains(s.id)) {
          expect([for (var i = 0; i < 4; i++) staged(s, i, mirror: true)].nonNulls, isNotEmpty, reason: s.id);
        }
      }
    });

    test('a figure holds, sits and stands where the drawing really is', () {
      for (final a in library.accents.where((a) => a.group != 'borders')) {
        final shape = shapeOf(a, library), body = Body(const Rect.fromLTWH(0, 0, 1, 1), art: a, shape: shape);
        for (final at in ['seat', 'top.5', 'bottom.5', 'left.5', 'right.5', 'mid', 'ground']) {
          final p = body.at(at);
          expect(const Rect.fromLTWH(-0.01, -0.01, 1.02, 1.02).contains(p), isTrue, reason: '${a.id} $at $p');
        }
        expect(body.at('left.5').dx, lessThanOrEqualTo(body.at('right.5').dx + 1e-9), reason: a.id);
      }
    });

    test('every face that may get a moustache is there', () {
      for (final id in noses.keys) {
        expect(library.byId.containsKey(id), isTrue, reason: id);
      }
    });
  });

  group('sprinkle', () {
    for (final name in ['ipad', 'portrait', 'phone', 'card']) {
      test('nothing is covered, nothing given away, not too much: $name', () {
        final page = testPage(name), wrong = <String>[];
        var pages = 0, small = 0, scenes = 0, leastFree = 1.0;
        final watch = Stopwatch();
        for (final l in scribbleLangs) {
          for (final (i, s) in sentences[l]!.indexed) {
            if (i % 5 != 0) continue;
            final bare = compose(s, library, page, i * 31 + 7);
            // A note the app will put there later.
            final taken = [Turned(Offset(page.size.width * 0.3, page.size.height * 0.85), Size(page.size.width * 0.3, 40), 0.05)];
            watch.start();
            final spec = sprinkle(bare, s, library, page: page, taken: taken);
            watch.stop();
            pages++;
            expect(spec.parts.take(bare.parts.length), bare.parts);
            final extra = spec.parts.skip(bare.parts.length).toList();
            small += extra.whereType<SpecDrawing>().length;
            scenes += extra.whereType<SpecInk>().length;
            final hint = {for (final a in picturesOf(s, library)) a.id};
            final paper = (Offset.zero & page.size).inflate(0.5);
            final keep = [spec.reading, ?spec.rail, for (final k in page.keepOut) Turned.rect(k), ...taken, for (final t in spec.texts) t.place];
            var inked = 0.0;
            for (final p in extra) {
              final b = p.place.bounds;
              if (!paper.contains(b.topLeft) || !paper.contains(b.bottomRight)) wrong.add('${s.id}: off the paper');
              if (keep.any((k) => k.hits(p.place))) wrong.add('${s.id}: ${p.toJson().take(2)} covers something');
              final ids = p is SpecDrawing ? [p.id] : [for (final x in (p as SpecInk).stamps) x.id];
              for (final id in ids) {
                final a = library.byId[id]!;
                if (a.shows(s.avoid) || a.spoils.contains(s.item) || hint.contains(id)) wrong.add('${s.id}: $id gives it away');
              }
              if (p is SpecInk) {
                final scene = allScenes.firstWhere((x) => x.id == p.scene);
                if (scene.says.any(s.avoid.contains)) wrong.add('${s.id}: ${p.scene} gives it away');
              }
              // The spiral goes through the margin.
              if (b.left < page.margin * 0.35) wrong.add('${s.id}: ${p.toJson().take(2)} under the spiral');
              if (p is SpecDrawing && const {'borders', 'geometry', 'arrows', 'swirls'}.contains(library.byId[p.id]!.group)) {
                final beside = spec.texts.where((t) => !t.title && b.right > page.margin && b.top < t.place.bounds.bottom - 2 && b.bottom > t.place.bounds.top + 2);
                if (beside.isNotEmpty) wrong.add('${s.id}: ${p.id} reads on from "${beside.first.text}"');
              }
              if (p is SpecDrawing) inked += p.place.area * library.byId[p.id]!.weight;
            }
            for (final d in bare.drawings) {
              inked += d.place.area * library.byId[d.id]!.weight;
            }
            final free = page.size.width * page.size.height - spec.box.area - spec.texts.fold(0.0, (a, t) => a + t.place.area);
            if (extra.isNotEmpty && inked > free * ScribbleConfig.mostInk * 1.001) wrong.add('${s.id}: too much ink');
            leastFree = math.min(leastFree, FreePaper(page.size, [for (final p in spec.parts) p.place]).free);
          }
        }
        // ignore: avoid_print
        print('$name: ${(small / pages).toStringAsFixed(1)} small and ${(scenes / pages).toStringAsFixed(2)} scenes a page, ${(watch.elapsedMicroseconds / pages / 1000).toStringAsFixed(1)} ms each');
        expect(wrong, isEmpty, reason: '${wrong.length}: ${wrong.take(12).join('\n')}');
        expect(small / pages, inInclusiveRange(3, 12));
        expect(scenes / pages, inInclusiveRange(0.3, 2));
        expect(watch.elapsedMilliseconds / pages, lessThan(25));
      });
    }

    test('the same page gives the same drawings, also when it was remembered', () {
      final s = sentences['en']![12], page = testPage('ipad'), bare = compose(s, library, page, 99);
      final memory = DoodleMemory();
      final one = sprinkle(bare, s, library, page: page, memory: memory);
      memory.showed(one);
      final again = sprinkle(bare, s, library, page: page, memory: DoodleMemory.parse(memory.encode()));
      expect(again.toJson(), one.toJson());
    });

    test('two pages side by side have different drawings, whichever is laid out first', () {
      final page = testPage('ipad');
      for (final (i, s) in sentences['es']!.take(40).indexed) {
        final bare = compose(s, library, page, i + 500), a = DoodleMemory(), b = DoodleMemory();
        final notes = [Turned.rect(const Rect.fromLTWH(90, 60, 260, 80))];
        ScribbleSpec right(DoodleMemory m) => sprinkle(bare, s, library, page: page, memory: m, spread: true);
        ScribbleSpec left(DoodleMemory m) => sprinkleBeside(s, bare.seed, library, page: page, taken: notes, memory: m);
        final one = right(a);
        a.showed(one);
        final two = left(a);
        final other = left(b);
        b.showed(other, beside: true);
        expect(two.toJson(), other.toJson());
        expect(right(b).toJson(), one.toJson());
        final mine = doodlesOf(one.without(bare.parts.toSet()));
        expect(mine.toSet().intersection(doodlesOf(two).toSet()), isEmpty);
        for (final p in two.parts) {
          expect(p.place.hits(notes.single), isFalse);
          expect(p.place.bounds.right, lessThan(page.size.width - page.margin * 0.4));
        }
      }
    });

    test('a learner meets no small drawing twice in thirty pages', () {
      for (final (name, spread) in [('ipad', false), ('ipad', true), ('portrait', false), ('phone', false)]) {
        final page = testPage(name), r = Mulberry32(8);
        final memory = DoodleMemory();
        final accents = <String, int>{}, scenes = <String, int>{};
        final gaps = <int>[], sceneGaps = <int>[], all = <String>{}, perWeek = <String>{};
        var things = 0;
        for (var i = 0; i < 300; i++) {
          final s = r.pick(sentences[scribbleLangs[i % 3]]!);
          final bare = compose(s, library, page, r.nextInt32());
          final spec = sprinkle(bare, s, library, page: page, memory: memory, spread: spread);
          memory.showed(spec);
          final beside = spread ? sprinkleBeside(s, bare.seed, library, page: page, memory: memory) : null;
          if (beside != null) memory.showed(beside, beside: true);
          for (final p in [...spec.parts.skip(bare.parts.length), ...?beside?.parts]) {
            if (p is SpecDrawing) {
              if (accents[p.id] case final last?) gaps.add(i - last);
              accents[p.id] = i;
              all.add(p.id);
              if (i < 30) perWeek.add(p.id);
            } else if (p is SpecInk) {
              if (scenes[p.scene] case final last?) sceneGaps.add(i - last);
              scenes[p.scene] = i;
              for (final x in p.stamps) {
                things++;
                accents[x.id] = i;
              }
            }
          }
        }
        gaps.sort();
        sceneGaps.sort();
        // ignore: avoid_print
        print('$name${spread ? ', two pages' : ''}, 300 scribbles: ${all.length} small ones met, ${perWeek.length} in the first 30; back after ${gaps.first} pages at the soonest, '
            '${gaps[gaps.length ~/ 2]} in the middle; ${scenes.length} scenes, back after ${sceneGaps.first} and ${sceneGaps[sceneGaps.length ~/ 2]}; $things held');
        expect(gaps.first, greaterThan(DoodleMemory.pages));
        expect(sceneGaps.first, greaterThan(8));
        expect(all.length, greaterThan(350));
      }
    });

    test('a strip for the foot of a page keeps to its size and to what it must not show', () {
      const size = Size(430, 140);
      for (var i = 0; i < 40; i++) {
        final spec = doodleStrip(size, i, library, avoid: {'cat', 'star', 'animals'});
        expect(spec.parts, isNotEmpty);
        for (final p in spec.parts) {
          expect((Offset.zero & size).contains(p.place.bounds.topLeft) && (Offset.zero & size).contains(p.place.bounds.bottomRight), isTrue);
        }
        for (final id in doodlesOf(spec).where((d) => !d.startsWith('!'))) {
          expect(library.byId[id]!.tags.intersection({'cat', 'star', 'animals'}), isEmpty);
        }
      }
    });
  });
}
