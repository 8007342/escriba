/// The variant harness (handwriting-assessment spec, "False rejects of
/// natural variation"): plausible correct variants of every script's
/// letters, and wrong attempts (confusables, other letters, a missing or an
/// extra dot), graded with the app's own fonts, frames and grader.
///
/// Correct variants are drawn from the model font's skeleton (or the
/// reference stroke medians for Han and kana) under the variation a hand
/// brings: size, width, slant, rotation, offset, wobble, proportions, dots
/// moved or written as dashes, and other fonts' shapes of the same letter
/// (handwriting fonts as allograph proxies, reported apart).
///
/// For Latin these numbers say only that a letter traced from the model passes
/// against the model: real letters are in `real_ink_test.dart`.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/script_info.dart';
import 'package:escriba/content/content.dart';
import 'package:escriba/grading/completion.dart';
import 'package:escriba/grading/config.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/input.dart';
import 'package:escriba/grading/ref_strokes.dart';
import 'package:escriba/grading/reference_mask.dart';
import 'package:escriba/grading/render/reference_renderer.dart';
import 'package:escriba/grading/pipeline.dart';
import 'package:escriba/grading/stage0.dart';
import 'package:escriba/grading/style_profile.dart';
import 'package:escriba/notebook/pages/practice_page.dart' show arabicReach, lineFor;
import 'package:flutter/painting.dart';

/// The practice slot's lesson frame for a [side]-unit square box
/// (`slotFrame`; 200 by default, ≈113 for the 30 mm desktop writing size).
GradingFrame harnessFrame({bool square = false, String text = '', double side = 200}) => GradingFrame(
  box: GRect.fromLTWH(0, 0, side, side),
  baselineY: square ? side * 0.1 + side * 0.8 * 0.88 : side * lineFor(arabicReach(text)).line,
  unit: side * lineFor(arabicReach(text)).unit,
);

/// A grid-space deformation of a whole attempt (c: the glyph's centre).
typedef Warp = P2 Function(P2 p, P2 c);

class Variant {
  const Variant(this.name, this.warp, {this.dotShift = _noShift, this.dotDash = false, this.dotJoin = false});
  final String name;
  final Warp warp;
  final P2 dotShift;
  final bool dotDash;

  /// Each small mark of the reference (an accent, a tick, a group of
  /// touching dots) written as one short stroke along its length.
  final bool dotJoin;
}

const _noShift = P2(0, 0);

P2 _id(P2 p, P2 c) => p;

Warp _scale(double sx, double sy) => (p, c) => P2(c.x + (p.x - c.x) * sx, c.y + (p.y - c.y) * sy);
Warp _shear(double k) => (p, c) => P2(p.x + k * (c.y - p.y), p.y);
Warp _rotate(double deg) {
  final a = deg * math.pi / 180, co = math.cos(a), si = math.sin(a);
  return (p, c) {
    final d = p - c;
    return P2(c.x + d.x * co - d.y * si, c.y + d.x * si + d.y * co);
  };
}

Warp _shift(double dx, double dy) => (p, c) => P2(p.x + dx, p.y + dy);

/// Smooth low-frequency wobble of [amp] grid pixels.
Warp _wobble(int seed, double amp) {
  final r = math.Random(seed);
  final f1 = 0.15 + r.nextDouble() * 0.15, f2 = 0.15 + r.nextDouble() * 0.15;
  final p1 = r.nextDouble() * 6.28, p2 = r.nextDouble() * 6.28;
  return (p, c) => P2(p.x + amp * math.sin(p.y * f1 + p1), p.y + amp * math.sin(p.x * f2 + p2));
}

/// Proportions: the upper part taller (gamma on y over the glyph's height).
Warp _proportion(double gamma) => (p, c) {
  const h = 24.0;
  final t = ((p.y - (c.y - h)) / (2 * h)).clamp(0.0, 1.0);
  return P2(p.x, c.y - h + 2 * h * math.pow(t, gamma));
};

Warp _chain(List<Warp> ws) => (p, c) {
  var q = p;
  for (final w in ws) {
    q = w(q, c);
  }
  return q;
};

/// A random mix of mild variations (a natural attempt).
Warp natural(int seed) {
  final r = math.Random(seed * 7919 + 13);
  double u(double a) => (r.nextDouble() * 2 - 1) * a;
  return _chain([
    _scale(1 + u(0.12), 1 + u(0.12)),
    _shear(u(0.12)),
    _rotate(u(4)),
    _shift(u(3), u(3)),
    _wobble(seed, 0.6 + r.nextDouble() * 0.6),
  ]);
}

