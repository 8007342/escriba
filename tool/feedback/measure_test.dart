// How often is each note of the teacher true when it is given?
//   flutter test --no-pub tool/feedback/measure_test.dart --dart-define=SEED=100 --dart-define=OUT=/path/table.md
//
// One known fault is planted in ink that is otherwise right, and the note must
// name that fault in its place. Letters: simulated hands over the model fonts
// and the stroke data, and letters of real people (UJI, the writers held out).
// Words: one letter of a word wrong or faulty. What it cannot show: the faults
// that real learners make, and how often each of them is made.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/variant_harness.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';
import '../uji/print_words.dart' show PrintWord, Slip, askedFor, handsOf, printWord;
import '../uji/uji.dart';
import 'hands.dart';

/// What was planted.
class Fault {
  const Fault(this.kind, {this.at = const [], this.from = const [], this.stroke, this.also, this.written, this.sign = 0, this.letter, this.span, this.want, this.have});

  final String kind;

  /// Where it is on the ink, and where the piece belongs.
  final List<P2> at, from;
  final int? stroke, also;

  /// The letter that was written instead.
  final String? written;
  final int sign;

  /// The letter of a word it is in, and its place along the line.
  final int? letter;
  final (double, double)? span;
  final int? want, have;
}

typedef Trial = ({String set, Fault fault, Assessment a, NoteContext c, Assessment Function(List<List<P2>>)? again});

/// Share of the marks' points that lie at [place].
double at(Iterable<NoteMark> marks, List<P2> place, double tol) {
  final pts = [for (final m in marks) ...m.points];
  if (pts.isEmpty || place.isEmpty) return 0;
  final p = resample(place, 60);
  return pts.where((q) => p.any((x) => x.distanceTo(q) <= tol)).length / pts.length;
}

/// Every planted fault that suits [ink], as (fault, faulty ink).
List<(Fault, List<List<P2>>)> plant(List<List<P2>> ink, math.Random r, double size, {bool stokesKnown = false, bool dots = false, double tap = 0.08, double? foot, double much = 1}) {
  final out = <(Fault, List<List<P2>>)>[];
  final n = ink.length;
  bool long(List<P2> s) => pathLength(s) > 0.3 * size;
  final body = [for (var i = 0; i < n; i++) if (pathLength(ink[i]) > tap * size) i];
  final longs = [for (final i in body) if (long(ink[i])) i];
  List<List<P2>> with_(int i, List<List<P2>> put) => [...ink.take(i), ...put, ...ink.skip(i + 1)];
  if (body.length > 1) {
    final i = body[r.nextInt(body.length)];
    out.add((Fault('part left out', at: ink[i], stroke: i, want: n, have: n - 1), with_(i, const [])));
  }
  if (longs.isNotEmpty) {
    final i = longs[r.nextInt(longs.length)];
    final s = resample(ink[i], 40), cut = 40 - 12 - r.nextInt(8);
    out.add((Fault('stroke cut short', at: s.sublist(cut), stroke: i), with_(i, [s.sublist(0, cut)])));
    final to = P2((r.nextBool() ? 1 : -1) * 0.28 * size, (r.nextBool() ? 1 : -1) * 0.2 * size);
    if (body.length > 1) {
      final moved = [for (final p in ink[i]) p + to];
      out.add((Fault('part moved', at: moved, from: ink[i], stroke: i), with_(i, [moved])));
    }
    if (stokesKnown && body.length > 1) {
      out.add((Fault('stroke turned round', stroke: i), with_(i, [ink[i].reversed.toList()])));
    }
    if (stokesKnown) {
      out.add((Fault('stroke in two', stroke: i, want: n, have: n + 1), with_(i, [s.sublist(0, 20), s.sublist(19)])));
    }
  }
  if (stokesKnown && n > 2) {
    final i = r.nextInt(n - 1);
    out.add((Fault('strokes swapped', stroke: i, also: i + 1), [...ink.take(i), ink[i + 1], ink[i], ...ink.skip(i + 2)]));
  }
  final b = Bounds.of(ink.expand((s) => s))!;
  {
    // A line that has no business there.
    final a = r.nextDouble() * 6.28, l = (0.35 + 0.2 * r.nextDouble()) * size;
    final c = P2(b.minX + r.nextDouble() * b.width, b.minY + r.nextDouble() * b.height);
    final line = [for (var k = 0; k < 14; k++) c + P2(math.cos(a), math.sin(a)) * (l * (k / 13 - 0.5))];
    out.add((Fault('a line too many', at: line, stroke: n, want: n, have: n + 1), [...ink, line]));
    final zig = [for (var k = 0; k < 14; k++) P2(b.minX + b.width * k / 13, k.isEven ? b.minY : b.maxY)];
    out.add((Fault('scribbled over', at: zig, want: n, have: n + 1), [...ink, zig]));
  }
  final c = P2(b.centerX, foot ?? b.maxY);
  List<List<P2>> warp(P2 Function(P2) f) => [for (final s in ink) [for (final p in s) f(p)]];
  for (final sign in [-1, 1]) {
    final big = sign > 0;
    out.addAll([
      (Fault('size', sign: sign), warp((p) => c + (p - c) * math.pow(big ? 1.45 : 0.62, much).toDouble())),
      (Fault('width', sign: sign), warp((p) => P2(c.x + (p.x - c.x) * (big ? 1.7 : 0.58), p.y))),
      (Fault('height on the line', sign: sign), warp((p) => p + P2(0, sign * 0.22 * much * size))),
      (Fault('lean', sign: sign), warp((p) => P2(p.x + sign * 0.36 * (c.y - p.y), p.y))),
      (Fault('beside the middle', sign: sign), warp((p) => p + P2(sign * 0.36 * size, 0))),
    ]);
  }
  final taps = [for (var i = 0; i < n; i++) if (!body.contains(i)) i];
  if (dots && taps.isNotEmpty) {
    final i = taps[r.nextInt(taps.length)];
    out.add((Fault('dot left out', at: ink[i], want: taps.length, have: taps.length - 1), with_(i, const [])));
    final side = P2(0.14 * size, 0);
    out.add((Fault('a dot too many', at: [for (final p in ink[i]) p + side], want: taps.length, have: taps.length + 1),
        [...ink, [for (final p in ink[i]) p + side]]));
  }
  return out;
}

