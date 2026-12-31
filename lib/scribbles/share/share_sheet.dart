/// The postcard laid over the notebook, with a line to post and the ways out
/// (`nf-share-scribble` D3). Nothing leaves the device but by a tap here.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../app/platform/share_image.dart';
import '../../notebook_ui/notebook_ui.dart';
import 'postcard.dart';
import 'share_lines.dart';

class ShareSheet extends StatefulWidget {
  const ShareSheet({
    super.key,
    required this.draw,
    required this.lines,
    required this.language,
    required this.onClose,
    this.encode = encodePostcard,
  });

  /// Makes the picture; called once. The sheet disposes of it.
  final Future<ui.Image> Function() draw;
  final Future<Uint8List> Function(ui.Image card) encode;
  final ShareLines lines;
  final String language;
  final VoidCallback onClose;

  @override
  State<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<ShareSheet> {
  ui.Image? _card;
  Uint8List? _png;
  bool _broken = false;
  late String _line = widget.lines.next(widget.language);

  /// What came of the last tap.
  String? _note;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_make()));
  }

  @override
  void dispose() {
    _card?.dispose();
    super.dispose();
  }

  /// The sheet is seen first, then the picture, and only then is it encoded,
  /// which holds the browser for a moment: nothing moves by then.
  Future<void> _make() async {
    try {
      final card = await widget.draw();
      if (!mounted) return card.dispose();
      setState(() => _card = card);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      if (!mounted) return;
      final png = await widget.encode(card);
      if (mounted) setState(() => _png = png);
    } catch (_) {
      if (mounted) setState(() => _broken = true);
    }
  }

  /// [call] runs within the tap, before anything is awaited.
  void _send(Future<PictureOutcome> Function(Uint8List png) call, String? done) {
    final png = _png;
    if (png == null) return;
    final outcome = call(png);
    unawaited(
      outcome.then((o) {
        if (!mounted) return;
        setState(
          () => _note = switch (o) {
            PictureOutcome.done => done,
            PictureOutcome.cancelled => null,
            PictureOutcome.failed => 'that did not work here',
          },
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sharing = PictureSharing.instance, ways = sharing.ways;
    final ready = _png != null;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              key: const Key('share-behind'),
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: widget.onClose,
              child: const ColoredBox(color: Color(0x8C1A140C)),
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, box) {
                final wide = box.maxWidth > box.maxHeight;
                final head = wide ? 18.0 : 44.0; // room for the cross over a picture
                const pad = 18.0, ratio = PostcardLayout.width / PostcardLayout.height;
                final rule = (box.biggest.shortestSide / 19).clamp(26.0, 40.0);
                final m = RuleMetrics(lineSpacing: rule);
                // The words' share of the sheet; the picture gets the rest.
                final words = wide ? math.min(320.0, box.maxWidth * 0.42) : math.max(230.0, rule * 6.6);
                final high = math.min(box.maxHeight - pad - head - (wide ? 0 : words), 820.0);
                final card = Size(
                  math.max(0, math.min(high * ratio, box.maxWidth - 2 * pad - (wide ? words + pad : 0))),
                  0,
                );
                final picture = SizedBox(width: card.width, height: card.width / ratio, child: _picture(m));
                final text = _words(m, sharing, ways, ready, wide);
                return Center(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    // A tap on the paper does not fall through to what closes.
                    onTap: () {},
                    child: RulesScope(
                      metrics: m,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: NotebookPalette.paperBack,
                          boxShadow: [BoxShadow(color: Color(0x73000000), blurRadius: 18, offset: Offset(3, 7))],
                        ),
                        child: Stack(
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(pad, head, pad, pad),
                              child: wide
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        picture,
                                        const SizedBox(width: pad),
                                        SizedBox(width: words, height: card.width / ratio, child: text),
                                      ],
                                    )
                                  : Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        picture,
                                        SizedBox(
                                          width: math.max(card.width, math.min(box.maxWidth - 2 * pad, 300)),
                                          height: words,
                                          child: text,
                                        ),
                                      ],
                                    ),
                            ),
                            Positioned(top: 0, right: 0, child: _Cross(onTap: widget.onClose)),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _picture(RuleMetrics m) => DecoratedBox(
    decoration: const BoxDecoration(
      color: NotebookPalette.paper,
      boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 5, offset: Offset(1, 2))],
    ),
    child: _broken
        ? Center(
            child: Text('the picture could not be made', textAlign: TextAlign.center, style: HandStyles.small(m)),
          )
        : _card == null
        ? null
        : Semantics(
            image: true,
            label: 'your scribble as a postcard',
            child: RawImage(key: const Key('share-picture'), image: _card, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
          ),
  );

  Widget _words(RuleMetrics m, PictureSharing sharing, PictureWays ways, bool ready, bool wide) {
    final rule = m.lineSpacing;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Room for the longest line, so that nothing jumps when it is swapped.
        SizedBox(
          height: rule * (wide ? 5 : 2.3),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 300 : 420),
                child: Text(
                  // The last word is not left alone on a line.
                  _line.replaceFirstMapped(RegExp(r' (\S+)$'), (m) => '\u00A0${m[1]}'),
                  key: const Key('share-line'),
                  textAlign: TextAlign.center,
                  style: HandStyles.body(m).copyWith(fontSize: rule * 0.68, height: 1.25),
                ),
              ),
            ),
          ),
        ),
        _Written(
          key: const Key('share-another'),
          label: 'another line',
          size: rule * 0.6,
          color: NotebookPalette.pencil,
          onTap: () => setState(() => _line = widget.lines.next(widget.language)),
        ),
        SizedBox(height: rule * (wide ? 0.6 : 0.1)),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: rule * 0.7,
          children: [
            if (ways.share)
              _Written(
                key: const Key('share-share'),
                label: 'share',
                size: rule * 0.95,
                color: FeedbackInk.blue,
                onTap: ready ? () => _send((png) => sharing.share(png, shareText(_line)), null) : null,
              ),
            if (ways.copy)
              _Written(
                key: const Key('share-copy'),
                label: 'copy picture',
                size: rule * (ways.share ? 0.75 : 0.95),
                onTap: ready ? () => _send(sharing.copy, 'copied') : null,
              ),
            if (ways.save)
              _Written(
                key: const Key('share-save'),
                label: 'save picture',
                size: rule * (ways.share || ways.copy ? 0.75 : 0.95),
                onTap: ready ? () => _send(sharing.save, 'saved') : null,
              ),
          ],
        ),
        SizedBox(
          height: rule,
          child: Center(
            child: Semantics(
              liveRegion: true,
              child: Text(_note ?? '', key: const Key('share-note'), style: HandStyles.small(m)),
            ),
          ),
        ),
      ],
    );
  }
}

/// An underlined word to tap; pale and still while [onTap] is null. A plain
/// tap, so that the browser sees its call in the same event.
class _Written extends StatelessWidget {
  const _Written({super.key, required this.label, required this.size, required this.onTap, this.color = NotebookPalette.ink});

  final String label;
  final double size;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = onTap == null ? color.withValues(alpha: 0.35) : color;
    return Semantics(
      identifier: semanticsIdOf(key),
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: HandUnderline(
              arrow: false,
              seed: label,
              color: c,
              child: Text(
                label,
                style: HandStyles.title(RulesScope.of(context), color: c).copyWith(fontSize: size),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cross extends StatelessWidget {
  const _Cross({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: 'share-close',
    button: true,
    label: 'close',
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      key: const Key('share-close'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: const SizedBox.square(dimension: 48, child: CustomPaint(painter: _CrossPainter())),
    ),
  );
}

class _CrossPainter extends CustomPainter {
  const _CrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final at = Rect.fromCenter(center: size.center(Offset.zero), width: 24, height: 24);
    canvas.drawPath(Hand(3).cross(at), penPaint(NotebookPalette.ink, width: 2.4));
  }

  @override
  bool shouldRepaint(_CrossPainter old) => false;
}
