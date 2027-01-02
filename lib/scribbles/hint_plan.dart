/// Where every hint of a page will lie, settled when the page is laid out
/// (`r3-scribble-flow` D4): the icons, the Low notes and what Full adds. What
/// is not shown yet has its paper already, so nothing moves when it comes.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'hint_icons.dart';
import 'hints.dart';
import 'labels.dart';
import 'mulberry.dart';
import 'notes_layout.dart';
import 'spec.dart';

/// What one page is to hold of a scribble's hints.
class HintShare {
  const HintShare({this.low = const [], this.more = const [], this.icons = const []});

  final List<ScribbleNote> low, more;

  /// Each drawing, and whether it leads to Full.
  final List<(HintDoodle, bool)> icons;

  /// Everything on one page, or on the written one and the left one beside it.
  static ({HintShare written, HintShare? left}) split(({List<ScribbleNote> low, List<ScribbleNote> more}) notes, int seed, {required bool single}) {
    final r = Mulberry32.stream(seed, 'hint share');
    final [a, b, full] = doodlesFor(seed);
    final two = r.chance(0.5), fullLeft = r.chance(0.4);
    // Only mistakes and words are short enough to stand beside the sentence.
    final hasMore = notes.more.isNotEmpty;
    if (single) {
      return (
        written: HintShare(low: notes.low, more: notes.more, icons: [(a, false), if (two) (b, false), if (hasMore) (full, true)]),
        left: null,
      );
    }
    final beside = {?notes.low.where((n) => n.kind == NoteKind.mistake).firstOrNull ?? notes.low.firstOrNull};
    final besideMore = {?notes.more.where((n) => n.kind == NoteKind.word).firstOrNull};
    return (
      written: HintShare(
        low: [...beside],
        more: [...besideMore],
        icons: [(a, false), if (hasMore && !fullLeft) (full, true)],
      ),
      left: HintShare(
        low: [for (final n in notes.low) if (!beside.contains(n)) n],
        more: [for (final n in notes.more) if (!besideMore.contains(n)) n],
        icons: [if (two) (b, false), if (hasMore && fullLeft) (full, true)],
      ),
    );
  }
}

/// Where no hint may lie for the sake of [p]: the rings of a calendar stand out
/// of its place.
Turned placeOf(SpecPart p) => p is SpecSketch && p.kind == 'calendar' ? p.place.grow(4, p.place.size.height * 0.1) : p.place;

class HintPlan {
  const HintPlan({this.icons = const [], this.low = const [], this.more = const [], this.lowOver = const [], this.moreOver = const [], this.gone = const {}});

  final List<PlacedIcon> icons;
  final List<PlacedNote> low, more;

  /// The meanings over the words, for Low and for Full.
  final List<PlacedLabel> lowOver, moreOver;

  /// The doodles that had to make way.
  final Set<SpecPart> gone;

  /// All the paper that is spoken for, shown or not, with some air round the
  /// icons: no doodle may lie there.
  List<Turned> get taken => [
    for (final i in icons) i.place.grow(10),
    for (final n in [...low, ...more]) n.place,
    for (final l in [...lowOver, ...moreOver]) l.place,
  ];

  /// Places [share] on [area]. [taken]: what nothing may touch. [doodles] may
  /// make way. [lines]: the sentence's own lines, beside which a note would
  /// read on as a part of it. [margin]: paper beside [area] where an icon may go when there
  /// is no other.
  static HintPlan make(
    HintShare share, {
    required Rect area,
    required double size,
    required double icon,
    required int seed,
    List<Turned> taken = const [],
    List<SpecPart> doodles = const [],
    Iterable<SpecText> lines = const [],
    Rect? margin,
    List<PlacedLabel> lowOver = const [],
    List<PlacedLabel> moreOver = const [],
  }) {
    final gone = <SpecPart>{}, fixed = [...taken], icons = <PlacedIcon>[];
    List<SpecPart> left() => [for (final d in doodles) if (!gone.contains(d)) d];
    for (final (i, (doodle, toFull)) in share.icons.indexed) {
      final r = Mulberry32.stream(seed, 'icon $i');
      final place = _iconPlace(r, icon, area, fixed, [for (final d in left()) d.place], margin, [for (final x in icons) x.place]);
      if (place == null) continue;
      icons.add(PlacedIcon(doodle, place, r.nextInt32(), toFull: toFull));
      gone.addAll(left().where((d) => d.place.hits(place)));
      fixed.add(place.grow(4));
    }
    final beside = [
      for (final t in lines)
        if (!t.title) Turned(Offset(area.center.dx, t.place.center.dy), Size(area.width * 1.2, t.size * 0.9), t.place.angle),
    ];
    var written = 0;
    List<PlacedNote> put(List<ScribbleNote> notes) {
      if (notes.isEmpty || area.width < 80 || area.height < size) return const [];
      final got = placeNotes(notes, area: area, size: size, seed: seed, taken: [...fixed, ...beside], doodles: left(), first: written);
      gone.addAll(got.gone);
      fixed.addAll([for (final n in got.notes) n.place]);
      written += notes.length;
      return got.notes;
    }

    final low = put(share.low);
    return HintPlan(icons: icons, low: low, more: put(share.more), lowOver: lowOver, moreOver: moreOver, gone: gone);
  }

  /// Anywhere on free paper, rather where there is air and far from [others];
  /// then where a doodle lies; then in the margin.
  static Turned? _iconPlace(Mulberry32 r, double side, Rect area, List<Turned> fixed, List<Turned> doodles, Rect? margin, List<Turned> others) {
    Turned? find(Rect on, double side, List<Turned> taken) {
      if (on.width < side || on.height < side) return null;
      Turned? best;
      var top = 0.0;
      final solid = [for (final t in taken) (t, t.bounds)];
      // Every part of the page is tried: a grid, shaken a little.
      final nx = math.max(1, (on.width - side) / (side * 0.45)).ceil(), ny = math.max(1, (on.height - side) / (side * 0.45)).ceil();
      for (var i = 0; i <= nx; i++) {
        for (var j = 0; j <= ny; j++) {
          final p = Turned(
            Offset(
              on.left + side / 2 + (on.width - side) * ((i + r.between(-0.5, 0.5)) / nx).clamp(0.0, 1.0),
              on.top + side / 2 + (on.height - side) * ((j + r.between(-0.5, 0.5)) / ny).clamp(0.0, 1.0),
            ),
            Size.square(side),
          );
          final q = p.flat;
          if (solid.any((t) => t.$2.overlaps(q) && p.hits(t.$1))) continue;
          // Much air is no better than some: the places stay random.
          var air = side * 0.35;
          for (final (_, b) in solid) {
            air = math.min(
              air,
              math.max(math.max(b.left - q.right, q.left - b.right), math.max(b.top - q.bottom, q.top - b.bottom)),
            );
          }
          var score = (math.max(0, air) + side * 0.2) * r.between(0.3, 1);
          for (final o in others) {
            score *= ((o.center - p.center).distance / (on.longestSide * 0.4)).clamp(0.1, 1.0);
          }
          if (score > top) {
            top = score;
            best = p;
          }
        }
      }
      return best;
    }

    return find(area, side, [...fixed, ...doodles]) ??
        find(area, kHintTap, [...fixed, ...doodles]) ??
        find(area, kHintTap, fixed) ??
        (margin == null ? null : find(margin, math.min(kHintTap, margin.width), fixed));
  }
}
