// How often is a cause proven by repair (`lib/grading/cause.dart`) the fault
// that was planted? One row for each refused attempt, to be counted by
// `causes.lua`:
//   flutter test --no-pub tool/feedback/causes_test.dart --dart-define=SCRIPTS=arab,hebr \
//     --dart-define=SEED=1 --dart-define=SEEDS=9 --dart-define=OUT=/path/rows.tsv
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/cause.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/variant_harness.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';
import 'hands.dart';
import 'measure_test.dart' show Fault, plant;

const shifts = [-0.45, -0.3, -0.2, -0.12, 0.12, 0.2, 0.3, 0.45];

/// Right [ink] with its marks moved (as shares of the letter), then with a
/// second fault beside that.
Iterable<(Fault, List<List<P2>>)> movedMarks(List<List<P2>> ink, double size, bool Function(int) isMark, math.Random r) sync* {
  final marks = [for (var i = 0; i < ink.length; i++) if (isMark(i)) i];
  if (marks.isEmpty || marks.length == ink.length) return;
  List<List<P2>> by(double x, double y) => [
    for (final (i, s) in ink.indexed) marks.contains(i) ? [for (final p in s) p + P2(x * size, y * size)] : s,
  ];
  for (final d in shifts) {
    yield (Fault('marks moved', sign: d < 0 ? -1 : 1), by(0, d));
  }
  for (final d in [-0.3, 0.3]) {
    yield (Fault('marks beside', sign: d < 0 ? -1 : 1), by(d, 0));
  }
}

