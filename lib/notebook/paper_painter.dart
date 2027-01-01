import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../notebook_ui/theme.dart';

/// Which page of the notebook a page widget is.
enum PageSide {
  /// Landscape spread, left of the spine.
  left,

  /// Landscape spread, right of the spine.
  right,

  /// Portrait: one page, spiral on its left edge.
  single,
}

/// A sheet of white paper: faint fibre tone, the red margin line near its
/// left edge, and shading toward the binding (gutter). The blue rules are
/// painted with the content ([RulesPainter]) so text stays on them.
class PaperPainter extends CustomPainter {
  const PaperPainter({required this.side, required this.marginX});

  final PageSide side;
  final double marginX;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = NotebookPalette.paper);

    // Very soft tonal variation (light falling across the page).
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x00FFFFFF), Color(0x0A6B5A3A)],
        ).createShader(rect),
    );

    // Gutter: the page curves down into the binding.
    final gutterW = math.min(size.width * 0.12, 46.0);
    if (side == PageSide.left) {
      final g = Rect.fromLTWH(size.width - gutterW, 0, gutterW, size.height);
      canvas.drawRect(
        g,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x00000000), Color(0x1F000000), Color(0x40000000)],
            stops: [0, 0.75, 1],
          ).createShader(g),
      );
    } else if (side == PageSide.right) {
      final g = Rect.fromLTWH(0, 0, gutterW, size.height);
      canvas.drawRect(
        g,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0x40000000), Color(0x1A000000), Color(0x00000000)],
            stops: [0, 0.25, 1],
          ).createShader(g),
      );
    } else {
      final g = Rect.fromLTWH(0, 0, 18, size.height);
      canvas.drawRect(
        g,
        Paint()..shader = const LinearGradient(colors: [Color(0x22000000), Color(0x00000000)]).createShader(g),
      );
    }

    // Red margin line near the left of the page.
    canvas.drawLine(
      Offset(marginX, 0),
      Offset(marginX, size.height),
      Paint()
        ..color = NotebookPalette.margin.withValues(alpha: 0.85)
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(PaperPainter old) => old.side != side || old.marginX != marginX;
}

/// The back of a page while it turns (no rules: we see through the paper).
class PaperBackPainter extends CustomPainter {
  const PaperBackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = NotebookPalette.paperBack);
    final rule = Paint()
      ..color = NotebookPalette.rule.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (var y = 40.0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
  }

  @override
  bool shouldRepaint(PaperBackPainter old) => false;
}

/// The notebook cover (dark navy, peeking out around the pages) and the
/// page-stack thickness along the outer edges.
class CoverPainter extends CustomPainter {
  const CoverPainter({
    required this.cover,
    required this.pages,
    required this.stackRight,
    this.stackLeft = false,
    this.foldedBack,
  });

  /// Portrait, notebook folded back on itself: the back half's last page,
  /// showing a little below and right of the front page (with the sheet
  /// edges between them). The cover is then the front cover folded round
  /// behind everything.
  final Rect? foldedBack;

  /// Cover rectangle (painter coordinates).
  final Rect cover;

  /// Page rectangles, to draw the stack under them.
  final List<Rect> pages;

  /// Draw a stack of page edges on the right (outer) edge of the last page.
  final bool stackRight;

  /// …and on the left edge of the first page (open book, landscape).
  final bool stackLeft;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(cover, const Radius.circular(7));
    // Shadow on the desk.
    canvas.drawRRect(
      rr.shift(const Offset(5, 9)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF26314A), NotebookPalette.cover, Color(0xFF141A27)],
        ).createShader(cover),
    );
    // Cloth/board texture: fine diagonal hatch, barely visible.
    canvas.save();
    canvas.clipRRect(rr);
    final hatch = Paint()
      ..color = const Color(0x0DFFFFFF)
      ..strokeWidth = 1;
    for (var x = cover.left - cover.height; x < cover.right; x += 5) {
      canvas.drawLine(Offset(x, cover.bottom), Offset(x + cover.height, cover.top), hatch);
    }
    canvas.restore();
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = NotebookPalette.coverEdge,
    );

    // Page stack: a few sheet edges offset outward and down.
    final edge = Paint()..color = const Color(0xFFE9E5DC);
    final line = Paint()
      ..color = const Color(0x33000000)
      ..strokeWidth = 0.6;
    for (var i = 4; i >= 1; i--) {
      final d = i * 1.1;
      if (stackRight && pages.isNotEmpty) {
        final p = pages.last;
        final r = Rect.fromLTRB(p.left + 4, p.top + d * 0.6, p.right + d, p.bottom + d);
        canvas.drawRect(r, edge);
        canvas.drawLine(r.topRight, r.bottomRight, line);
        canvas.drawLine(r.bottomLeft, r.bottomRight, line);
      }
      if (stackLeft && pages.isNotEmpty) {
        final p = pages.first;
        final r = Rect.fromLTRB(p.left - d, p.top + d * 0.6, p.right - 4, p.bottom + d);
        canvas.drawRect(r, edge);
        canvas.drawLine(r.topLeft, r.bottomLeft, line);
        canvas.drawLine(r.bottomLeft, r.bottomRight, line);
      }
    }
    final back = foldedBack;
    if (back != null && pages.isNotEmpty) {
      final p = pages.first;
      // The folded-under back half: its last page, the sheet edges between
      // it and the front page, and a shadow where the halves meet.
      canvas.drawRect(
        back.shift(const Offset(0.5, 1)),
        Paint()
          ..color = const Color(0x55000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
      canvas.drawRect(back, Paint()..color = NotebookPalette.paperBack);
      // It shows on the edge away from the spiral.
      final atLeft = back.left < p.left;
      void side(Rect r) => atLeft ? canvas.drawLine(r.topLeft, r.bottomLeft, line) : canvas.drawLine(r.topRight, r.bottomRight, line);
      side(back);
      canvas.drawLine(back.bottomLeft, back.bottomRight, line);
      for (var i = 3; i >= 1; i--) {
        final t = i / 4;
        final r = Rect.fromLTRB(
          atLeft ? p.left + (back.left - p.left) * t : p.left + 2,
          p.top + (back.top - p.top) * t,
          atLeft ? p.right - 2 : p.right + (back.right - p.right) * t,
          p.bottom + (back.bottom - p.bottom) * t,
        );
        canvas.drawRect(r, edge);
        side(r);
        canvas.drawLine(r.bottomLeft, r.bottomRight, line);
      }
    }
    // Contact shadow of the pages on the cover.
    for (final p in pages) {
      canvas.drawRect(
        p.shift(const Offset(1, 2)),
        Paint()
          ..color = const Color(0x40000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
  }

  @override
  bool shouldRepaint(CoverPainter old) =>
      old.cover != cover || old.stackRight != stackRight || old.stackLeft != stackLeft ||
      old.foldedBack != foldedBack || !_same(old.pages, pages);

  static bool _same(List<Rect> a, List<Rect> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
