/// Where everything of a writing card lies (`nf-practice-page` D1): one pure
/// function, so the widgets, the paper's rules and the tests share numbers.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/reading_margin.dart' show readingMargin;
import '../../../app/writing_size.dart' show slotLinesFor;
import '../../../ink/model.dart' show LessonFrame;
import '../../../notebook_ui/ruled.dart' show RuleClearing;
import '../../../notebook_ui/theme.dart' show RuleMetrics;

/// A box for several characters is this much larger.
const double kWordBoxScale = 1.10;

/// One writing box on the page.
@immutable
class CardBox {
  const CardBox({required this.frame, required this.reading, required this.surface});

  /// The lesson box, in page coordinates.
  final LessonFrame frame;

  /// The box and the margin whose ink is read; no paper rule is drawn there.
  final Rect reading;

  /// Where the pen writes: [reading], kept off the rail and on the page.
  final Rect surface;

  Rect get box => Rect.fromLTWH(frame.left, frame.top, frame.width, frame.height);

  /// [frame] as [surface] sees it.
  LessonFrame get local => shiftFrame(frame, -surface.topLeft);
}

LessonFrame shiftFrame(LessonFrame f, Offset by) => LessonFrame(
  left: f.left + by.dx,
  top: f.top + by.dy,
  width: f.width,
  height: f.height,
  baselineY: f.baselineY + by.dy,
  unit: f.unit,
);

@immutable
class CardLayout {
  const CardLayout._({
    required this.title,
    required this.skips,
    required this.about,
    required this.notes,
    required this.knownLabel,
    required this.known,
    required this.spot,
    required this.slot,
    required this.rail,
    required this.railColumns,
    required this.lift,
    required this.drawing,
    required this.target,
    required this.mirrored,
  });

  /// Side of an icon's tap area, and the rail's distance from the box.
  static const double tap = 44, railGap = 10;

  /// From the pen's tip to the middle of the resting hand, for a right hand:
  /// about 3.5 cm to the side and 5.5 cm down, at an iPad's 52 px a cm.
  static const Offset palmAt = Offset(185, 285);

  /// Check, eraser, start over the shape, eye.
  static const int icons = 4;

