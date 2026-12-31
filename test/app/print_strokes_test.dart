import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/grading/handwriting_grader.dart';
import 'package:escriba/ink/model.dart' show LessonFrame;
import 'package:escriba/ink/writing_canvas.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'app_helpers.dart';

const _latn =
    'A B C D E F G H I J K L M N O P Q R S T U V W X Y Z a b c d e f g h i j k l m n o p q r s t u v w x y z À Á Â Ã Ä Å Æ Ç È É Ê Ë Ì Í Î Ï Ñ Ò Ó Ô Õ Ö Ù Ú Û Ü à á â ã ä å æ ç è é ê ë ì í î ï ñ ò ó ô õ ö ù ú û ü ÿ Ā ā Ă ă Ć ć Č č Đ đ Ē ē Ī ī Ō ō Œ Š š Ÿ Ž ž Ș ș Ț ț';
const _cyrl =
    'Ё Ѓ Ѕ Ј Љ Њ Ќ Џ А Б В Г Д Е Ж З И Й К Л М Н О П Р С Т У Ф Х Ц Ч Ш Щ Ъ Ы Ь Э Ю Я а б в г д е ж з и й к л м н о п р с т у ф х ц ч ш щ ъ ы ь э ю я ё ѓ ѕ ј љ њ ќ џ';
const _grek =
    'Α Β Γ Δ Ε Ζ Η Θ Ι Κ Λ Μ Ν Ξ Ο Π Ρ Σ Τ Υ Φ Χ Ψ Ω ά έ ή ί α β γ δ ε ζ η θ ι κ λ μ ν ξ ο π ρ ς σ τ υ φ χ ψ ω ό ύ ώ';
const _deva = 'अ आ उ ऊ ओ क ख ग घ थ द ध न फ ब भ म र व स';

Map<String, dynamic> _json(String p) => jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

/// Records every reference the grader is offered.
class _Spy extends FakeGrader {
  final offered = <RefGlyph?>[];

  @override
  Future<CompletionEstimate> estimate({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    String? styleKey,
    String? script,
    RefGlyph? reference,
  }) {
    offered.add(reference);
    return super.estimate(strokes: strokes, frame: frame, glyph: glyph, style: style, reference: reference);
  }

  @override
  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    List<String> competitors = const [],
    String? styleKey,
    StyleProfile? profile,
    RefGlyph? reference,
  }) {
    offered.add(reference);
    return super.grade(strokes: strokes, frame: frame, glyph: glyph, style: style, reference: reference);
  }
}

const _hebr = 'א ב ג ד ה ו ז ח ט י כ ך ל מ ם נ ן ס ע פ ף צ ץ ק ר ש ת';

