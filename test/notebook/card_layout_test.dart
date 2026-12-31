// The rows of a writing card and their mirroring (practice-card spec).
import 'dart:math' as math;

import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/pages/card/card_layout.dart';
import 'package:escriba/notebook_ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const screens = [Size(1180, 820), Size(820, 1180), Size(390, 844), Size(360, 640), Size(640, 360), Size(1366, 1024)];

/// What is written: characters, width in em, square cells.
const items = {
  'a letter': (1, null, false),
  'two Chinese characters': (2, 2.0, true),
  'eight Latin letters': (8, 4.2, false),
  'an Arabic word': (3, 1.4, false),
};

void main() {
  CardLayout lay(Size screen, {bool left = false, String item = 'a letter', double? cell = 142, int known = 0}) {
    final notebook = NotebookLayout.of(screen, leftHanded: left);
    final sheet = notebook.pages.last;
    final m = RuleMetrics.forPage(sheet.size);
    final (chars, ems, square) = items[item]!;
    return CardLayout.of(
      page: Size(sheet.width - 10, sheet.height - 1.6 * m.lineSpacing),
      m: m,
      marginX: m.marginX,
      leftHanded: left,
      portrait: !notebook.landscape,
      chars: chars,
      ems: ems,
      square: square,
      cellPx: cell,
      reach: null,
      knownChars: known,
    );
  }

  for (final screen in screens) {
    for (final left in [false, true]) {
      for (final item in items.keys) {
        for (final cell in [83.0, 142.0, null]) {
          test('$item at $screen, ${left ? 'left' : 'right'} hand, cell $cell', () {
            final c = lay(screen, left: left, item: item, cell: cell);
            expect(c.spot.overlaps(c.box), isFalse);
            expect(c.rail.overlaps(c.box), isFalse);
            expect(c.rail.overlaps(c.spot), isFalse);
            expect(c.rail.overlaps(c.notes), isFalse);
            expect(c.rail.overlaps(c.target.surface), isFalse, reason: 'the pen never presses an icon');
            // The spot, the box and the lift hint share an edge.
            double edge(Rect r) => left ? r.right : r.left;
            expect(edge(c.spot), closeTo(edge(c.box), 0.01));
            expect(edge(c.lift), closeTo(edge(c.box), 0.01));
            // The icons lie on the side away from the palm's arm.
            expect(c.rail.center.dx, left ? lessThan(c.box.left) : greaterThan(c.box.right));
            // Three fingertips, and none low beside the box.
            expect(c.rail.size, const Size(44, 132));
            expect(c.rail.top, greaterThanOrEqualTo(0));
            expect(c.rail.bottom, lessThanOrEqualTo(math.max(c.box.top + 0.75 * c.box.height, c.title.bottom + 132) + 0.01));
            expect(c.lift.top, greaterThanOrEqualTo(c.box.bottom));
            expect(c.lift.width, lessThanOrEqualTo(c.spot.width));
          });
        }
      }
    }
  }

  test('the title, the notes and the red margin do not mirror', () {
    // Portrait: the notebook itself is the same for both hands.
    for (final screen in const [Size(820, 1180), Size(390, 844)]) {
      final r = lay(screen), l = lay(screen, left: true);
      expect((l.title, l.about, l.notes), (r.title, r.about, r.notes));
      expect(l.box.size, r.box.size);
      expect(l.box.top, r.box.top);
    }
  });

  test('rows above the box: 5 lines in landscape, 7 in portrait, 8 on a phone', () {
    for (final (screen, rows) in const [(Size(1180, 820), 5), (Size(820, 1180), 7), (Size(390, 844), 8)]) {
      final m = RuleMetrics.forPage(NotebookLayout.of(screen).pages.last.size);
      expect(lay(screen).slot.top, closeTo(rows * m.lineSpacing, 0.01), reason: '$screen');
    }
  });

  test('a box for several characters is a tenth larger', () {
    final one = lay(screens.first), word = lay(screens.first, item: 'an Arabic word');
    expect(word.box.height / one.box.height, closeTo(kWordBoxScale, 0.01));
  });

  test('the known script has a box of its own above the spot', () {
    for (final screen in screens) {
      for (final left in [false, true]) {
        final c = lay(screen, left: left, known: 1);
        expect(c.known!.box.bottom, lessThanOrEqualTo(c.spot.top), reason: '$screen');
        expect(c.known!.box.overlaps(c.rail), isFalse, reason: '$screen $left');
        expect(c.clearings, hasLength(2));
      }
    }
  });
}
