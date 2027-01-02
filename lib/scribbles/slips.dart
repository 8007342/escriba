/// Slips of paper that come after the answer (`r4-page` D6): what all of it
/// means, and why it is funny.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../notebook_ui/notebook_ui.dart';
import 'labels.dart';
import 'model.dart';
import 'page_icons.dart';
import 'spec.dart';

/// What an explanation is headed with.
String headingOf(NoteSort sort) => switch (sort) {
  NoteSort.pun => 'word play',
  NoteSort.joke => 'just a joke',
  NoteSort.untrue => 'not true!',
  NoteSort.misspelt => 'spelled wrong on purpose',
  NoteSort.idiom => 'what it really says',
  NoteSort.usage => 'a closer look',
};

/// How long it takes to read [n], for a page that turns by itself.
Duration timeToRead(HelpNote n) {
  final words = [n.why, for (final w in n.words) '${w.text} ${w.meaning}'].join(' ').split(' ').length;
  return Duration(milliseconds: 2500 + 380 * words);
}

/// A free rectangle of [area] for paper that needs [heightAt] some width: the
/// nearest to [near] of those it fits in, else the largest. Null: nowhere are
/// at least [least] free.
Rect? slipPlace(Rect area, List<Turned> taken, {required double Function(double width) heightAt, required Offset near, Size least = const Size(150, 76)}) {
  final solid = [for (final t in taken) t.bounds];
  Rect? fits, largest;
  var best = double.infinity;
  for (final w in [for (final f in const [1.0, 0.86, 0.72, 0.6, 0.5]) area.width * f]) {
    if (w < least.width) break;
    final need = heightAt(w);
    for (var i = 0; i <= 6; i++) {
      final left = area.left + (area.width - w) * i / 6;
      final cuts = [for (final r in solid) if (r.left < left + w && r.right > left) r]..sort((a, b) => a.top.compareTo(b.top));
      var y = area.top;
      for (final r in [...cuts, Rect.fromLTWH(0, area.bottom, 1, 1)]) {
        final to = math.min(r.top, area.bottom);
        if (to - y >= least.height) {
          final free = Rect.fromLTRB(left, y, left + w, to);
          if (free.height >= need) {
            // Close to the sentence, and rather wide than tall.
            final below = near.dy < free.center.dy;
            final at = Rect.fromLTWH(left, below ? math.min(y + 6, to - need) : to - need, w, need);
            final d = (at.center - near).distance + need * 0.5;
            if (d < best) {
              best = d;
              fits = at;
            }
          }
          if (largest == null || free.width * free.height > largest.width * largest.height) largest = free;
        }
        y = math.max(y, r.bottom);
      }
      if (area.width - w < 1) break;
    }
  }
  return fits ?? largest;
}

/// The text of a slip in a size that suits the rules [m].
double slipSize(RuleMetrics m) => math.max(13, m.bodySize * 0.72);

/// Why it is funny, taped to the page.
class ExplainSlip extends StatelessWidget {
  const ExplainSlip(this.note, {super.key, required this.lang, required this.size});

  final HelpNote note;

  /// Of the sentence.
  final String lang;
  final double size;

  static const _pad = EdgeInsets.fromLTRB(16, 10, 16, 10);

  static double heightAt(HelpNote note, String lang, double size, double width) {
    final p = TextPainter(text: _text(note, lang, size), textDirection: TextDirection.ltr)..layout(maxWidth: math.max(40, width - _pad.horizontal - 2));
    final h = p.height + _pad.vertical + size * 1.9 + 12;
    p.dispose();
    return h;
  }

  static TextSpan _text(HelpNote note, String lang, double size) {
    final base = Labels.style('', size, NotebookPalette.ink).copyWith(height: 1.3);
    return TextSpan(
      style: base,
      children: [
        TextSpan(text: note.why, style: Labels.style(note.why, size, NotebookPalette.ink).copyWith(height: 1.3)),
        for (final w in note.words) ...[
          const TextSpan(text: '\n'),
          TextSpan(
            text: '\u2068${w.text}\u2069',
            style: base.copyWith(color: const Color(0xFF2F4FA8), fontWeight: FontWeight.w700),
          ),
          if (w.reading case final r?) TextSpan(text: '  $r', style: Labels.style(r, size * 0.92, NotebookPalette.pencil).copyWith(height: 1.3)),
          TextSpan(text: ' = ${w.meaning}', style: Labels.style(w.meaning, size, NotebookPalette.ink).copyWith(height: 1.3)),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => _Paper(
    color: const Color(0xFFFFFBEA),
    more: true,
    child: SingleChildScrollView(
      padding: _pad,
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: size * 1.9,
              child: Highlighter(
                color: const Color(0xFFD9B8FF),
                seed: 'why',
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    SizedBox.square(dimension: size * 1.5, child: CustomPaint(painter: KindDoodlePainter(note.sort == NoteSort.pun ? 'pun' : note.sort == NoteSort.idiom ? 'saying' : 'joke'))),
                    Text(headingOf(note.sort), style: Labels.style('', size * 1.05, NotebookPalette.ink)),
                    const SizedBox(width: 2),
                  ],
                ),
              ),
            ),
            Text.rich(_text(note, lang, size), textScaler: TextScaler.noScaling),
          ],
        ),
      ),
    ),
  );
}