/// The correct variants of one glyph.
final correctVariants = <Variant>[
  const Variant('as model', _id),
  Variant('smaller', _scale(0.8, 0.8)),
  Variant('larger', _scale(1.15, 1.15)),
  Variant('narrow', _scale(0.82, 1)),
  Variant('wide', _scale(1.18, 1)),
  Variant('short', _scale(1, 0.85)),
  Variant('slant right', _shear(0.2)),
  Variant('slant left', _shear(-0.12)),
  Variant('rotated', _rotate(6)),
  Variant('offset', _shift(5, 4)),
  Variant('wobble', _wobble(3, 1.2)),
  Variant('proportions', _proportion(0.8)),
  Variant('dots moved', _id, dotShift: const P2(1.6, -1.4)),
  Variant('dots as dashes', _id, dotDash: true),
  Variant('marks as one stroke each', natural(5), dotJoin: true),
  for (var s = 0; s < 4; s++) Variant('natural $s', natural(s)),
];

/// The variant categories reported per script.
const variantGroups = {
  'size': ['smaller', 'larger'],
  'aspect': ['narrow', 'wide', 'short'],
  'slant/rotation': ['slant right', 'slant left', 'rotated'],
  'offset': ['offset'],
  'wobble': ['wobble'],
  'proportions': ['proportions'],
  'dots': ['dots moved', 'dots as dashes', 'marks as one stroke each'],
  'natural': ['natural 0', 'natural 1', 'natural 2', 'natural 3'],
};

/// Strokes of an attempt traced from [ref]'s skeleton (body strokes and
/// one tap per dot), deformed by [v]. Skeleton spurs shorter than 3 grid
/// pixels are dropped (a hand does not write them).
List<GradingStroke> strokesFromMask(ReferenceMask ref, GradingFrame frame, Variant v, {bool dropDots = false, bool extraDot = false}) {
  final m = GridMapping(frame);
  final k = ref.detailScale;
  final body = ref.detailSkeleton.copy();
  final dots = <P2>[];
  final groups = <List<P2>>[];
  for (final d in ref.dotComponents) {
    final group = <P2>[];
    groups.add(group);
    for (final i in d.pixels) {
      body.data[i] = 0;
    }
    final pts = d.points;
    final c = centroid(pts);
    final angle = principalAxisAngle(pts) ?? 0;
    final dir = P2(math.cos(angle), math.sin(angle));
    var lo = 0.0, hi = 0.0;
    for (final p in pts) {
      final t = (p - c).dot(dir);
      lo = math.min(lo, t);
      hi = math.max(hi, t);
    }
    for (var j = 0; j < d.count; j++) {
      dots.add((c + dir * (lo + (hi - lo) * (j + 0.5) / d.count)) * k);
    }
    // The mark as one stroke along its length (an accent, a dakuten tick,
    // a dot pair as one dash).
    group.addAll([(c + dir * lo) * k, (c + dir * hi) * k]);
  }
  final bodies = [
    for (final s in traceSkeleton(body))
      if (s.length > 2 && pathLength(s) * k >= 3) [for (final p in s) p * k],
  ];
  final all = [...bodies.expand((s) => s), ...dots];
  if (all.isEmpty) return const [];
  final b = Bounds.of(all)!;
  final c = P2(b.centerX, b.centerY);
  if (extraDot) {
    // One more dot beside the last dot, or above the glyph.
    dots.add(dots.isEmpty ? P2(c.x, b.minY - 4) : dots.last + P2(math.max(3.0, ref.strokeWidth * 1.6), 0));
  }
  final polys = <List<P2>>[
    for (final s in bodies) [for (final p in s) v.warp(p, c)],
    if (!dropDots && v.dotJoin)
      for (final g in groups)
        [v.warp(g.first, c), v.warp(g.last, c)],
    if (!dropDots && !v.dotJoin)
      for (final d in dots)
        () {
          final q = v.warp(d, c) + v.dotShift;
          final len = v.dotDash ? math.max(1.5, ref.strokeWidth * 0.9) : 0.3;
          return [q - P2(len / 2, -len * 0.15), q + P2(len / 2, -len * 0.15)];
        }(),
  ];
  var t = 0;
  return [
    for (final s in polys)
      GradingStroke([
        for (final p in s) GPoint(m.originX + p.x / m.scale, m.originY + p.y / m.scale, tMicros: t += 8000),
      ]),
  ];
}