void main() {
  final refs = <String, Map<String, RefGlyph>>{};
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    installScriptFonts();
    await testCatalog();
    for (final (set, letters) in [('latn', _latn), ('cyrl', _cyrl), ('grek', _grek), ('deva', _deva), ('hebr', _hebr)]) {
      refs[set] = loadRefs(letters.split(' ').where((g) => g.isNotEmpty).toList(), set: set);
    }
  });

  test('print strokes are shown, never judged', () async {
    for (final id in ['latn', 'cyrl', 'deva', 'hebr']) {
      expect(ScriptInfo.of(id).refSets, [id]);
      expect(ScriptInfo.of(id).demoOnly, isTrue, reason: id);
      expect(ScriptInfo.refSetsForGrading(id), isEmpty, reason: id);
      expect(ScriptInfo.of(id).styles.map((s) => s.fontFamily), contains(ScriptInfo.of(id).demoFont));
    }
  });

  test('exactly the letters the research gives a demo, less those held with a reason', () {
    final templates = _json('tool/refs/print/templates.json');
    final marks = _json('tool/refs/print/marks.json');
    for (final (set, letters, file) in [
      ('latn', _latn, 'latin-cyrillic'),
      ('cyrl', _cyrl, 'latin-cyrillic'),
      ('grek', _grek, 'greek'),
      ('deva', _deva, 'hebrew-devanagari'),
      ('hebr', _hebr, 'hebrew-devanagari'),
    ]) {
      final all = _json('docs/research/$file-stroke-order/ductus.json')['letters'];
      final ready = <String>{};
      for (final l in (all is Map ? [for (final e in all.entries) if ((e.key as String).startsWith(set)) e.value] : all as List)) {
        final forms = (l as Map)['forms'] as Map;
        final f = forms[switch (set) { 'deva' => 'isolated', 'hebr' => 'block', _ => 'print' }] as Map?;
        // A letter the sources settle is ready; one shown on weaker
        // evidence says so.
        final weak = f?['demo_evidence'];
        if (f?['ready'] != true && weak == null) continue;
        if (f!['ready'] == true) {
          expect((f['sources'] as List).toSet().length, greaterThanOrEqualTo(2), reason: l['glyph'] as String);
        } else {
          expect(['two sources', 'one source', 'general rule'], contains(weak), reason: l['glyph'] as String);
        }
        ready.add(l['glyph'] as String);
      }
      // Letters made by rule: the base letter, then its mark.
      for (final m in ((marks[set] ?? const {}) as Map).values) {
        ready.addAll((m as Map).keys.cast<String>());
      }
      final more = File('tool/refs/print/templates-$set.json');
      final held = {
        ...((templates[set] ?? const {}) as Map)['hold'] as Map? ?? const {},
        if (more.existsSync()) ..._json(more.path)['hold'] as Map,
      };
      expect(ready.containsAll(held.keys), isTrue);
      expect(held.values.every((why) => (why as String).isNotEmpty), isTrue);
      final shown = (_json('assets/refs/$set/index.json')['glyphs'] as List).cast<String>().toSet();
      expect(shown, letters.split(' ').where((g) => g.isNotEmpty).toSet());
      expect(shown, ready.difference(held.keys.toSet()), reason: set);
      final files = Directory('assets/refs/$set').listSync().length;
      // Its index, and the notice of an MIT source.
      expect(files, shown.length + (set == 'hebr' ? 2 : 1), reason: '$set: no stray files');
    }
  });

  test('evidence borrowed from Latin is marked, weaker evidence is named, and a made letter names its parts', () {
    for (final set in refs.keys) {
      for (final g in refs[set]!.keys) {
        final j = _json(RefGlyphLoader.assetPath(set, g));
        final weak = j['evidence'];
        if (weak == null) {
          expect((j['sources'] as List).length, greaterThanOrEqualTo(2), reason: g);
        } else {
          expect(['two sources', 'one source', 'general rule'], contains(weak), reason: g);
          expect(j['sources'], isNotEmpty, reason: g);
        }
        if (j['borrowedFrom'] case final Map from) {
          expect(set, isNot('latn'), reason: g);
          expect(j['source'], contains('borrowed from Latin ${from['glyph']}'));
        }
        if (j['composedFrom'] case final Map parts) {
          expect(weak, 'general rule', reason: g);
          final base = refs[set]![parts['base']] ?? refs['latn']![parts['base']];
          // The base letter's strokes come first (ı is a bare stem).
          if (base != null) expect(refs[set]![g]!.strokes.length, greaterThanOrEqualTo(base.strokes.length), reason: g);
        }
      }
    }
  });

  group('the order and directions the sources give', () {
    /// Turning of a path on the page, in turns: clockwise is positive.
    double turning(Iterable<P2> path) {
      final p = path.toList();
      var sum = 0.0;
      for (var i = 2; i < p.length; i++) {
        final a = math.atan2(p[i - 1].y - p[i - 2].y, p[i - 1].x - p[i - 2].x);
        var d = math.atan2(p[i].y - p[i - 1].y, p[i].x - p[i - 1].x) - a;
        if (d > math.pi) d -= 2 * math.pi;
        if (d < -math.pi) d += 2 * math.pi;
        // A hairpin (retrace) has no turning direction.
        if (d.abs() < 2.6) sum += d;
      }
      return sum / (2 * math.pi);
    }

    List<List<P2>> strokes(String set, String g) => [for (final s in refs[set]![g]!.strokes) s.median];

    test('pen-downs stay in the accepted range', () {
      final all = _json('docs/research/latin-cyrillic-stroke-order/ductus.json')['letters'] as Map;
      for (final e in all.entries) {
        final set = (e.key as String).split('.').first, g = e.value['glyph'] as String;
        final r = refs[set]?[g];
        if (r == null) continue;
        // The fewest and the most pen-downs the sources accept.
        final ok = (e.value['forms']['print']['accepted_pen_downs'] as List?)?.cast<int>();
        if (ok == null) continue;
        expect(r.strokes.length, inInclusiveRange(ok.reduce(math.min), ok.reduce(math.max)), reason: g);
      }
    });

    test('round letters turn anticlockwise, bowls on a stem clockwise', () {
      for (final (set, letters) in [('latn', 'c o e C O'), ('cyrl', 'с о е С О б')]) {
        for (final g in letters.split(' ')) {
          final s = strokes(set, g);
          expect(s, hasLength(1), reason: g);
          expect(turning(s.single), lessThan(-0.35), reason: '$g turns anticlockwise');
        }
      }
      for (final g in ['d', 'g', 'q']) {
        final m = strokes('latn', g).single;
        expect(turning(m.take(m.length ~/ 2)), lessThan(-0.2), reason: '$g: bowl first, anticlockwise');
      }
      for (final (set, letters) in [('latn', 'B P p'), ('cyrl', 'В Р в р')]) {
        for (final g in letters.split(' ')) {
          final s = strokes(set, g);
          expect(s, hasLength(2), reason: g);
          expect(s[0].last.y, greaterThan(s[0].first.y + 0.3), reason: '$g: the stem first, down');
          expect(turning(s[1]), greaterThan(0.35), reason: '$g: then the bowl, clockwise');
        }
      }
    });

    test('stems are pulled down, bars run right, dots come last', () {
      for (final (set, letters) in [('latn', 'b h i j k l m n p r t u H K'), ('cyrl', 'к н К Н р')]) {
        for (final g in letters.split(' ')) {
          final m = strokes(set, g).first;
          expect(m[3].y, greaterThan(m[0].y + 0.05), reason: '$g starts downwards');
        }
      }
      for (final (set, g) in [('latn', 't'), ('latn', 'H'), ('cyrl', 'н'), ('cyrl', 'Н')]) {
        final m = strokes(set, g).last;
        expect(m.last.x, greaterThan(m.first.x + 0.15), reason: '$g: the bar last, rightwards');
        expect((m.last.y - m.first.y).abs(), lessThan(0.02));
      }
      for (final g in ['i', 'j']) {
        expect(pathLength(strokes('latn', g).last), lessThan(0.06), reason: '$g: the dot last');
      }
    });

    test('Devanagari: parts, then the upright down, the headline last and rightwards', () {
      for (final g in _deva.split(' ')) {
        final s = strokes('deva', g);
        // Two sources draw the upper stroke of ओ after the headline.
        final head = s[s.length - (g == 'ओ' ? 2 : 1)];
        expect(head.last.x, greaterThan(head.first.x + 0.15), reason: '$g headline');
        expect((head.last.y - head.first.y).abs(), lessThan(0.001), reason: '$g headline is level');
        for (final m in s) {
          final dx = (m.last.x - m.first.x).abs();
          if (dx < 0.001) expect(m.last.y, greaterThan(m.first.y + 0.4), reason: '$g upright');
        }
      }
      // An open top on the left keeps ध and भ from घ and म.
      double left(String g) => strokes('deva', g).last.first.x - strokes('deva', g).expand((s) => s).map((p) => p.x).reduce(math.min);
      for (final g in ['ध', 'भ', 'थ']) {
        expect(left(g), greaterThan(0.2), reason: g);
      }
      for (final g in ['घ', 'म']) {
        expect(left(g), lessThan(0.1), reason: g);
      }
    });
  });

  learning.Card card(String script, String glyph, String id, {String? hand}) => learning.Card(
    hand: hand,
    itemId: id,
    script: script,
    assistance: learning.Assistance.trace,
    isNew: true,
    isReview: false,
  );

  const button = Key('practice-demo');
  const page = Size(1180, 820);

  // Every Latin and Russian letter has a demo now; Devanagari still has letters without.
  for (final (script, ready, String? unready, otherHand) in [
    ('latn-en', 'b', null, 'latn-school'),
    ('cyrl', 'в', null, 'cyrl-cursive'),
    ('deva', 'क', 'ट', 'deva-hand'),
  ]) {
    testWidgets('$script: a demo for $ready, none for ${unready ?? 'a letter without strokes'} or another hand, none for the grader', (tester) async {
      final spy = _Spy();
      final s = await testServices(
        grader: spy,
        profile: calibratedProfile(targets: [script]),
        refFinder: (g, sets) async => sets.isEmpty ? null : refs[sets.single]?[g],
      );
      final p = (await pumpReal(tester, page, s)).practice as PracticeController;
      String id(String g) => s.itemsFor(script).firstWhere((i) => s.catalog.item(i.id)!.glyph == g).id;

      if (unready != null) {
        p.present(card(script, unready, id(unready)));
        await tester.pump(const Duration(milliseconds: 100));
        expect(p.demo, isNull);
        expect(find.byKey(button), findsNothing);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(StrokeOrderDemo), findsNothing);
      }

      p.present(card(script, ready, id(ready)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(p.demo, isNotNull);
      expect(find.byKey(button), findsOneWidget);
      final slot = find.byKey(const Key('slot-target'));
      LessonFrame? frame() =>
          tester.widget<WritingCanvas>(find.descendant(of: slot, matching: find.byType(WritingCanvas))).frame;
      final (before, at) = (frame()!, tester.getRect(slot));
      await tester.tap(find.byKey(button));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(StrokeOrderDemo), findsOneWidget);
      expect(tester.getRect(slot), at, reason: 'the box stays where it is');
      expect(
        (frame()!.left, frame()!.top, frame()!.width, frame()!.unit, frame()!.baselineY),
        (before.left, before.top, before.width, before.unit, before.baselineY),
      );

      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
      await tester.pump(const Duration(seconds: 3));
      await p.submitAttempt();
      await tester.pump(const Duration(milliseconds: 100));
      expect(spy.calls, greaterThan(0));
      expect(spy.estimates, greaterThan(0));
      expect(spy.offered.every((r) => r == null), isTrue, reason: 'no strokes reach the check or the grade');
      expect(p.strokeHint, isNull);
      expect(await s.refs(ready, ScriptInfo.refSetsForGrading(script)), isNull);

      // The strokes fit one font: the other hand gets no demo.
      final second = ScriptInfo.of(script).secondHand?.id == otherHand;
      if (!second) await s.voteStyle(otherHand, true);
      p.present(card(script, ready, id(ready), hand: second ? otherHand : null));
      await tester.pump(const Duration(milliseconds: 100));
      expect(p.demo, isNull);
      expect(find.byKey(button), findsNothing);
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