  /// Lays the card out on a page of [page] (the area with the rules), whose
  /// red margin is at [marginX].
  ///
  /// [chars], [ems], [square] and [reach] describe what is written, as for
  /// [slotFrame]; [cellPx] is the writing size (null: as large as fits).
  /// [knownChars]: the known script is written first, in a box of its own.
  static CardLayout of({
    required Size page,
    required RuleMetrics m,
    required double marginX,
    required bool leftHanded,
    required bool portrait,
    required int chars,
    required double? ems,
    required bool square,
    required double? cellPx,
    required ({double up, double down})? reach,
    int knownChars = 0,
    double? knownEms,
    int columns = 1,
  }) {
    final l = m.lineSpacing;
    final left = marginX + 10, right = page.width - 10;
    Rect lines(int from, int count, {double? a, double? b}) => Rect.fromLTRB(a ?? left, from * l, b ?? right, (from + count) * l);

    // A phone has no room for the title and the ways out on one line.
    final narrow = portrait && page.width < 12.5 * l;
    var row = 1;
    final skips = lines(narrow ? row++ : 0, 1);
    final aboutLines = portrait ? 2 : 0;
    final about = lines(row, aboutLines);
    row += aboutLines;
    final notesRow = row;
    row += 2;

    final railWidth = tap * columns;
    final widest = math.max(1.0, right - left - railGap - railWidth);
    final total = (page.height / l + 0.01).floor();
    // Spot, lift hint, and room for the palm where the page has it.
    final fixed = row + 4;
    final palm = math.max(0, math.min(3, total - fixed - 4));
    final free = math.max(2, total - fixed - palm);

    int slotLines(int n, double? em, int available) {
      final want = cellPx == null ? null : cellPx * (n > 1 ? kWordBoxScale : 1);
      // No taller than a square box this wide needs.
      final most = math.max(2, math.min(available, (widest / 0.9 / l).ceil()));
      return slotLinesFor(want, l, most);
    }

    LessonFrame frameAt(int row, int count, int n, double? em, bool sq, ({double up, double down})? r) {
      final height = count * l;
      final pad = height * 0.05;
      final want = cellPx == null ? double.infinity : cellPx * (n > 1 ? kWordBoxScale : 1);
      final f = slotFrame(
        Size(widest + 4 * pad, height),
        square: sq,
        reach: r,
        chars: n,
        ems: em,
        maxSide: math.min(want, widest),
        inset: l * 0.1,
      );
      return shiftFrame(f, Offset((leftHanded ? right - f.width : left) - f.left, row * l));
    }

    CardBox boxOf(LessonFrame f) {
      final reading = Rect.fromLTWH(f.left, f.top, f.width, f.height).inflate(f.height * readingMargin);
      return CardBox(
        frame: f,
        reading: reading,
        surface: Rect.fromLTRB(
          math.max(leftHanded ? f.left - railGap : 0, reading.left),
          reading.top,
          math.min(leftHanded ? page.width : f.right + railGap, reading.right),
          reading.bottom,
        ),
      );
    }

    Rect? knownLabel;
    CardBox? known;
    var room = free;
    if (knownChars > 0) {
      final each = math.max(2, (total - fixed - 1) ~/ 2);
      final n = slotLines(knownChars, knownEms, each);
      knownLabel = lines(row, 1);
      known = boxOf(frameAt(row + 1, n, knownChars, knownEms, false, null));
      row += 1 + n;
      room = each;
    }

    final spotRow = row;
    final slotRow = spotRow + 2;
    final count = slotLines(chars, ems, room);
    final frame = frameAt(slotRow, count, chars, ems, square, reach);
    final target = boxOf(frame);
    final box = target.box;
    // The icon of the card's kind and a clue like "samekh" at full size; on
    // large rules a little less, so that the icons stay near the box.
    final spotWidth = math.min(widest, math.max(box.width, math.min(5.5 * l, math.max(4 * l, box.width + 1.6 * l))));
    final spot = leftHanded
        ? Rect.fromLTWH(box.right - spotWidth, spotRow * l, spotWidth, 2 * l)
        : Rect.fromLTWH(box.left, spotRow * l, spotWidth, 2 * l);

    // Beside the box, and never lower than three quarters down it. On a very
    // low page it must start above the spot, and then goes to the far end so
    // that the notes keep their line.
    final railHeight = icons / columns * tap;
    final lowest = box.top + 0.75 * box.height - railHeight;
    final squeezed = lowest < spot.top;
    // Too low for a column: two by two, with a little less room for the box.
    if (squeezed && columns == 1) {
      return of(
        page: page,
        m: m,
        marginX: marginX,
        leftHanded: leftHanded,
        portrait: portrait,
        chars: chars,
        ems: ems,
        square: square,
        cellPx: cellPx,
        reach: reach,
        knownChars: knownChars,
        knownEms: knownEms,
        columns: 2,
      );
    }
    final beside = leftHanded
        ? math.min(box.left, spot.left) - railGap - railWidth
        : math.max(box.right, spot.right) + railGap;
    final rail = Rect.fromLTWH(
      squeezed ? (leftHanded ? left : right - railWidth) : beside,
      // The notes above hang a little below their line.
      squeezed ? math.max(l, lowest) : math.min(spot.top + 0.15 * l, lowest),
      railWidth,
      railHeight,
    );
    // Under the resting hand, as far as the page goes. Its last rule is the
    // page's last: the number is written below.
    final palmX = box.center.dx + (leftHanded ? -palmAt.dx : palmAt.dx);
    final liftRow = math.min(math.max(((box.center.dy + palmAt.dy) / l).round(), slotRow + count + 2), total) - 2;
    final liftWidth = math.min(right - left, 8 * l);
    final lift = Rect.fromLTWH((palmX - liftWidth / 2).clamp(left, right - liftWidth), liftRow * l, liftWidth, 2 * l);
    // What is free beyond the icons.
    final beyond = leftHanded
        ? Rect.fromLTRB(left, spot.top, rail.left - railGap, math.min(spot.top + 4 * l, lift.top))
        : Rect.fromLTRB(rail.right + railGap, spot.top, right, math.min(spot.top + 4 * l, lift.top));
    return CardLayout._(
      title: lines(0, 1),
      skips: skips,
      about: about,
      notes: lines(
        notesRow,
        2,
        a: squeezed && leftHanded ? rail.right + 6 : null,
        b: squeezed && !leftHanded ? rail.left - 6 : null,
      ),
      knownLabel: knownLabel,
      known: known,
      spot: spot,
      slot: lines(slotRow, count),
      rail: rail,
      railColumns: columns,
      lift: lift,
      drawing: squeezed || beyond.width < 2.5 * l || beyond.height < 2 * l ? null : beyond,
      target: target,
      mirrored: leftHanded,
    );
  }

  /// The rows, right of the red margin. [skips] is [title]'s line, or a line
  /// of its own on a phone; [about] is empty in landscape.
  final Rect title, skips, about, notes;

  /// Free room for a small drawing beyond the icons, or null.
  final Rect? drawing;

  /// What to write, the lines of the box, the icons, and the pencil line
  /// where the hand rests (two rules, written on the second).
  final Rect spot, slot, rail, lift;

  /// How many icons lie beside each other in [rail]: 1 or 2.
  final int railColumns;