/// Strokes from reference medians (0..1 box over the frame), deformed by [v].
List<GradingStroke> strokesFromRef(RefGlyph ref, GradingFrame frame, Variant v) {
  final m = GridMapping(frame);
  final side = math.max(frame.box.width, frame.box.height);
  P2 grid(P2 q) => m.toGrid(frame.box.centerX + (q.x - 0.5) * side, frame.box.centerY + (q.y - 0.5) * side);
  final polys = [
    for (final s in ref.strokes) [for (final p in resample(s.median, math.max(8, s.median.length * 2))) grid(p)],
  ];
  final b = Bounds.of(polys.expand((s) => s))!;
  final c = P2(b.centerX, b.centerY);
  var t = 0;
  return [
    for (final s in polys)
      GradingStroke([
        for (final p0 in s)
          () {
            final p = v.warp(p0, c);
            return GPoint(m.originX + p.x / m.scale, m.originY + p.y / m.scale, tMicros: t += 8000);
          }(),
      ]),
  ];
}

/// The em square of [f], where the app draws em-space strokes, as a frame.
GradingFrame emFrame(GradingFrame f) => GradingFrame(
  box: GRect.fromLTWH(f.box.centerX - f.unit / 2, f.baselineY - 0.88 * f.unit, f.unit, f.unit),
  baselineY: f.baselineY,
  unit: f.unit,
);

/// Loads reference strokes from the asset folders of [sets].
RefGlyph? loadRef(String glyph, List<String> sets) {
  for (final set in sets) {
    final f = File('assets/refs/$set/${glyph.runes.first.toRadixString(16).padLeft(4, '0')}.json');
    if (glyph.runes.length != 1 || !f.existsSync()) continue;
    final r = RefGlyph.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
    if (r.glyph == glyph && r.strokes.isNotEmpty) return r;
  }
  return null;
}

/// A code point no font has: what is drawn for it is the font's (or the test
/// font's) box for a missing glyph.
const missingGlyph = '\u{10FFFD}';

/// Whether [r] is the box drawn for a missing glyph ([notdef], the
/// [missingGlyph] in the same font and frame) or nothing at all. Judged by that
/// box and not by shape: a straight i or l is a filled rectangle too.
bool looksLikeTofu(ReferenceMask r, ReferenceMask notdef) {
  if (r.isEmpty || r.mask.bounds == null) return true;
  if (notdef.isEmpty || r.mask.count != notdef.mask.count) return false;
  for (var i = 0; i < r.mask.data.length; i++) {
    if (r.mask.data[i] != notdef.mask.data[i]) return false;
  }
  return true;
}

/// One graded attempt of the harness.
class Trial {
  Trial(this.script, this.glyph, this.kind, this.variant, this.legible, this.completeness, this.match);
  final String script, glyph, kind, variant;
  final bool legible;
  final Completeness completeness;
  final double match;
}

/// Per-script tallies.
class ScriptRates {
  ScriptRates(this.script);
  final String script;
  final List<Trial> trials = [];

  Iterable<Trial> of(String kind) => trials.where((t) => t.kind == kind);

  static double _rate(Iterable<Trial> ts, bool Function(Trial) f) => ts.isEmpty ? 0 : ts.where(f).length / ts.length;

  double get falseReject => _rate(of('correct'), (t) => !t.legible);
  double get allographReject => _rate(of('allograph'), (t) => !t.legible);
  double get delayed => _rate(of('correct'), (t) => t.completeness != Completeness.complete);
  double falseAccept([String kind = 'confusable']) => _rate(of(kind), (t) => t.legible);
  int count(String kind) => of(kind).length;

  double groupReject(List<String> names) =>
      _rate(of('correct').where((t) => names.contains(t.variant)), (t) => !t.legible);
}

/// Content scripts, the item kinds graded per glyph, and alternative fonts
/// whose shapes stand in for other hands.
const harnessScripts = <String, ({List<String> kinds, List<String> altFonts})>{
  'latn': (kinds: ['letter'], altFonts: ['NotoSans', 'Caveat']),
  'cyrl': (kinds: ['letter', 'sign'], altFonts: ['Caveat']),
  'arab': (kinds: ['letter'], altFonts: []),
  'hebr': (kinds: ['letter', 'final'], altFonts: []),
  'deva': (kinds: ['vowel', 'consonant'], altFonts: ['Kalam']),
  'jpan': (kinds: ['kana'], altFonts: ['LXGWWenKai']),
  'hans': (kinds: ['character', 'stroke'], altFonts: ['KleeOne']),
};

