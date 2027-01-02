// Two faults at once, and the next attempt with one of them put right
// (`r4-feedback` tasks 8 and 9). Of each pair of faults:
//   which of the two the note names, and whether it is the earlier rank;
//   after one is right, whether the green lead names that one, and never one
//   that is still there.
//   flutter test --no-pub tool/feedback/steps_test.dart --dart-define=SCRIPTS=arab,hebr
// ignore_for_file: avoid_print
import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/variant_harness.dart';
import '../../test/grading/word_harness.dart' show WordBench;
import '../../test/helpers.dart';
import 'hands.dart';

/// The notes that speak of each fault, and its rank.
const _of = <String, (int, Set<NoteId>)>{
  'left out': (2, {NoteId.missingPart, NoteId.strokeCount, NoteId.dotMissing, NoteId.headlineMissing}),
  'line more': (2, {NoteId.extraPart, NoteId.strokeCount, NoteId.oneStrokeTooMany}),
  'marks up': (3, {NoteId.marksHigh, NoteId.dotsMisplaced}),
  'marks down': (3, {NoteId.marksLow, NoteId.dotsMisplaced}),
  'narrow': (4, {NoteId.narrow}),
};

void main() {
  const only = String.fromEnvironment('SCRIPTS', defaultValue: 'arab,hebr,cyrl,grek,jpan,hang,deva,hans,latn-es,latn-fr');
  const from = int.fromEnvironment('SEED', defaultValue: 10), seeds = int.fromEnvironment('SEEDS', defaultValue: 2), per = int.fromEnvironment('PER', defaultValue: 30);

  testWidgets('steps', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final judge = realJudge();
      for (final script in only.split(',')) {
        final info = ScriptInfo.of(script), latin = script.startsWith('latn');
        final items = [
          for (final it in catalog.itemsForScript(script))
            if (it.glyph.runes.length == 1 && !const {'niqqud', 'stroke', 'extra', 'conjunct'}.contains(it.kind)) it,
        ];
        final st = latin ? info.trackStyle : info.styles.first, style = TextStyle(fontFamily: st.fontFamily);
        final renderer = ReferenceMaskRenderer(maxEntries: 500), sets = ScriptInfo.refSetsForGrading(script);
        var two = 0, named = 0, early = 0, leads = 0, leadRight = 0, still = 0, falseLead = 0;
        final wrong = <String, int>{};
        final took = <int>[];
        for (var seed = from; seed < from + seeds; seed++) {
          for (var k = 0; k < math.min(per, items.length); k++) {
            final i = (k * math.max(1, items.length / per) + seed).floor() % items.length, it = items[i];
            final frame = harnessFrame(square: info.cjk, text: it.glyph);
            Future<ReferenceMask> render(String g) => renderer.render(g, style, frame, styleKey: st.fontFamily);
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
              strokes: strokesOf(ink), frame: frame, target: target, confusables: confs, competitors: comps,
              profile: StyleProfile.forStyle(st.id, info.gradingKey), reference: ref, latin: latin && judge.knows(it.glyph) ? judge : null,
            );
            final own = loadRef(it.glyph, sets.isEmpty ? info.refSets : sets);
            List<List<P2>> hand(int s) {
              final v = Variant('hand', natural(s));
              return own != null ? pointsOf(strokesFromRef(own, own.isCellSpace ? frame : emFrame(frame), v)) : pointsOf(strokesFromMask(target, frame, v));
            }

            // The second attempt is written anew, by the same hand.
            final inks = [hand(seed * 997 + i), hand(seed * 997 + i + 50021)];
            if (inks.any((x) => x.isEmpty) || inks.any((x) => !grade(x).legible) || inks[0].length != inks[1].length) continue;
            final r = math.Random(seed * 131 + i), up = -(0.3 + 0.15 * r.nextDouble()), at = r.nextDouble() * 6.28;
            final b0 = Bounds.of(inks[0].expand((s) => s))!, size = math.max(b0.width, b0.height);
            final marks = {for (final m in grade(inks[0]).detail.marks) ...m.strokes};
            final bodies = [for (var j = 0; j < inks[0].length; j++) if (!marks.contains(j) && pathLength(inks[0][j]) > 0.25 * size) j];
            final gone = bodies.length > 1 ? bodies[r.nextInt(bodies.length)] : null;
            List<List<P2>>? spoil(List<List<P2>> ink, Set<String> faults) {
              var out = [for (final (j, s) in ink.indexed) (j, s)];
              if (faults.contains('narrow')) {
                final b = Bounds.of(ink.expand((s) => s))!;
                out = [for (final (j, s) in out) (j, [for (final p in s) P2(b.centerX + (p.x - b.centerX) * 0.55, p.y)])];
              }
              for (final (f, d) in [('marks up', up), ('marks down', -up)]) {
                if (!faults.contains(f)) continue;
                if (marks.isEmpty || marks.length == ink.length) return null;
                out = [for (final (j, s) in out) (j, marks.contains(j) ? [for (final p in s) p + P2(0, d * size)] : s)];
              }
              if (faults.contains('left out')) {
                if (gone == null) return null;
                out = [for (final x in out) if (x.$1 != gone) x];
              }
              if (faults.contains('line more')) {
                final c = P2(b0.centerX, b0.centerY);
                out = [...out, (99, [for (var k = 0; k < 14; k++) c + P2(math.cos(at), math.sin(at)) * (0.5 * size * (k / 13 - 0.5))])];
              }
              return [for (final x in out) x.$2];
            }

            final names = _of.keys.toList();
            for (final f in names) {
              for (final g in names) {
                if (names.indexOf(f) >= names.indexOf(g) || f == 'marks up' && g == 'marks down') continue;
                final first = spoil(inks[0], {f, g});
                if (first == null) continue;
                Future<TeacherNote?> note(List<List<P2>> ink, NoteMemory m) async {
                  final a = grade(ink), c = NoteContext(text: it.glyph, script: info.gradingKey, ink: ink, memory: m, itemKey: 'x');
                  final w = Stopwatch()..start();
                  final causes = a.legible ? const <Cause>[] : await findCauses(a, c, grade, look: Look(limit: const Duration(minutes: 1)));
                  if (!a.legible) took.add(w.elapsedMicroseconds);
                  return chooseNote(a, c, causes: causes);
                }

                // Put right: the first, the second, or neither.
                for (final right in [f, g, null]) {
                  final m = NoteMemory(), said = await note(first, m);
                  if (said == null || grade(first).legible) continue;
                  if (right == null) {
                    two++;
                    final ofF = _of[f]!.$2.contains(said.id), ofG = _of[g]!.$2.contains(said.id);
                    if (ofF || ofG) {
                      named++;
                      if (_of[f]!.$1 == _of[g]!.$1 || ofF) {
                        early++;
                      } else {
                        wrong['$f+$g: ${said.id.name}'] = (wrong['$f+$g: ${said.id.name}'] ?? 0) + 1;
                      }
                    }
                  }
                  final next = spoil(inks[1], {f, g}.difference({right}))!;
                  final lead = (await note(next, m))?.lead;
                  final about = lead == null ? null : {for (final x in {f, g}) if (_of[x]!.$2.contains(lead.was)) x};
                  if (right == null) {
                    still++;
                    if (lead != null) {
                      falseLead++;
                      wrong['still $f+$g, lead ${lead.was!.name}'] = (wrong['still $f+$g, lead ${lead.was!.name}'] ?? 0) + 1;
                    }
                  } else if (lead != null) {
                    leads++;
                    if (about!.contains(right)) {
                      leadRight++;
                    } else {
                      wrong['right $right of $f+$g, lead ${lead.was!.name}'] = (wrong['right $right of $f+$g, lead ${lead.was!.name}'] ?? 0) + 1;
                    }
                  }
                }
              }
            }
          }
        }
        print('${script.padRight(8)} two faults refused $two, one named $named, the earlier rank $early; leads $leads, of what was put right $leadRight; nothing put right $still, leads $falseLead; search ${[for (final p in [0.5, 0.95]) (took..sort())[((took.length - 1) * p).round()] ~/ 1000]} ms (middle, 95 of 100)  $wrong');
      }
    });
  }, timeout: const Timeout(Duration(minutes: 20)));
}