  /// The known script's line and box, while it is asked too.
  final Rect? knownLabel;
  final CardBox? known;

  final CardBox target;

  /// For a left hand.
  final bool mirrored;

  LessonFrame get frame => target.frame;
  Rect get box => target.box;
  Rect get reading => target.reading;

  /// Where the paper's rules stop.
  List<RuleClearing> get clearings => [
    if (known != null) RuleClearing(known!.reading),
    RuleClearing(reading),
  ];
}

/// How far an Arabic [text] reaches above and below its line, in em
/// (measured on Amiri), or null when it stays within the usual box: a tail
/// goes deep only on the last letter (م ي ح), a hamza tops an alef.
({double up, double down})? arabicReach(String text) {
  if (!text.runes.any((r) => r >= 0x0621 && r <= 0x06D3)) return null;
  final last = text.substring(text.length - 1);
  final up = text.contains(RegExp('[أإ]')) ? 1.03 : (text.contains(RegExp('[آك]')) ? 0.93 : 0.82);
  final down = text.endsWith('لم') ? 0.74 : 'جحخعغمي'.contains(last) ? 0.6 : ('سشلنىئ'.contains(last) ? 0.38 : 0.3);
  return (up: up, down: down);
}

/// The letter size and the ruled line, as shares of the lesson box's side,
/// that keep a text of this [reach] inside it. The usual box: letters of 0.8,
/// the line at 0.75.
({double unit, double line}) lineFor(({double up, double down})? reach) {
  if (reach == null) return (unit: 0.8, line: 0.75);
  final total = reach.up + reach.down;
  final unit = math.min(0.8, 0.96 / total);
  final slack = 0.96 - total * unit;
  return (unit: unit, line: 0.02 + slack / 2 + reach.up * unit);
}

/// The lesson box of a writing slot of [size]: a square at the left side,
/// for right-to-left scripts too (the page's right edge leaves the hand no
/// room to rest). [square]: Han/kana cell, glyph centred, CJK
/// baseline (≈ 0.88 em below the em top).
///
/// A word ([chars] > 1) gets a box as wide as the word needs, shrunk to
/// fit the slot: the grader renders the whole word into the same frame.
/// [ems]: the word's measured width in its model font, in em (the trace
/// and the grader's reference then stay inside the box, whatever the
/// letters' widths); without it about 0.6 em a letter, 1 em for Han and
/// kana.
///
/// [reach]: how far the text goes above and below its line ([arabicReach]):
/// the line and the letter size are set so that tails, dots and hamzas stay
/// inside the box, for the learner and for the grader's model alike.
///
/// [maxSide]: the physical writing size (`writing_size.dart`) in logical
/// px; the box is no taller than that, centred in the slot.
///
/// [inset]: keeps the box's top-left corner this far below the slot's top
/// (four times that from its left) instead, so boxes of all sizes start at
/// the same place on the page.
LessonFrame slotFrame(
  Size size, {
  bool square = false,
  ({double up, double down})? reach,
  int chars = 1,
  double? ems,
  double? maxSide,
  double? inset,
}) {
  final pad = size.height * 0.05;
  final side = math.max(
    1.0,
    math.min(math.min(size.height - 2 * pad, size.width - 2 * pad), maxSide ?? double.infinity),
  );
  final centred = (size.height - side) / 2;
  final top = inset == null ? centred : math.min(inset, centred);
  final leftGap = inset == null ? pad * 2 : inset * 4;
  final (unit: share, :line) = lineFor(reach);
  final size0 = side * share;
  if (chars > 1) {
    final em = square ? 1.0 : 0.6;
    var unit = size0;
    var width = (ems ?? chars * em) * unit + unit * 0.5;
    final maxWidth = math.max(side, size.width - 4 * pad);
    if (width > maxWidth) {
      unit *= maxWidth / width;
      width = maxWidth;
    }
    width = math.max(width, side);
    final left = math.min(leftGap, math.max(0.0, size.width - width));
    return LessonFrame(
      left: left,
      top: top,
      width: width,
      height: side,
      baselineY: square ? top + (side - unit) / 2 + unit * 0.88 : top + side * line,
      unit: unit,
    );
  }
  final left = math.min(leftGap, math.max(0.0, size.width - side));
  final unit = size0;
  return LessonFrame(
    left: left,
    top: top,
    width: side,
    height: side,
    baselineY: square ? top + side * 0.1 + unit * 0.88 : top + side * line,
    unit: unit,
  );
}

/// The em square inside [f] where `GuidePainter` draws the `0.8 * side` trace
/// font and `ReferenceMask.fromStrokes` maps em-space 0..1 stroke medians.
Rect refEmBox(LessonFrame f) => Rect.fromLTWH(f.centerX - f.unit / 2, f.baselineY - 0.88 * f.unit, f.unit, f.unit);
