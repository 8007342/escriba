import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/arabic_joining.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/grading/handwriting_grader.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:flutter_test/flutter_test.dart';

const _dots = {
  'ب': 1, 'ت': 2, 'ث': 3, 'ن': 1, 'ي': 2, 'ج': 1, 'خ': 1, 'ذ': 1, 'ز': 1, 'ش': 3, 'ض': 1, 'ظ': 1, 'غ': 1, 'ف': 1, 'ق': 2, 'ة': 2,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = RefGlyphLoader();
  Future<RefGlyph?> ref(String t) => loader.find(t, ['arab']);

  test('Arabic strokes are shown, never judged', () {
    expect(ScriptInfo.of('arab').refSets, ['arab']);
    expect(ScriptInfo.of('arab').demoOnly, isTrue);
    expect(ScriptInfo.refSetsForGrading('arab'), isEmpty);
    expect(ScriptInfo.refSetsForGrading('hang'), isNotEmpty);
  });

  test('every letter has a demo; the medial ه, which no source settles, has none', () async {
    for (final l in ['ف', 'ق', 'ك', 'ه', 'ة', 'ء', 'لا']) {
      expect(await ref(l), isNotNull, reason: l);
    }
    for (final w in ['شهر', 'نهر']) {
      expect(await ref(w), isNull, reason: w);
    }
  });

  test('the directions the sources settle', () async {
    Future<(P2, P2, List<P2>)> body(String l) async {
      final m = (await ref(l))!.strokes.first.median;
      return (m.first, m.last, m);
    }

    // Clockwise on the page (y runs down): positive area.
    double area(List<P2> p) {
      var a = 0.0;
      for (var i = 0; i < p.length; i++) {
        final q = p[(i + 1) % p.length];
        a += p[i].x * q.y - q.x * p[i].y;
      }
      return a / 2;
    }

    var (a, b, _) = await body('ا');
    expect(b.y, greaterThan(a.y + 0.3), reason: 'ا runs down');
    for (final l in ['ب', 'ت', 'ث', 'ن', 'س', 'ش', 'ل', 'ي', 'ى', 'د', 'ر', 'و']) {
      (a, b, _) = await body(l);
      expect(a.x, greaterThan(b.x), reason: '$l runs right to left');
    }
    for (final l in ['ج', 'ح', 'خ']) {
      final (s, e, m) = await body(l);
      final roofEnd = m.take(m.length ~/ 3).map((p) => p.x).reduce(math.max);
      expect(roofEnd, greaterThan(s.x + 0.15), reason: '$l starts with its roof, rightwards');
      expect(e.y, greaterThan(s.y + 0.2), reason: '$l ends in its bowl');
    }
    for (final l in ['ط', 'ظ']) {
      final r = (await ref(l))!;
      expect(area(r.strokes.first.median), greaterThan(0), reason: '$l: the loop first, clockwise');
      final stem = r.strokes[1].median;
      expect(stem.last.y, greaterThan(stem.first.y + 0.3), reason: '$l: then the stem, downwards');
    }
    // The school way: the isolated ه and ة turn clockwise from the top.
    for (final l in ['ه', 'ة']) {
      final (s, _, m) = await body(l);
      expect(area(m), greaterThan(0), reason: '$l turns clockwise');
      expect(s.y, lessThan(m.map((p) => p.y).reduce(math.max) - 0.1), reason: '$l starts at the top');
    }
    // The head of ف and ق like that of و: clockwise, then the body to the left.
    for (final l in ['ف', 'ق', 'و']) {
      final (s, e, m) = await body(l);
      final head = m.take(m.indexWhere((p) => p.y > s.y + 0.05)).toList();
      expect(area(head), greaterThan(0), reason: '$l: the head turns clockwise');
      expect(e.x, lessThan(s.x - 0.1), reason: '$l ends at the left');
    }
    // ك: the body from the top, then its mark. لا: the lam from the top
    // right, then the alif from the top left, downwards.
    final kaf = (await ref('ك'))!.strokes;
    expect(kaf, hasLength(2));
    expect(kaf[0].median.last.y, greaterThan(kaf[0].median.first.y + 0.3));
    expect(kaf[0].median.last.x, lessThan(kaf[0].median.first.x - 0.2));
    final la = (await ref('لا'))!.strokes;
    expect(la, hasLength(2));
    expect(la[0].median.first.x, greaterThan(la[1].median.first.x + 0.2), reason: 'the lam first, from the right');
    for (final s in la) {
      expect(s.median.last.y, greaterThan(s.median.first.y + 0.3), reason: 'both strokes of لا run down');
    }
    (a, b, _) = await body('ء');
    expect(b.y, greaterThan(a.y + 0.1), reason: 'ء from its top');
    expect(b.x, lessThan(a.x), reason: 'ء ends at the lower left');
  });

  test('one stroke per connected piece, late stems, then every dot, then every hamza', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    final letters = learningItemsFor(cat, 'arab');
    var words = 0;
    for (final t in [
      for (final l in letters) cat.item(l.id)!.glyph,
      for (final w in wordEntriesFor(cat, 'arab', letters)) w.text,
    ]) {
      final r = await ref(t);
      if (r == null) continue;
      if (t.length > 1) words++;
      final dots = t.split('').fold(0, (n, c) => n + (_dots[c] ?? 0));
      final stems = t.split('').where('طظ'.contains).length;
      final pieces = arabicPieces(t).length;
      // The top stroke or the mark of ك, and the alif of لا, are strokes of their own.
      final hamzas = t.split('').where('أإؤئ'.contains).length;
      final tops = 'ك'.allMatches(t).length + 'لا'.allMatches(t).length;
      expect(r.strokes.length, pieces + stems + tops + dots + hamzas, reason: t);
      double length(RefStroke s) {
        var l = 0.0;
        for (var i = 1; i < s.median.length; i++) {
          l += math.sqrt(math.pow(s.median[i].x - s.median[i - 1].x, 2) + math.pow(s.median[i].y - s.median[i - 1].y, 2));
        }
        return l;
      }

      final tail = r.strokes.skip(r.strokes.length - dots - hamzas).take(dots);
      expect(tail.every((s) => length(s) < 0.12), isTrue, reason: '$t: dots come last');
      if (t.contains('لا')) continue;
      final starts = [for (final s in r.strokes.take(pieces)) s.median.map((p) => p.x).reduce(math.max)];
      for (var i = 1; i < starts.length; i++) {
        expect(starts[i], lessThan(starts[i - 1]), reason: '$t: pieces run right to left');
      }
    }
    expect(words, greaterThan(260));
  });
}