void main() {
  const out = String.fromEnvironment('OUT');
  const only = String.fromEnvironment('SCRIPTS', defaultValue: 'arab');
  const from = int.fromEnvironment('SEED', defaultValue: 1), seeds = int.fromEnvironment('SEEDS', defaultValue: 1);
  const per = int.fromEnvironment('PER', defaultValue: 30);
  const words = bool.fromEnvironment('WORDS', defaultValue: true), letters_ = bool.fromEnvironment('LETTERS', defaultValue: true);
  final rows = <String>[];

  Future<void> row(String group, String script, int seed, String glyph, Fault f, Assessment a, NoteContext c, Regrade again, {double? Function()? lean, List<List<P2>>? was}) async {
    final note = chooseNote(a, c)?.id.name ?? '-';
    final causes = a.legible ? const <Cause>[] : await findCauses(a, c, again, look: Look(limit: const Duration(minutes: 1)), all: true);
    final said = [
      for (final x in causes) '${x.id.name}:${x.by.toStringAsFixed(3)}:${x.gain.toStringAsFixed(3)}:${x.letter ?? ''}:${x.rival ?? ''}',
    ];
    if (!a.legible && lean != null) {
      final k = lean();
      if (k != null && k.abs() >= 0.2) {
        final b = Bounds.of(c.ink.expand((s) => s))!;
        if ((await again([for (final s in c.ink) [for (final p in s) P2(p.x - k * (b.centerY - p.y), p.y)]])).legible) {
          said.add('${k > 0 ? 'leansRight' : 'leansLeft'}:${k.toStringAsFixed(3)}:0::');
        }
      }
    }
    // How far the place shown is from where the marks were.
    var off = '';
    final x = causes.where((x) => x.id.name.startsWith('marks')).firstOrNull;
    if (was != null && x != null) {
      final b = Bounds.of(c.ink.expand((s) => s))!, home = centroid(x.goal.expand((s) => s).toList());
      off = (centroid(was.expand((s) => s).toList()).distanceTo(home) / math.max(b.width, b.height)).toStringAsFixed(3);
    }
    rows.add([group, script, seed, glyph, f.kind, f.sign, f.letter ?? '', f.written ?? '', a.legible, note, a.feedbackKeys.contains(FeedbackKeys.tooLittleInk), off, said.join(' ')].join('\t'));
  }

  testWidgets('causes', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final judge = realJudge();
      for (final script in only.split(',')) {
        final info = ScriptInfo.of(script);
        final latin = script.startsWith('latn');
        final items = [
          for (final it in catalog.itemsForScript(script))
            if (it.glyph.runes.length == 1 && !const {'niqqud', 'stroke', 'extra', 'conjunct'}.contains(it.kind)) it,
        ];
        final st = latin ? info.trackStyle : info.styles.first, font = st.fontFamily, style = TextStyle(fontFamily: font);
        final renderer = ReferenceMaskRenderer(maxEntries: 500);
        final sets = ScriptInfo.refSetsForGrading(script);
        final step = math.max(1, items.length / per);
        for (var seed = from; letters_ && seed < from + seeds; seed++) {
          for (var k = 0; k < math.min(per, items.length); k++) {
            final i = (k * step + seed).floor() % items.length, it = items[i];
            final r = math.Random(seed * 131 + i);
            final frame = harnessFrame(square: info.cjk, text: it.glyph);
            Future<ReferenceMask> render(String g) => renderer.render(g, style, frame, styleKey: font);
            final target = await render(it.glyph), box = await render(missingGlyph);
            if (looksLikeTofu(target, box)) continue;
            final confs = [
              for (final c in catalog.confusablesOf(it))
                if (c.glyph != it.glyph && c.glyph.runes.length == 1)
                  if (await render(c.glyph) case final m when !looksLikeTofu(m, box)) m,
            ];
            final near = [for (final o in items) if (o.glyph != it.glyph && !confs.any((c) => c.glyph == o.glyph)) o]
              ..sort((a, b) => (items.indexOf(a) - i).abs().compareTo((items.indexOf(b) - i).abs()));
            final comps = [for (final o in near.take(info.cjk ? 16 : 40)) await render(o.glyph)];
            final ref = sets.isEmpty ? null : loadRef(it.glyph, sets);
            Assessment grade(List<List<P2>> ink) => const GradingPipeline().run(
              strokes: strokesOf(ink),
              frame: frame,
              target: target,
              confusables: confs,
              competitors: comps,
              profile: StyleProfile.forStyle(st.id, info.gradingKey),
              reference: ref,
              latin: latin && judge.knows(it.glyph) ? judge : null,
            );
            NoteContext about(List<List<P2>> ink) => NoteContext(text: it.glyph, script: info.gradingKey, ink: ink);
            Future<List<List<P2>>> write(String g, int s) async {
              final v = Variant('hand', natural(s));
              final own = loadRef(g, sets.isEmpty ? info.refSets : sets);
              if (own != null) return pointsOf(strokesFromRef(own, own.isCellSpace ? frame : emFrame(frame), v));
              return pointsOf(strokesFromMask(await render(g), frame, v));
            }

            Future<void> trial(Fault f, List<List<P2>> ink, {List<List<P2>>? was}) => row(
              'letters', script, seed, it.glyph, f, grade(ink), about(ink), grade,
              lean: () => leanAgainst(GridMapping(frame).strokes(strokesOf(ink)), target), was: was,
            );

            final ink = await write(it.glyph, seed * 997 + i);
            if (ink.isEmpty) continue;
            final first = grade(ink);
            await trial(const Fault('nothing'), ink);
            final b = Bounds.of(ink.expand((x) => x))!, size = math.max(b.width, b.height);
            for (final (f, bad) in plant(ink, r, size, stokesKnown: ref != null, dots: script == 'arab', foot: info.cjk ? null : frame.baselineY)) {
              if (f.kind != 'stroke turned round' && f.kind != 'strokes swapped') await trial(f, bad);
            }
            // The marks by what the script writes last, or by their size.
            final marks = {for (final m in first.detail.marks) ...m.strokes};
            bool isMark(int j) => marks.isNotEmpty ? marks.contains(j) : script == 'arab' && pathLength(ink[j]) < 0.12 * size;
            final was = [for (final (j, s) in ink.indexed) if (isMark(j)) s];
            for (final (f, bad) in movedMarks(ink, size, isMark, r)) {
              await trial(f, bad, was: f.kind == 'marks moved' ? was : null);
              if (f.kind != 'marks moved' || r.nextInt(4) > 0) continue;
              // A second fault, of an earlier rank or a later one.
              final more = [for (final x in plant(bad, r, size, dots: script == 'arab', foot: frame.baselineY)) if (const {'a dot too many', 'dot left out', 'part left out', 'a line too many', 'lean', 'width'}.contains(x.$1.kind)) x];
              if (more.isEmpty) continue;
              final (g, both) = more[r.nextInt(more.length)];
              await trial(Fault('marks moved + ${g.kind}', sign: f.sign), both);
            }
            for (final o in ([...confs, ...comps]..shuffle(r)).take(4)) {
              await trial(Fault('another letter', written: o.glyph), await write(o.glyph, seed * 997 + i));
            }
          }
        }
        if (!words) continue;
        final bench = WordBench(catalog, script);
        final joined = script == 'arab' || script == 'deva';
        for (var seed = from; seed < from + seeds; seed++) {
          for (var n = 0; n < per ~/ 2; n++) {
            final r = math.Random(seed * 8191 + n), w = bench.words[r.nextInt(bench.words.length)];
            final chars = [for (final c in w.runes) String.fromCharCode(c)];
            if (chars.length < 2 || chars.length > 9) continue;
            NoteContext about(List<List<P2>> ink) => NoteContext(text: w, script: info.gradingKey, ink: ink, isWord: true);
            Future<Assessment> grade(List<List<P2>> ink) => bench.grade(strokesOf(ink), w, w);
            final right = pointsOf(await letters(bench, chars, seed * 100 + n, joined));
            final first = await grade(right);
            await row('words', script, seed, w, const Fault('nothing'), first, about(right), grade);
            final all = Bounds.of(right.expand((s) => s))!;
            for (final d in [-0.3, 0.3]) {
              final ink = [for (final s in right) [for (final p in s) p + P2(0, d * all.height)]];
              await row('words', script, seed, w, Fault('word moved', sign: d < 0 ? -1 : 1), await grade(ink), about(ink), grade);
            }
            if (joined) {
              for (final m in first.detail.marks) {
                for (final d in shifts) {
                  final ink = [for (final (i, s) in right.indexed) m.strokes.contains(i) ? [for (final p in s) p + P2(0, d * bench.frameOf(w).unit)] : s];
                  await row('words', script, seed, w, Fault('marks moved', sign: d < 0 ? -1 : 1), await grade(ink), about(ink), grade, was: [for (final i in m.strokes) right[i]]);
                }
              }
              continue;
            }
            for (var q = 0; q < 4; q++) {
              final at = r.nextInt(chars.length);
              Fault? done;
              final ink = pointsOf(await letters(bench, chars, seed * 100 + n, joined, spoil: (k, ink) {
                if (k != at) return ink;
                final box = Bounds.of(ink.expand((s) => s))!, size = math.max(box.width, box.height);
                final all = [
                  ...plant(ink, r, size, foot: harnessFrame().baselineY),
                  ...movedMarks(ink, size, (j) => hasMarksApart(chars[at]) && pathLength(ink[j]) < 0.3 * size, r),
                ].where((f) => const {'part left out', 'a line too many', 'part moved', 'width', 'lean', 'height on the line', 'size', 'marks moved'}.contains(f.$1.kind)).toList();
                final (f, bad) = all[r.nextInt(all.length)];
                done = f;
                return bad;
              }));
              if (done != null) await row('words', script, seed, w, Fault(done!.kind, sign: done!.sign, written: chars[at]), await grade(ink), about(ink), grade);
            }
          }
        }
      }
    });
    if (out.isNotEmpty) File(out).writeAsStringSync('${rows.join('\n')}\n');
  }, timeout: const Timeout(Duration(minutes: 28)));
}