/// Runs the harness over [catalog] (call inside `tester.runAsync`, fonts loaded).
Future<Map<String, ScriptRates>> runHarness(
  Catalog catalog, {
  GradingConfig config = const GradingConfig(),
  int perScript = 16,
  bool competitors = true,
  void Function(String line)? log,
  Set<String>? only,
  double side = 200,
  bool demoInk = false,
  Map<String, ({List<String> kinds, List<String> altFonts})>? scripts,
}) async {
  final renderer = ReferenceMaskRenderer();
  final pipeline = GradingPipeline(config: config);
  final estimator = CompletionEstimator(config: config);
  final out = <String, ScriptRates>{};
  for (final MapEntry(key: script, value: spec) in (scripts ?? harnessScripts).entries) {
    if (only != null && !only.contains(script)) continue;
    final info = ScriptInfo.of(script);
    final font = (script.startsWith('latn-') ? info.trackStyle : info.styles.first).fontFamily;
    final style = TextStyle(fontFamily: font);
    final items = [
      for (final it in catalog.itemsForScript(script))
        if (spec.kinds.isEmpty || spec.kinds.contains(it.kind) && it.glyph.runes.length == 1) it,
    ];
    // What the grader may see: Arabic strokes are for the demo only.
    final refSets = script == 'jpan' ? const ['kana', 'kanji', 'han'] : ScriptInfo.refSetsForGrading(info.gradingKey);
    final step = math.max(1, items.length ~/ perScript);
    final picked = [for (var i = 0; i < items.length && i ~/ step < perScript; i += step) items[i]];
    final rates = out[script] = ScriptRates(script);
    late GradingFrame frame;
    Future<ReferenceMask> render(String g, [TextStyle? s]) => renderer.render(g, s ?? style, frame, styleKey: s?.fontFamily ?? font);
    final letters = [for (final it in items) it.glyph];
    for (final it in picked) {
      // The frame the letter's own card has; its rivals are drawn there too.
      frame = harnessFrame(square: info.cjk, text: it.glyph, side: side);
      final rendered = <String, ReferenceMask>{
        for (final g in letters) g: await render(g),
      };
      final target = await render(it.glyph);
      final tofu = await render(missingGlyph);
      if (looksLikeTofu(target, tofu)) continue;
      final confItems = [...catalog.confusablesOf(it), ?catalog.falseFriendOf(it)].where((c) => c.glyph != it.glyph).toList();
      final confs = <ReferenceMask>[];
      for (final c in confItems) {
        final r = await render(c.glyph);
        if (!looksLikeTofu(r, tofu)) confs.add(r);
      }
      final ref = refSets.isEmpty ? null : loadRef(it.glyph, refSets);

      void grade(String kind, String variant, List<GradingStroke> strokes) {
        if (strokes.isEmpty) return;
        final a = pipeline.run(
          strokes: strokes,
          frame: frame,
          target: target,
          confusables: confs,
          competitors: competitors ? [for (final MapEntry(:key, :value) in rendered.entries) if (key != it.glyph && !looksLikeTofu(value, tofu)) value] : const [],
          profile: StyleProfile.defaultFor(info.gradingKey),
          reference: ref,
        );
        final e = estimator.glyph(
          strokes: strokes,
          frame: frame,
          target: target,
          confusables: confs,
          reference: ref,
          script: info.gradingKey,
        );
        rates.trials.add(Trial(script, it.glyph, kind, variant, a.legible, e.completeness, a.scores.match));
        if (log != null && (kind == 'correct' || kind == 'allograph') && (!a.legible || e.completeness != Completeness.complete)) {
          log('$script ${it.glyph} $kind/$variant legible=${a.legible} est=${e.completeness.name}${e.missing} '
              'match=${a.scores.match.toStringAsFixed(2)} cov=${a.scores.coverage.toStringAsFixed(2)} '
              'extra=${a.scores.extraInk.toStringAsFixed(2)} fb=${a.feedbackKeys} conf=${a.confusedWith ?? ''}');
        }
        if (log != null && kind != 'correct' && kind != 'allograph' && a.legible) {
          log('$script ${it.glyph} ACCEPTED $kind/$variant match=${a.scores.match.toStringAsFixed(2)}');
        }
      }

      // [demoInk]: written along the stroke-order demo where there is one,
      // as a learner who follows it would; the grader still sees no order.
      final ink = ref ?? (demoInk ? loadRef(it.glyph, info.refSets) : null);
      if (demoInk && ink == null) continue;
      List<GradingStroke> correct(Variant v) => ink != null ? strokesFromRef(ink, frame, v) : strokesFromMask(target, frame, v);
      for (final v in correctVariants) {
        if ((v.dotShift != _noShift || v.dotDash || v.dotJoin) && (target.dots == 0 || ref != null)) continue;
        grade('correct', v.name, correct(v));
      }
      // Other hands: the same letter in another font.
      for (final alt in spec.altFonts) {
        final r = await render(it.glyph, TextStyle(fontFamily: alt));
        if (looksLikeTofu(r, await render(missingGlyph, TextStyle(fontFamily: alt)))) continue;
        grade('allograph', alt, strokesFromMask(r, frame, const Variant('as font', _id)));
        grade('allograph', '$alt natural', strokesFromMask(r, frame, Variant('natural', natural(9))));
      }
      // Wrong attempts.
      for (final (i, c) in confs.indexed) {
        for (var s = 0; s < 2; s++) {
          final cv = Variant('natural', natural(20 + s + i));
          final cref = ref == null ? null : loadRef(c.glyph, refSets);
          final same = Stage0Verifier(config).indistinct(target, c, config.stage0For(info.gradingKey));
          grade(same ? 'look-alike' : 'confusable', c.glyph, cref != null ? strokesFromRef(cref, frame, cv) : strokesFromMask(c, frame, cv));
        }
      }
      final rnd = math.Random(it.glyph.runes.first);
      final others = [...letters.where((g) => g != it.glyph && !confItems.any((c) => c.glyph == g))]..shuffle(rnd);
      for (final g in others.take(3)) {
        final o = await render(g);
        if (looksLikeTofu(o, tofu)) continue;
        final oref = ref == null ? null : loadRef(g, refSets);
        grade('other', g, oref != null ? strokesFromRef(oref, frame, Variant('natural', natural(31))) : strokesFromMask(o, frame, Variant('natural', natural(31))));
      }
      if (target.dots > 0 && ref == null) {
        grade('missing dot', 'no dots', strokesFromMask(target, frame, Variant('natural', natural(41)), dropDots: true));
        grade('extra dot', '+1 dot', strokesFromMask(target, frame, Variant('natural', natural(42)), extraDot: true));
      }
    }
  }
  return out;
}