/// Whether [n] is true of a trial.
bool isTrue(TeacherNote n, Trial t) {
  final f = t.fault;
  final b = Bounds.of(t.c.ink.expand((s) => s))!;
  // Ghosts are laid on the size of the ink that is there, so they are less
  // exact than marks on the ink; and people's letters are less like the font.
  final wide = t.set.startsWith('latn ') || const {NoteId.missingPart}.contains(n.id);
  final tol = (wide ? 0.18 : 0.12) * (t.c.isWord ? b.height : math.max(b.width, b.height));
  final main = n.marks.where((m) => m.main && m.form != MarkForm.underline);
  final ghosts = main.where((m) => m.form == MarkForm.ghost), rings = main.where((m) => m.form == MarkForm.ring);
  bool there(Iterable<NoteMark> m, List<P2> place) => at(m, place, tol) >= 0.6;
  // Another letter was written: the advice is good when following it helps.
  bool helps() {
    final again = t.again;
    if (f.kind != 'another letter' || again == null) return false;
    final cut = {for (final m in rings) ...m.points};
    return again([
      for (final s in t.c.ink) if ([for (final p in s) if (!cut.contains(p)) p] case final l when l.length > 1) l,
      for (final m in ghosts) m.points,
    ]).legible;
  }

  if (t.c.isWord && f.letter != null && n.letter != null && n.id != NoteId.readsAs) {
    // The letter named must be the one that is wrong; with a cause, it too.
    if (n.letter != t.set.split('|').last) return false;
    if (n.id == NoteId.letterUnclear || !f.kind.startsWith('letter: ')) return true;
    return switch (n.id) {
      NoteId.missingPart => f.kind.contains('left out') || f.kind.contains('cut short'),
      NoteId.strokeShort => f.kind.contains('cut short'),
      NoteId.extraPart => f.kind.contains('too many'),
      NoteId.outOfPlace => f.kind.contains('moved'),
      NoteId.strokeCount || NoteId.oneStrokeTooMany => f.kind.contains('left out') || f.kind.contains('too many'),
      NoteId.strokeOrder => f.kind.contains('swapped'),
      NoteId.strokeDirection => f.kind.contains('turned'),
      _ => false,
    };
  }
  switch (n.id) {
    case NoteId.different:
      return f.kind != 'nothing';
    case NoteId.letterCase:
      // No case here writes a big letter for a small one.
      return false;
    case NoteId.readsAs:
      return f.written == n.other;
    case NoteId.missingPart:
      return const {'part left out', 'stroke cut short'}.contains(f.kind) && there(ghosts, f.at) || f.kind == 'no headline' || helps();
    case NoteId.extraPart:
      return const {'a line too many', 'scribbled over'}.contains(f.kind) && there(rings, f.at) || helps();
    case NoteId.outOfPlace:
      return f.kind == 'part moved' && at(rings, f.at, tol) >= 0.5 && at(ghosts, f.from, tol) >= 0.5 || helps();
    case NoteId.scribble:
      return f.kind == 'scribbled over' || f.kind == 'a line too many';
    case NoteId.strokeCount || NoteId.oneStrokeTooMany:
      // What it says is so; that the letter is another one it cannot say.
      return n.want != n.have && t.c.ink.length == n.have && (f.want == null || f.want == n.want);
    case NoteId.strokeDirection:
      return f.kind == 'stroke turned round' && _is(n, t, f.stroke!);
    case NoteId.strokeOrder:
      return f.kind == 'strokes swapped' && _is(n, t, f.stroke! + 1);
    case NoteId.strokeShort:
      return f.kind == 'stroke cut short' && _is(n, t, f.stroke!);
    case NoteId.dotMissing || NoteId.dotExtra when !t.c.isWord && t.set.startsWith('arab'):
      // By what is known of the letters, not by the grader's own counting.
      final written = arabDots(f.written ?? t.c.text) + (f.kind == 'dot left out' ? -1 : f.kind == 'a dot too many' ? 1 : 0);
      final lost = f.kind == 'part left out' ? 1 : 0;
      return n.want == arabDots(t.c.text) && (n.have == written || n.have == written - lost);
    case NoteId.dotMissing || NoteId.dotExtra when t.c.isWord && f.kind == 'another letter':
      final more = _dotsOf(f.written!) - _dotsOf(t.c.text);
      return n.id == NoteId.dotMissing ? more < 0 : more > 0;
    case NoteId.dotMissing:
      return f.kind == 'dot left out' && (n.marks.isEmpty || there(n.marks, f.at) || at(n.marks, f.at, 2 * tol) > 0);
    case NoteId.dotExtra:
      return f.kind == 'a dot too many';
    case NoteId.dotsMisplaced || NoteId.dotsCheck:
      return f.kind.contains('dot') || f.kind == 'another letter';
    case NoteId.headlineMissing || NoteId.headlineShort:
      return f.kind == 'no headline' ||
          const {'part left out', 'stroke cut short', 'part moved'}.contains(f.kind) && at(n.marks, f.from.isEmpty ? f.at : f.from, tol) >= 0.25;
    case NoteId.letterMissing:
      return f.kind == 'letter left out' && n.letter == t.set.split('|').last;
    case NoteId.letterUnclear:
      return f.letter != null && n.letter == t.set.split('|').last;
    case NoteId.stretch:
      final m = n.marks.firstWhere((m) => m.main).points, s = f.span;
      return s != null && math.min(m.last.x, s.$2) - math.max(m.first.x, s.$1) > 0.3 * (s.$2 - s.$1);
    case NoteId.larger || NoteId.smaller:
      return f.kind == 'size' && (f.sign < 0) == (n.id == NoteId.larger);
    case NoteId.wider || NoteId.narrower:
      return f.kind == 'width' && (f.sign < 0) == (n.id == NoteId.wider);
    case NoteId.tooHigh || NoteId.tooLow:
      return f.kind == 'height on the line' && (f.sign < 0) == (n.id == NoteId.tooHigh);
    case NoteId.leansRight || NoteId.leansLeft:
      return f.kind == 'lean' && (f.sign > 0) == (n.id == NoteId.leansRight);
    case NoteId.marksHigh || NoteId.marksLow:
      return f.kind == 'marks moved' && (f.sign < 0) == (n.id == NoteId.marksHigh);
    case NoteId.narrow || NoteId.wide:
      return f.kind == 'width' && (f.sign < 0) == (n.id == NoteId.narrow);
    case NoteId.unreadInk || NoteId.cannotTell || NoteId.traceOnce || NoteId.letGo:
      return false;
    case NoteId.centre:
      return f.kind == 'beside the middle' || t.c.cells && f.kind == 'height on the line';
    case NoteId.closeTo || NoteId.movement || NoteId.fixed:
      return false;
    case NoteId.tapOnly:
      return math.max(b.width, b.height) < 0.25 * _size(t);
  }
}

