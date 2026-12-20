import 'package:escriba/app/writing_size.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('input class', () {
    test('what the learner wrote with wins, then the pointer media query, then the screen', () {
      expect(resolveInputClass(observed: InputClass.fine, platformCoarse: true, shortestSide: 390), InputClass.fine);
      expect(
        resolveInputClass(observed: InputClass.coarse, platformCoarse: false, shortestSide: 900),
        InputClass.coarse,
      );
      expect(resolveInputClass(platformCoarse: true, shortestSide: 900), InputClass.coarse);
      expect(resolveInputClass(platformCoarse: false, shortestSide: 390), InputClass.fine);
      expect(resolveInputClass(shortestSide: 390), InputClass.coarse);
      expect(resolveInputClass(shortestSide: 720), InputClass.fine);
    });
  });

  group('cell size', () {
    test('a finger keeps the page-filling cell by default; a stylus/mouse gets ≈37.5 mm', () {
      expect(writingCellPx(WritingSize.auto, InputClass.coarse), isNull);
      expect(writingCellMm(WritingSize.auto, InputClass.fine), 37.5);
      expect(writingCellPx(WritingSize.auto, InputClass.fine), closeTo(141.73, 0.01));
    });

    test('small < medium < large for both input classes; mm convert at 96 px/in', () {
      for (final input in InputClass.values) {
        final s = writingCellPx(WritingSize.small, input)!;
        final m = writingCellPx(WritingSize.medium, input)!;
        final l = writingCellPx(WritingSize.large, input) ?? double.infinity;
        expect(s, lessThan(m));
        expect(m, lessThan(l));
      }
      expect(writingCellPx(WritingSize.small, InputClass.fine), closeTo(22 * 96 / 25.4, 1e-9));
      expect(kFineCellMm.values.every((mm) => mm >= 15 && mm <= 45), isTrue);
    });

    test('stored values parse, unknown ones fall back to auto', () {
      expect(writingSizeOf('small'), WritingSize.small);
      expect(writingSizeOf(null), WritingSize.auto);
      expect(writingSizeOf('huge'), WritingSize.auto);
    });
  });

  group('slot lines', () {
    test('fill takes every line; a cell takes whole lines for a 90% box', () {
      expect(slotLinesFor(null, 30, 12), 12);
      expect(slotLinesFor(113.4, 30, 12), 5); // 126 px / 30 = 4.2 → 5 lines
      expect(slotLinesFor(113.4, 30, 3), 3); // capped by the page
      expect(slotLinesFor(107.9, 30, 12), 4); // 119.9 px: 4 lines (rounding slack)
      expect(slotLinesFor(10, 30, 12), 2); // at least two lines
      expect(slotLinesFor(10, 30, 1), 1);
      expect(slotLinesFor(10, 30, 0), 0);
    });
  });
}