/// The table printed by the harness test (and copied into the research notes).
String harnessTable(Map<String, ScriptRates> rates) {
  String pct(double v) => '${(v * 100).toStringAsFixed(1)}%';
  final sb = StringBuffer()
    ..writeln('| script | correct | false reject | delayed (not complete) | other hands rejected | confusables accepted | look-alikes accepted | other letters accepted | missing dot accepted | extra dot accepted |')
    ..writeln('|---|---|---|---|---|---|---|---|---|---|');
  final all = ScriptRates('all');
  for (final r in rates.values) {
    all.trials.addAll(r.trials);
  }
  for (final r in [...rates.values, all]) {
    sb.writeln('| ${r.script.startsWith('latn') ? '${r.script}, traced from the model font' : r.script} | ${r.count('correct')} | ${pct(r.falseReject)} | ${pct(r.delayed)} | '
        '${r.count('allograph') == 0 ? '–' : pct(r.allographReject)} | ${pct(r.falseAccept('confusable'))} | '
        '${r.count('look-alike') == 0 ? '–' : pct(r.falseAccept('look-alike'))} | '
        '${pct(r.falseAccept('other'))} | ${r.count('missing dot') == 0 ? '–' : pct(r.falseAccept('missing dot'))} | '
        '${r.count('extra dot') == 0 ? '–' : pct(r.falseAccept('extra dot'))} |');
  }
  sb
    ..writeln()
    ..writeln('| variant group | false reject (all scripts) |')
    ..writeln('|---|---|');
  for (final MapEntry(key: g, value: names) in variantGroups.entries) {
    sb.writeln('| $g | ${pct(all.groupReject(names))} |');
  }
  return sb.toString();
}