double _size(Trial t) {
  // The em of the lesson.
  return harnessFrame().unit;
}

int _dotsOf(String w) => [for (final r in w.runes) arabDots(String.fromCharCode(r))].fold(0, (a, b) => a + b);

/// The dots of an Arabic letter.
int arabDots(String g) => switch (g) {
  'ب' || 'ج' || 'خ' || 'ذ' || 'ز' || 'ض' || 'ظ' || 'غ' || 'ف' || 'ن' => 1,
  'ت' || 'ق' || 'ي' || 'ة' => 2,
  'ث' || 'ش' => 3,
  _ => 0,
};

bool _is(TeacherNote n, Trial t, int stroke) {
  final own = t.c.ink[stroke], m = n.marks.firstWhere((m) => m.form == MarkForm.swash || m.form == MarkForm.ring).points;
  return own.first == m.first && own.last == m.last;
}

class Tally {
  int fired = 0, right = 0;
  final Map<String, int> wrong = {};
  void add(bool ok, String why) {
    fired++;
    ok ? right++ : wrong[why] = (wrong[why] ?? 0) + 1;
  }

  String get share => fired == 0 ? '–' : '${(100 * right / fired).round()}%';
  String get worst {
    final l = wrong.keys.toList()..sort((a, b) => wrong[b]! - wrong[a]!);
    return l.take(5).map((k) => '$k ${wrong[k]}').join(', ');
  }
}

