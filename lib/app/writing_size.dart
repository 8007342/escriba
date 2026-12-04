/// Physical writing size: how big the lesson box (the cell one letter is
/// written in) is, by input class and the learner's "writing size" choice.
///
/// Sizes are physical millimetres at the CSS reference of 96 logical px per
/// inch, so a cell keeps its size whatever the page size: on a 14-inch
/// laptop a stylus or mouse writes in a notebook-sized cell instead of one
/// stretched across the whole page. A finger on a phone keeps the page-
/// filling cell it had ([fill]).
library;

/// The learner's choice (Quick settings / Settings). [auto] picks by input.
enum WritingSize { auto, small, medium, large }

/// Precision of the input that writes: a finger (coarse) or a stylus or
/// mouse (fine).
enum InputClass { coarse, fine }

/// Logical px per millimetre at the CSS reference (96 px per inch).
const double kLogicalPxPerMm = 96 / 25.4;

/// The page-filling cell (the cell before physical sizing).
const double? fill = null;

/// Cell sides in mm for a fine pointer (stylus, mouse): like ruled-notebook
/// handwriting, about a third of the old page-filling cell on a laptop.
const Map<WritingSize, double> kFineCellMm = {WritingSize.small: 22, WritingSize.medium: 30, WritingSize.large: 42};

/// Cell sides in mm for a finger; `large` (the finger default) fills the
/// slot as before.
const Map<WritingSize, double?> kCoarseCellMm = {
  WritingSize.small: 30,
  WritingSize.medium: 42,
  WritingSize.large: fill,
};

/// Screens narrower than this (logical px, shortest side) are phones.
const double kPhoneShortestSide = 600;

/// The input class in effect: what the learner last wrote with ([observed]),
/// else the platform's primary pointer (`pointer: coarse`), else a phone-
/// sized screen means a finger.
InputClass resolveInputClass({InputClass? observed, bool? platformCoarse, required double shortestSide}) =>
    observed ??
    switch (platformCoarse) {
      true => InputClass.coarse,
      false => InputClass.fine,
      null => shortestSide < kPhoneShortestSide ? InputClass.coarse : InputClass.fine,
    };

/// The default size for [input]: medium for a stylus/mouse, large for a finger.
WritingSize effectiveWritingSize(WritingSize chosen, InputClass input) =>
    chosen != WritingSize.auto ? chosen : (input == InputClass.fine ? WritingSize.medium : WritingSize.large);

/// The cell side in mm ([fill] = fill the slot).
double? writingCellMm(WritingSize chosen, InputClass input) {
  final size = effectiveWritingSize(chosen, input);
  return input == InputClass.fine ? kFineCellMm[size] : kCoarseCellMm[size];
}

/// The cell side in logical px ([fill] = fill the slot).
double? writingCellPx(WritingSize chosen, InputClass input) {
  final mm = writingCellMm(chosen, input);
  return mm == null ? null : mm * kLogicalPxPerMm;
}

/// Lines a writing slot takes for a [cellPx] cell on rules [lineSpacing]
/// apart, given [available] lines: the lesson box is 90% of the slot's
/// height (`slotFrame`), rounded up to whole lines (the box is then capped
/// at [cellPx] inside the slot), at least [minLines].
/// [cellPx] null: all [available] lines.
int slotLinesFor(double? cellPx, double lineSpacing, int available, {int minLines = 2}) {
  if (cellPx == null || lineSpacing <= 0 || available <= 0) return available;
  final want = (cellPx / 0.9 / lineSpacing - 0.02).ceil();
  return want.clamp(minLines < available ? minLines : available, available);
}

/// Parses a stored setting value.
WritingSize writingSizeOf(Object? v) =>
    WritingSize.values.firstWhere((e) => e.name == v, orElse: () => WritingSize.auto);
