import 'package:escriba/audio/spoken.dart';
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:escriba/scribbles/spoken_place.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });
  final library = loadShippedLibrary();

  test('every character of every shipped sentence has its place', () {
    for (final lang in scribbleLangs) {
      var i = 0;
      for (final s in loadShippedSentences(lang)) {
        final spec = compose(s, library, testPage(const ['portrait', 'phone', 'ipad'][i++ % 3]), i);
        final p = SpokenPlaces.of(spec, s);
        expect(p, isNotNull, reason: '${s.id}: ${s.text} ${[for (final t in spec.texts) if (!t.title) t.text]}');
        final gap = s.text.indexOf('{}');
        for (var k = gap; k < gap + s.answer.length; k++) {
          final stroke = p!.strokes(k.toDouble(), k + 1.0);
          expect(stroke, hasLength(1), reason: s.id);
          expect(spec.box.hits(stroke.single), isTrue);
        }
        // A word is on one line, on the paper, and outside of the box.
        for (final m in RegExp(r'\S+').allMatches(p!.text)) {
          if (m.end > gap && m.start < gap + s.answer.length) continue;
          final l = p.strokes(m.start.toDouble(), m.end.toDouble());
          for (final t in l) {
            expect(Rect.fromLTWH(-6, -6, spec.size.width + 12, spec.size.height + 12).contains(t.center), isTrue);
            expect(spec.box.holds(t.center), isFalse, reason: '${s.id} ${m.group(0)}');
          }
        }
      }
    }
  });

  test('right to left the strokes go left', () {
    final s = loadShippedSentences('he').firstWhere((s) => !s.isLetter && s.text.split('{}').first.split(' ').length > 3);
    final spec = compose(s, library, testPage('portrait'), 2), p = SpokenPlaces.of(spec, s)!;
    final line = spec.texts.firstWhere((t) => !t.title).text;
    expect(line.split(' ').length, greaterThan(1));
    expect(p.strokes(0, 1).single.center.dx, greaterThan(p.strokes(line.lastIndexOf(' ') + 1, line.lastIndexOf(' ') + 2).single.center.dx));
  });

  group('the marker', () {
    final s = loadShippedSentences('es').firstWhere((s) => s.id == 'es.home.5');
    late ScribbleSpec spec;
    late ValueNotifier<SpokenRange?> voice;
    final text = spokenText(s);
    final words = [for (final m in RegExp(r'\S+').allMatches(text)) m];

    Future<SpokenMarkerState> show(WidgetTester t, {bool still = false}) async {
      spec = compose(s, library, testPage('portrait'), 1);
      voice = ValueNotifier(null);
      await t.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: SpokenMarker(spoken: voice, spec: spec, sentence: s, reduceMotion: still),
      ));
      return t.state(find.byType(SpokenMarker));
    }

    SpokenRange at(int w, {bool certain = true}) => SpokenRange(text, words[w].start, words[w].end, certain: certain);

    testWidgets('covers the word said, one frame each, and nothing afterwards', (t) async {
      final m = await show(t);
      expect(m.covered, isNull);
      for (var w = 0; w < words.length; w++) {
        voice.value = at(w);
        await t.pump();
        expect((m.covered!.from, m.covered!.to, m.covered!.soft), (words[w].start, words[w].end, false));
        expect(t.binding.hasScheduledFrame, isFalse);
      }
      voice.value = null;
      await t.pump();
      expect(m.covered, isNull);
      expect(t.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('on some pages a line under the word, in the same place', (t) async {
      expect([for (var i = 0; i < 200; i++) if (underlinesVoice(i)) i].length, inInclusiveRange(55, 105));
      expect(underlinesVoice(12), underlinesVoice(12));
      spec = compose(s, library, testPage('portrait'), 1);
      voice = ValueNotifier(at(1));
      await t.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: SpokenMarker(spoken: voice, spec: spec, sentence: s, underline: true),
      ));
      final paint = t.widget<CustomPaint>(find.descendant(of: find.byType(SpokenMarker), matching: find.byType(CustomPaint)));
      expect((paint.painter! as SpokenPainter).line, isNot(spec.ink));
      expect(t.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('another text is not on this page', (t) async {
      final m = await show(t);
      voice.value = const SpokenRange('something else', 0, 5);
      await t.pump();
      expect(m.covered, isNull);
    });

    testWidgets('a guess glides on, covers a little more, and never goes back', (t) async {
      final m = await show(t);
      voice.value = at(0, certain: false);
      await t.pump();
      expect(m.covered!.soft, isTrue);
      expect(m.covered!.to, greaterThan(words[1].start));
      var from = m.covered!.from, to = m.covered!.to;
      // The second goes back a word.
      for (final w in [2, 1, 3, 4]) {
        voice.value = at(w, certain: false);
        for (var i = 0; i < 6; i++) {
          await t.pump(const Duration(milliseconds: 50));
          expect(m.covered!.from, greaterThanOrEqualTo(from));
          expect(m.covered!.to, greaterThanOrEqualTo(to));
          from = m.covered!.from;
          to = m.covered!.to;
        }
        expect(t.binding.hasScheduledFrame, isFalse, reason: 'it rests until the next word');
      }
      // Past the end: the last word.
      voice.value = SpokenRange(text, text.length - 1, text.length + 8, certain: false);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect((m.covered!.from, m.covered!.to), (words.last.start, words.last.end));
      voice.value = null;
      await t.pump();
      expect(m.covered, isNull);
      expect(t.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('with less motion it steps', (t) async {
      final m = await show(t, still: true);
      voice.value = at(0, certain: false);
      await t.pump();
      voice.value = at(3, certain: false);
      await t.pump();
      expect(m.covered!.from, words[3].start);
      expect(t.binding.hasScheduledFrame, isFalse);
    });
  });

  test('several words and small sentences are found too', () {
    final s = ScribbleSentence(lang: 'es', number: 1, id: 'x', text: '¿{}?', answer: 'Dónde está', title: 'Where is it?', asks: ScribbleTask.sentence);
    final p = SpokenPlaces.of(compose(s, library, testPage('portrait'), 1), s)!;
    expect(p.strokes(1, 6).single.center.dx, lessThan(p.strokes(7, 11).single.center.dx));
  });
}