void main() {
  const out = String.fromEnvironment('OUT');
  const seed = int.fromEnvironment('SEED');
  const per = int.fromEnvironment('PER', defaultValue: 12);
  // By the kind of ink, then by note.
  final asCandidate = <String, Map<String, Tally>>{}, asShown = <String, Map<String, Tally>>{};
  final failed = <String, int>{}, looks = <String>[], leans = <String>[], miss = <String>[], words = <String>[];

  // [own]: what the notes said of the hand itself, before a fault was planted
  // in it: whether that was true nobody knows, so it is not counted again.
  void count(String group, Trial t, {Set<NoteId> own = const {}}) {
    // What a letter with a part missing reads as has no answer to compare with.
    if (const {'part left out', 'stroke cut short', 'dot left out', 'letter: part left out', 'letter: stroke cut short'}.contains(t.fault.kind)) {
      own = {...own, NoteId.readsAs};
    }
    final a = t.a;
    final all = [for (final n in a.legible ? yellowNotes(a, t.c) : redNotes(a, t.c)) if (!own.contains(n.id)) n];
    void tally(Map<String, Map<String, Tally>> into, TeacherNote n) {
      final name = '${n.id.name}${n.id == NoteId.stretch ? ' ${t.set.split(' ').first}' : ''}${n.letter != null && n.id != NoteId.letterUnclear ? ' (letter named)' : ''}';
      ((into[group] ??= {})[name] ??= Tally()).add(isTrue(n, t), '${t.fault.kind} ${t.set.split('|').first}');
    }

    if (a.detail.letters.isEmpty || a.legible) {
      for (final n in all) {
        tally(asCandidate, n);
      }
    }
    if (chooseNote(a, t.c) case final n? when !own.contains(n.id)) tally(asShown, n);
    for (final n in redNotes(a, t.c)) {
      if (!a.legible && n.id == NoteId.missingPart) {
        final h = a.highlight;
        miss.add('$group ${t.fault.kind}\t${t.set}\t${isTrue(n, t)}\t${totalLength(n.marks.map((m) => m.points)) / a.detail.modelLength}\t'
            '${n.marks.length}\t${h.extra.length}\t${a.scores.extraInk}\t${a.scores.coverage}\t${a.scores.match}\t${a.detail.inkLength / a.detail.modelLength}');
      }
    }
    if (!a.legible && !a.byEye && a.reading != null && group.startsWith('print')) {
      final n = chooseNote(a, t.c)!;
      if (n.letter != null) {
        final off = a.reading!.where((l) => !l.right).toList();
        final l = off.firstWhere((l) => l.letter == n.letter);
        words.add('${n.id.name}\t${isTrue(n, t)}\t${l.closeness}\t${off.length}\t${a.reading!.length}\t${a.reading!.where((l) => l.right).map((l) => l.closeness).fold(1.0, math.min)}\t${t.fault.kind}\t${t.set}\t${n.other}');
      }
    }
    if (a.detail.lean case final l?) leans.add('$group ${t.fault.kind}\t${t.fault.sign}\t$l\t${t.set}');
    failed['$group ${a.legible ? 'passed' : 'failed'}'] = (failed['$group ${a.legible ? 'passed' : 'failed'}'] ?? 0) + 1;
    if (!a.legible && a.confusedWith != null) {
      final m = a.confusableMatches[a.confusedWith];
      final l = a.detail.look;
      looks.add('$group ${t.fault.kind}\t${t.fault.written == a.confusedWith}\t${m?.toStringAsFixed(3)}\t${a.scores.match.toStringAsFixed(3)}\t'
          '${l?.ratio.toStringAsFixed(3)}\t${l?.distance.toStringAsFixed(3)}\t${t.set}\t${t.fault.written}\t${a.confusedWith}');
    }
  }

  testWidgets('letters of simulated hands', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final kinds = {for (final MapEntry(:key, :value) in harnessScripts.entries) key: value.kinds, 'hang': ['jamo', 'syllable', 'letter', 'vowel', 'consonant']};
      for (final script in ['cyrl', 'arab', 'hebr', 'deva', 'jpan', 'hans', 'hang', 'grek']) {
        final info = ScriptInfo.of(script);
        final items = [
          for (final it in catalog.itemsForScript(script))
            if (it.glyph.runes.length == 1 && (kinds[script] == null || script == 'hang' || kinds[script]!.contains(it.kind))) it,
        ];
        final font = info.styles.first.fontFamily, style = TextStyle(fontFamily: font);
        final renderer = ReferenceMaskRenderer(maxEntries: 400);
        final step = math.max(1, items.length ~/ per);
        final sets = ScriptInfo.refSetsForGrading(script);
        for (var i = seed % step; i < items.length; i += step) {
          final it = items[i];
          final r = math.Random(seed * 131 + i);
          final frame = harnessFrame(square: info.cjk, text: it.glyph);
          Future<ReferenceMask> render(String g) => renderer.render(g, style, frame, styleKey: font);
          final target = await render(it.glyph), box = await render(missingGlyph);
          if (looksLikeTofu(target, box)) continue;
          final confs = [
            for (final c in [...catalog.confusablesOf(it), ?catalog.falseFriendOf(it)])
              if (c.glyph != it.glyph && c.glyph.runes.length == 1)
                if (await render(c.glyph) case final m when !looksLikeTofu(m, box)) m,
          ];
          final near = [...items]..sort((a, b) => (items.indexOf(a) - i).abs().compareTo((items.indexOf(b) - i).abs()));
          final comps = [for (final o in near.skip(1).take(24)) if (!confs.any((c) => c.glyph == o.glyph)) await render(o.glyph)];
          final ref = sets.isEmpty ? null : loadRef(it.glyph, sets);
          Assessment grade(List<List<P2>> ink) => const GradingPipeline().run(
            strokes: strokesOf(ink),
            frame: frame,
            target: target,
            confusables: confs,
            competitors: comps,
            profile: StyleProfile.defaultFor(info.gradingKey),
            reference: ref,
          );
          void trial(Fault f, List<List<P2>> ink) => count('letters, simulated', (
            set: '$script ${it.glyph}',
            fault: f,
            a: grade(ink),
            c: NoteContext(text: it.glyph, script: info.gradingKey, ink: ink),
            again: grade,
          ));
          Future<List<List<P2>>> write(String g, int s) async {
            final v = Variant('hand', natural(s));
            final own = loadRef(g, sets.isEmpty ? info.refSets : sets);
            if (own != null) return pointsOf(strokesFromRef(own, own.isCellSpace ? frame : emFrame(frame), v));
            return pointsOf(strokesFromMask(await render(g), frame, v));
          }

          for (var s = 0; s < 3; s++) {
            trial(const Fault('nothing'), await write(it.glyph, seed + 7 * i + s));
          }
          for (var s = 0; s < 2; s++) {
            final ink = await write(it.glyph, seed + 7 * i + 3 + s);
            final b = Bounds.of(ink.expand((x) => x))!;
            for (final (f, bad) in plant(ink, r, math.max(b.width, b.height), stokesKnown: ref != null, dots: script == 'arab', foot: info.cjk ? null : frame.baselineY)) {
              trial(f, bad);
            }
            if (script == 'deva') {
              final top = b.minY + 0.15 * b.height;
              final rest = [for (final l in ink) if (!l.every((p) => p.y < top)) l];
              if (rest.length < ink.length && rest.isNotEmpty) trial(const Fault('no headline'), rest);
            }
          }
          final others = [...confs, ...([...comps]..shuffle(r)).take(2)];
          for (final o in others) {
            trial(Fault('another letter', written: o.glyph), await write(o.glyph, seed + 11 + i));
          }
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 28)));

  testWidgets('letters of real people', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final plain = 'abcdefghijklmnopqrstuvwxyz'.split('');
      final frame = harnessFrame();
      final renderer = ReferenceMaskRenderer(maxEntries: 500);
      final masks = {for (final l in plain) l: await renderer.render(l, const TextStyle(fontFamily: 'NotoSans'), frame)};
      final judge = realJudge();
      final all = heldOut().where((s) => plain.contains(s.char)).toList();
      for (final (i, s) in all.indexed) {
        final r = math.Random(seed * 17 + i);
        final ink = pointsOf(inFrame(s, frame));
        Assessment grade(List<List<P2>> ink, String asked) => const GradingPipeline().run(
          strokes: strokesOf(ink),
          frame: frame,
          target: masks[asked]!,
          competitors: [for (final l in plain) if (l != asked) masks[l]!],
          profile: StyleProfile.defaultFor('latn'),
          latin: judge,
        );
        final first = grade(ink, s.char);
        final own = {
          if (first.legible) for (final n in yellowNotes(first, NoteContext(text: s.char, script: 'latn', ink: ink))) n.id,
          // On its way there by itself.
          if (Form.of(first, NoteContext(text: s.char, script: 'latn', ink: ink)) case final f?) ...[
            if (f.sizeOff > 0.5) ...[NoteId.larger, NoteId.smaller],
            if (f.lineOff > 0.5) ...[NoteId.tooHigh, NoteId.tooLow],
            if (f.widthOff > 0.5) ...[NoteId.wider, NoteId.narrower],
          ],
        };
        void trial(Fault f, List<List<P2>> ink, String asked) => count(f.kind == 'nothing' ? 'right letters by real people' : 'letters, real people', own: f.kind == 'nothing' ? const {} : own, (
          set: 'latn $asked',
          fault: f,
          a: grade(ink, asked),
          c: NoteContext(text: asked, script: 'latn', ink: ink),
          again: (x) => grade(x, asked),
        ));
        trial(const Fault('nothing'), ink, s.char);
        if (i % 3 != seed % 3) continue;
        final b = Bounds.of(ink.expand((x) => x))!;
        for (final (f, bad) in plant(ink, r, math.max(b.width, b.height), foot: frame.baselineY, much: 1.4)) {
          trial(f, bad, s.char);
        }
        for (var k = 0; k < 3; k++) {
          final asked = plain[r.nextInt(26)];
          if (asked != s.char) trial(Fault('another letter', written: s.char), ink, asked);
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 28)));

  testWidgets('words', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      Future<void> script(String id, {String? family, String? hand}) async {
        final b = WordBench(catalog, id, family: family, hand: hand);
        final joined = hand != null && hand != 'hebr-cursive' || id == 'arab' || id == 'deva';
        final group = b.info.cjk ? 'words in cells' : joined ? 'joined words' : 'words of single letters';
        final step = math.max(1, b.words.length ~/ (per * 2));
        final like = LookalikeIndex(catalog);
        for (var i = seed % step; i < b.words.length; i += step) {
          final w = b.words[i];
          final chars = [for (final c in w.runes) String.fromCharCode(c)];
          if (chars.length < 2 || chars.toSet().length < chars.length) continue;
          final r = math.Random(seed * 37 + i);
          Future<void> trial(Fault f, String letter, List<GradingStroke> ink) async => count(group, (
            set: '${hand ?? id} $w|$letter',
            fault: f,
            a: await b.grade(ink, w, w),
            c: NoteContext(text: w, script: b.info.gradingKey, ink: pointsOf(ink), isWord: true),
            again: null,
          ));
          final right = await letters(b, chars, seed + i, joined);
          await trial(const Fault('nothing'), '', right);
          final all = Bounds.of(pointsOf(right).expand((s) => s))!;
          for (final (sign, k) in const [(-1, 0.55), (1, 1.6)]) {
            await trial(Fault('size', sign: sign), '', strokesOf([
              for (final s in pointsOf(right)) [for (final p in s) P2(all.centerX + (p.x - all.centerX) * k, all.maxY + (p.y - all.maxY) * k)],
            ]));
          }
          for (var q = 0; q < 4; q++) {
            final k = r.nextInt(chars.length);
            final alike = like.of(b.info.gradingKey, chars[k]);
            final o = q < 2 && alike.isNotEmpty ? alike[r.nextInt(alike.length)] : b.letters[r.nextInt(b.letters.length)];
            if (o == chars[k] || b.info.cjk && loadRef(o, ScriptInfo.refSetsForGrading(id)) == null) continue;
            final put = [...chars]..[k] = o;
            (double, double)? span;
            final ink = await letters(b, put, seed + i + q, joined, span: (at, x) => at == k ? span = x : null);
            await trial(Fault('another letter', written: joined ? put.join() : o, letter: k, span: span), chars[k], ink);
          }
          if (!joined) {
            for (var q = 0; q < 3; q++) {
              final k = r.nextInt(chars.length);
              Fault? done;
              final ink = await letters(b, chars, seed + i + q, joined, spoil: (at, ink) {
                if (at != k) return ink;
                final box = Bounds.of(ink.expand((s) => s))!;
                final all = plant(ink, r, math.max(box.width, box.height), stokesKnown: b.info.cjk)
                    .where((f) => const {'part left out', 'stroke cut short', 'a line too many', 'part moved', 'strokes swapped', 'stroke turned round'}.contains(f.$1.kind))
                    .toList();
                final (f, bad) = all[r.nextInt(all.length)];
                done = f;
                return bad;
              });
              if (done != null) await trial(Fault('letter: ${done!.kind}', letter: k), chars[k], ink);
            }
          } else if (id == 'arab') {
            final ref = await b.renderer.renderWord(w, b.style);
            final n = ref.dotCount;
            if (n > 0) {
              final ink = wordInk(ref, b.frameOf(w), seed + i);
              final k = ink.length - n + r.nextInt(n);
              await trial(Fault('dot left out', at: pointsOf([ink[k]]).single), '', [...ink]..removeAt(k));
              final p = pointsOf([ink[k]]).single, side = P2(0.2 * b.frameOf(w).unit, 0);
              final more = [for (final x in p) x + side];
              await trial(Fault('a dot too many', at: more), '', [...ink, strokesOf([more]).single]);
            }
          }
        }
      }

      for (final id in ['hebr', 'cyrl', 'latn-es', 'latn-en', 'el', 'arab', 'deva', 'hans', 'jpan', 'hang']) {
        await script(id);
      }
      await script('cyrl', family: 'MarckScript', hand: 'cyrl-cursive');
    });
  }, timeout: const Timeout(Duration(minutes: 28)));

  testWidgets('print words of real people', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final hands = handsOf([
        ...heldOut(),
        for (final j in jsonDecode(File('test/grading/data/uji/held_out_more.json').readAsStringSync()) as List)
          UjiSample(j['char'] as String, j['writer'] as String, j['session'] as int)
            ..strokes.addAll([
              for (final l in j['strokes'] as List)
                [for (var i = 0; i + 1 < (l as List).length; i += 2) P2((l[i] as int) / 100, (l[i + 1] as int) / 100)],
            ]),
      ]);
      for (final track in ['latn-en', 'latn-es', 'latn-fr']) {
        final b = WordBench(catalog, track);
        final words = [for (final w in b.words) if (w.length > 2 && w.length <= 10) w];
        for (final (h, MapEntry(key: writer, value: hand)) in hands.entries.indexed) {
          final r = math.Random(seed * 1000 + h);
          for (var n = 0, tries = 0; n < per ~/ 5 && tries < 60; tries++) {
            final word = words[r.nextInt(words.length)], ink = printWord(word, writer, hand, r);
            if (ink == null) continue;
            n++;
            Future<void> ask(PrintWord ink, String asked, Fault f, String letter) async {
              final frame = b.frameOf(ink.word), k = 0.536 / 5.2 * frame.unit, box = Bounds.of(ink.strokes.expand((s) => s))!;
              final strokes = strokesOf([
                for (final l in ink.strokes) [for (final p in l) P2(frame.box.centerX + (p.x - box.centerX) * k, frame.baselineY + p.y * k)],
              ]);
              count('print words, letters of real people', (
                set: '$track $asked|$letter',
                fault: f,
                a: await b.grade(strokes, ink.word, asked),
                c: NoteContext(text: asked, script: 'latn', ink: pointsOf(strokes), isWord: true),
                again: null,
              ));
            }

            for (final MapEntry(key: slip, value: asked) in askedFor(word, words, b.letters, r).entries) {
              final w = word.split(''), a = asked.split('');
              switch (slip) {
                case Slip.right:
                  await ask(ink, asked, const Fault('nothing'), '');
                case Slip.alike || Slip.random || Slip.accent when w.length == a.length:
                  final k = [for (var i = 0; i < w.length; i++) if (w[i] != a[i]) i].firstOrNull;
                  if (k != null) await ask(ink, asked, Fault('another letter', written: w[k], letter: k), a[k]);
                case Slip.dropped when a.length == w.length + 1:
                  var k = 0;
                  while (k < w.length && w[k] == a[k]) {
                    k++;
                  }
                  await ask(ink, asked, Fault('letter left out', letter: k), a[k]);
                default:
                  break;
              }
            }
          }
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 28)));

  tearDownAll(() {
    final sb = StringBuffer();
    void table(String title, Map<String, Map<String, Tally>> of) {
      sb.writeln('\n## $title\n');
      of.forEach((group, notes) {
        sb.writeln('\n### $group (${failed['$group failed'] ?? 0} failed, ${failed['$group passed'] ?? 0} passed)\n');
        sb.writeln('| note | fired | right | wrong on |\n|---|---|---|---|');
        for (final n in notes.keys.toList()..sort()) {
          sb.writeln('| $n | ${notes[n]!.fired} | ${notes[n]!.share} | ${notes[n]!.worst} |');
        }
      });
    }

    table('Every note that had its evidence', asCandidate);
    table('The note that was shown', asShown);
    // ignore: avoid_print
    print(sb);
    if (out.isNotEmpty) {
      File(out).writeAsStringSync(sb.toString());
      File('$out.looks').writeAsStringSync(looks.join('\n'));
      File('$out.miss').writeAsStringSync(miss.join('\n'));
      File('$out.words').writeAsStringSync(words.join('\n'));
      File('$out.leans').writeAsStringSync(leans.join('\n'));
    }
  });
}