/// What all of it means.
class MeaningSlip extends StatelessWidget {
  const MeaningSlip(this.text, {super.key, required this.size, this.onTap});

  final String text;
  final double size;
  final VoidCallback? onTap;

  static const _pad = EdgeInsets.fromLTRB(14, 9, 14, 9);
  static TextStyle _style(String t, double size) => Labels.style(t, size, const Color(0xFF2F4FA8)).copyWith(height: 1.3);

  static Size sizeIn(String text, double size, double width) {
    final p = TextPainter(text: TextSpan(text: text, style: _style(text, size)), textDirection: TextDirection.ltr, textWidthBasis: TextWidthBasis.longestLine)
      ..layout(maxWidth: math.max(40, width - _pad.horizontal - 2));
    final s = Size(math.min(width, p.width + _pad.horizontal + 4), p.height + _pad.vertical);
    p.dispose();
    return s;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: _Paper(
      color: const Color(0xFFFFF6CF),
      tape: false,
      child: SingleChildScrollView(
        padding: _pad,
        child: Semantics(liveRegion: true, child: Text(text, style: _style(text, size), textScaler: TextScaler.noScaling)),
      ),
    ),
  );
}

class _Paper extends StatelessWidget {
  const _Paper({required this.color, required this.child, this.tape = true, this.more = false});

  final Color color;
  final bool tape;

  /// It may be longer than the paper: then an arrow points down until the end
  /// was seen.
  final bool more;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _PaperPainter(color),
    foregroundPainter: tape ? const _TapePainter() : null,
    child: more ? _Long(color: color, child: child) : child,
  );
}

class _Long extends StatefulWidget {
  const _Long({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  State<_Long> createState() => _LongState();
}

class _LongState extends State<_Long> {
  bool _more = false;

  bool _look(ScrollMetrics m) {
    final more = m.extentAfter > 4;
    if (more != _more) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? setState(() => _more = more) : null);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollMetricsNotification>(
    onNotification: (n) => _look(n.metrics),
    child: NotificationListener<ScrollNotification>(
      onNotification: (n) => _look(n.metrics),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(padding: const EdgeInsets.only(top: 8, bottom: 2), child: widget.child),
          if (_more)
            Positioned(
              right: 8,
              bottom: 5,
              width: 26,
              height: 26,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
                  child: const CustomPaint(painter: _MorePainter()),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _MorePainter extends CustomPainter {
  const _MorePainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(size.width * 0.5, size.height * 0.2)
      ..lineTo(size.width * 0.5, size.height * 0.78)
      ..moveTo(size.width * 0.28, size.height * 0.56)
      ..lineTo(size.width * 0.5, size.height * 0.8)
      ..lineTo(size.width * 0.72, size.height * 0.56),
    penPaint(NotebookPalette.ink, width: 1.8),
  );

  @override
  bool shouldRepaint(_MorePainter old) => false;
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size, hand = Hand(3), p = Path()..moveTo(0, 1);
    // Cut by hand: the edges are not quite straight.
    for (var x = 20.0; x < r.width; x += 20) {
      p.lineTo(x, 1 + hand.j(0.7));
    }
    p
      ..lineTo(r.right, 0)
      ..lineTo(r.right - 1, r.bottom);
    for (var x = r.width - 18; x > 0; x -= 18) {
      p.lineTo(x, r.bottom + hand.j(0.8));
    }
    p
      ..lineTo(1, r.bottom - 1)
      ..close();
    canvas
      ..drawPath(
        p.shift(const Offset(1.5, 3)),
        Paint()
          ..color = const Color(0x38201810)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
      )
      ..drawPath(p, Paint()..color = color)
      ..drawPath(p, penPaint(const Color(0x30503C28), width: 0.8));
  }

  @override
  bool shouldRepaint(_PaperPainter old) => old.color != color;
}

class _TapePainter extends CustomPainter {
  const _TapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromCenter(center: Offset(size.width / 2, 1), width: 64, height: 17);
    canvas
      ..save()
      ..translate(r.center.dx, r.center.dy)
      ..rotate(-0.035)
      ..translate(-r.center.dx, -r.center.dy)
      ..drawRect(r, Paint()..color = const Color(0xB3BFE3EE))
      ..drawRect(r, penPaint(const Color(0x40406070), width: 0.7))
      ..restore();
  }

  @override
  bool shouldRepaint(_TapePainter old) => false;
}
