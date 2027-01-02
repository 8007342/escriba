import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../notebook_ui/theme.dart';
import 'closed_cover.dart';
import 'cover_page.dart';
import 'slip.dart';

/// The closed notebook on the desk that opens, once, onto the app.
///
/// On the web `web/index.html` shows the same notebook from the first paint
/// ([CoverPage]); this one lies under it, unseen, until the app is ready.
class CoverOpening extends StatefulWidget {
  const CoverOpening({
    super.key,
    this.open,
    this.leftHanded,
    this.error,
    this.onRetry,
    this.page = coverPage,
    this.pictures = _loadPictures,
  });

  /// Builds the open notebook; null until it can be built. It gets the
  /// animation for `Notebook(reveal:)`, complete once the cover is open.
  final Widget Function(Animation<double> reveal)? open;

  /// Null until known.
  final bool? leftHanded;

  /// Why the notebook did not open; a tap calls [onRetry].
  final Object? error;
  final VoidCallback? onRetry;

  /// The page's cover, and loading this one's pictures (tests replace both).
  final CoverPage? Function() page;
  final Future<void> Function(BuildContext context, CoverArt art) pictures;

  /// A closed notebook is seen at least this long.
  static const closedFor = Duration(milliseconds: 400);
  static const slowAfter = Duration(seconds: 8);
  static const landscapeTurn = Duration(milliseconds: 900);
  static const portraitTurn = Duration(milliseconds: 600);

  /// The turn starts when three frames came no later than [even] apart, or
  /// after [settle] all the same.
  static const even = Duration(milliseconds: 25);
  static const settle = Duration(milliseconds: 700);

  /// A late frame moves the turn on by this much at most: it is delayed, and
  /// nothing of it is jumped over.
  static const longestStep = Duration(milliseconds: 34);

  /// The tabs slide out at the end of the turn, for this long.
  static const tabs = Duration(milliseconds: 250);

  static Future<void> _loadPictures(BuildContext context, CoverArt art) async {
    await Future.wait([for (final a in [art.cover, art.press]) precacheImage(AssetImage(a), context, onError: (_, _) {})]);
  }

  @override
  State<CoverOpening> createState() => CoverOpeningState();
}

enum CoverPhase { closed, turning, open }

class CoverOpeningState extends State<CoverOpening> with TickerProviderStateMixin {
  CoverPhase get phase => _phase;
  CoverPhase _phase = CoverPhase.closed;

  late final CoverPage? _page = widget.page();
  late final AnimationController _turn = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _opened();
    });
  late final Animation<double> _reveal = _turn.drive(CurveTween(curve: _LastPart(() => _tabsFrom)));

  /// The share of the turn after which the tabs come out.
  double _tabsFrom = 0;

  final _app = GlobalKey();

  /// The app, built anew only when the one above this does so: not for each
  /// step of the opening.
  Widget? _notebook;

  /// The left page, for the back of the cover (landscape).
  ui.Image? _picture;

  /// The turning cover is there; at the start of the turn it looks as the
  /// closed one does.
  bool _set = false;

  /// The web page turns its cover, and this one's is no longer drawn.
  bool _byPage = false;
  Timer? _tabsTimer;
  Ticker? _clock;

  final _seen = Completer<void>();
  Timer? _seenTimer, _slowTimer;
  bool _slow = false, _pageGone = false, _opening = false;
  Size? _turnSize;
  Object? _told;

  @override
  void initState() {
    super.initState();
    _pageGone = _page == null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _seenTimer = Timer(CoverOpening.closedFor, _seen.complete);
      _next();
    });
    _waitSlow();
  }

  @override
  void didUpdateWidget(CoverOpening oldWidget) {
    super.didUpdateWidget(oldWidget);
    _notebook = null;
    if (oldWidget.error != null && widget.error == null) {
      _slow = false;
      _waitSlow();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _next());
  }

  @override
  void dispose() {
    _seenTimer?.cancel();
    _slowTimer?.cancel();
    _tabsTimer?.cancel();
    _clock?.dispose();
    _turn.dispose();
    _picture?.dispose();
    super.dispose();
  }

  void _waitSlow() {
    _slowTimer?.cancel();
    _slowTimer = Timer(CoverOpening.slowAfter, () {
      if (mounted && _phase == CoverPhase.closed && widget.open == null) setState(() => _slow = true);
    });
  }

  ClosedCoverLayout _layout() => ClosedCoverLayout.of(
    MediaQuery.sizeOf(context),
    padding: MediaQuery.paddingOf(context),
    leftHanded: widget.leftHanded ?? _page?.leftHanded ?? false,
  );

  void _tellPage(ClosedCoverLayout l) {
    final size = MediaQuery.sizeOf(context);
    final hand = widget.leftHanded ?? _page?.leftHanded ?? false;
    final now = (l.cover, l.coils, size, hand);
    if (_page == null || _told == now || size.isEmpty) return;
    _told = now;
    _page.up(l.cover, l.coils, size, leftHanded: hand);
  }

  void _next() {
    if (!mounted) return;
    if (widget.error != null) unawaited(_pageGoes());
    if (widget.open != null && !_opening) {
      _opening = true;
      _slowTimer?.cancel();
      unawaited(_open());
    }
  }

  Future<void> _pageGoes() async {
    if (_pageGone) return;
    await _page!.finish().timeout(const Duration(seconds: 3), onTimeout: () {});
    if (mounted) setState(() => _pageGone = true);
  }

  /// The notebook is built under the cover: opens it.
  Future<void> _open() async {
    try {
      await _handOverAndTurn();
    } catch (_) {
      // Whatever went wrong with the cover, the notebook opens.
      if (mounted) _turn.value = 1;
      await _pageGoes();
    }
  }

  /// A picture that fails or is late does not hold the learner up.
  Future<void> _loaded() async {
    try {
      await widget.pictures(context, _layout().art).timeout(const Duration(milliseconds: 1500));
    } catch (_) {}
  }

  Future<void> _handOverAndTurn() async {
    await _loaded();
    for (var i = 0; i < 2; i++) {
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return;
    if (reduceMotion(context)) {
      _turn.value = 1;
      await WidgetsBinding.instance.endOfFrame;
      return _pageGoes();
    }
    _page?.hurry();
    final l = _layout();
    _turnSize = MediaQuery.sizeOf(context);
    _turn.duration = l.landscape ? CoverOpening.landscapeTurn : CoverOpening.portraitTurn;
    _tabsFrom = 1 - CoverOpening.tabs.inMilliseconds / _turn.duration!.inMilliseconds;
    if (await _pageTurns(l) || !mounted) return;
    if (l.landscape) _takePicture(l);
    setState(() => _set = true);
    await WidgetsBinding.instance.endOfFrame;
    await _evenFrames();
    await (_page == null ? _seen.future : _pageGoes());
    if (!mounted || _phase == CoverPhase.open) return;
    setState(() => _phase = CoverPhase.turning);
    _go();
  }

  /// On the web the browser's compositor turns the page's own cover. This one
  /// only lays the open notebook under it, and brings out the tabs. False if
  /// the page is an older one that does not know how.
  Future<bool> _pageTurns(ClosedCoverLayout l) async {
    final page = _page;
    if (page == null || !page.turns) return false;
    final back = l.landscape ? await _bytes(l) : null;
    if (!mounted) return true;
    setState(() => _set = _byPage = true);
    for (var i = 0; i < 2; i++) {
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return true;
    final began = Completer<void>();
    final can = page.turn(
      back: back,
      at: l.landscape ? l.leftPage : null,
      began: () => began.isCompleted ? null : began.complete(),
      done: () {
        _pageGone = true;
        if (!began.isCompleted) began.complete();
      },
    );
    if (!can) {
      setState(() => _byPage = false);
      return false;
    }
    await began.future.timeout(const Duration(seconds: 3));
    if (!mounted) return true;
    _phase = CoverPhase.turning;
    _tabsTimer = Timer(_turn.duration! * _tabsFrom, () {
      if (!mounted || _phase == CoverPhase.open) return;
      _turn.value = _tabsFrom;
      _go();
    });
    return true;
  }

  /// The left page for the page's cover. It moves, and then the real one is
  /// seen: it need not be as sharp as the screen.
  Future<CoverBack?> _bytes(ClosedCoverLayout l) async {
    _takePicture(l, sharp: 1.5);
    final image = _picture;
    _picture = null;
    if (image == null) return null;
    try {
      final b = await image.toByteData();
      return b == null ? null : (pixels: Uint8List.sublistView(b), width: image.width, height: image.height);
    } catch (_) {
      return null;
    } finally {
      image.dispose();
    }
  }

  /// Waits until nothing heavy is left that would hold up the turn.
  Future<void> _evenFrames() async {
    final s = SchedulerBinding.instance;
    await s.endOfFrame;
    final from = s.currentSystemFrameTimeStamp;
    var last = from;
    for (var even = 0; mounted && even < 3 && last - from < CoverOpening.settle;) {
      await s.endOfFrame;
      final now = s.currentSystemFrameTimeStamp;
      even = now - last <= CoverOpening.even ? even + 1 : 0;
      last = now;
    }
  }

  void _go() {
    var last = Duration.zero;
    _clock = createTicker((now) {
      final step = now - last;
      last = now;
      final most = step < CoverOpening.longestStep ? step : CoverOpening.longestStep;
      _turn.value += most.inMicroseconds / _turn.duration!.inMicroseconds;
    })..start();
  }

  void _takePicture(ClosedCoverLayout l, {double sharp = double.infinity}) {
    try {
      final o = _app.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      // Only that page: on the web the picture is read back from the graphics
      // card. `RenderRepaintBoundary.toImageSync` takes the whole screen.
      // ignore: invalid_use_of_protected_member
      final layer = o.layer! as OffsetLayer;
      _picture = layer.toImageSync(l.leftPage, pixelRatio: math.min(sharp, MediaQuery.devicePixelRatioOf(context)));
    } catch (_) {
      _picture = null; // The back of the cover is then plain paper.
    }
  }

  void _opened() {
    _clock?.stop();
    if (!mounted || _phase == CoverPhase.open) return;
    setState(() => _phase = CoverPhase.open);
    final p = _picture;
    _picture = null;
    if (p != null) WidgetsBinding.instance.addPostFrameCallback((_) => p.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final layout = _layout();
    final shut = _phase != CoverPhase.open;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _tellPage(layout);
      if (_set && shut && size != _turnSize) _turn.value = 1;
    });
    final open = _notebook ??= widget.open?.call(_reveal);
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (open != null)
            ExcludeSemantics(
              key: const Key('cover-app'),
              excluding: shut,
              child: AbsorbPointer(absorbing: shut, child: RepaintBoundary(key: _app, child: open)),
            ),
          if (shut && !_set) ...[
            RepaintBoundary(key: const Key('cover-closed'), child: _closed(layout)),
            if (_slip() case final slip?)
              Positioned(
                left: layout.cover.center.dx - CoverSlip.width / 2,
                top: layout.cover.bottom - layout.cover.height * 0.17,
                child: slip,
              ),
          ],
          if (shut && _set && !_byPage)
            AnimatedBuilder(
              key: const Key('cover-turning'),
              animation: _turn,
              builder: (context, _) => layout.landscape ? _over(layout) : _away(layout),
            ),
        ],
      ),
    );
  }

  Widget? _slip() {
    if (!_pageGone) return null;
    if (widget.error != null) {
      return CoverSlip(
        key: const Key('cover-slip'),
        text: "the notebook didn't open. tap to try again",
        detail: '${widget.error}',
        color: NotebookPalette.redPen,
        onTap: widget.onRetry,
      );
    }
    return _slow ? const CoverSlip(key: Key('cover-slip'), text: 'still fetching the pages…') : null;
  }

  Widget _closed(ClosedCoverLayout l) => Stack(
    fit: StackFit.expand,
    children: [
      ClosedDesk(layout: l),
      Positioned.fromRect(rect: l.cover, child: CoverFace(layout: l)),
      CoverCoils(layout: l),
    ],
  );

  // ------------------------------------------------------------- the turn

  /// Landscape: the cover turns over the spiral to the left, with the open
  /// notebook's left page on its back. The right page is the app itself,
  /// there from the start; the desk stays on the left until the leaf lies.
  Widget _over(ClosedCoverLayout l) {
    final t = Curves.easeInOutCubic.transform((_turn.value / _tabsFrom).clamp(0.0, 1.0));
    // The leaf lies. What is under it looks the same, and the left page's
    // tabs come out from there.
    if (t >= 1) return const SizedBox.shrink();
    final theta = t * math.pi;
    final lift = math.sin(theta);
    final front = theta < math.pi / 2;
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          clipper: _Side(l.cover.left, left: true),
          child: ClosedDesk(layout: l, reach: math.max(0, -math.cos(theta))),
        ),
        _cast(l.cover, lift * (front ? 1 : 0.5)),
        if (front)
          _leaf(l.cover, theta, lift, BorderRadius.all(l.corner), CoverFace(layout: l))
        else
          _leaf(
            l.leftPage,
            theta - math.pi,
            lift,
            const BorderRadius.horizontal(left: Radius.circular(7)),
            _picture == null
                ? const ColoredBox(color: NotebookPalette.paper)
                : RawImage(image: _picture, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
          ),
        // The leaf brings the open notebook's coils with it.
        Opacity(
          opacity: ((1 - t) * 12).clamp(0.0, 1.0),
          child: front ? CoverCoils(layout: l) : ClipRect(clipper: _Side(l.cover.left, left: true), child: CoverCoils(layout: l)),
        ),
      ],
    );
  }

  /// Portrait: the cover folds round the spiral and is gone behind the page.
  Widget _away(ClosedCoverLayout l) {
    final theta = Curves.easeIn.transform(_turn.value) * math.pi / 2;
    final lift = math.sin(theta);
    return Stack(
      fit: StackFit.expand,
      children: [
        _cast(l.cover, 1 - lift, fromLeft: !l.mirrored),
        _leaf(l.cover, l.mirrored ? -theta : theta, lift, BorderRadius.all(l.corner), CoverFace(layout: l)),
        ClipRect(
          clipper: _Side(l.mirrored ? l.cover.right : l.cover.left, left: l.mirrored),
          child: CoverCoils(layout: l),
        ),
      ],
    );
  }

  /// The shadow the leaf throws on the page it uncovers.
  Widget _cast(Rect r, double strength, {bool fromLeft = true}) => Positioned.fromRect(
    rect: r,
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: fromLeft ? Alignment.centerLeft : Alignment.centerRight,
          end: fromLeft ? Alignment.centerRight : Alignment.centerLeft,
          colors: [
            Color.fromRGBO(0, 0, 0, 0.32 * strength),
            Color.fromRGBO(0, 0, 0, 0.08 * strength),
            const Color(0x00000000),
          ],
          stops: const [0, 0.4, 1],
        ),
      ),
    ),
  );

  /// [face] in [r], turned by [angle] about the spine, with `PageFlip`'s
  /// perspective and shading.
  Widget _leaf(Rect r, double angle, double lift, BorderRadius corners, Widget face) {
    final onRight = angle >= 0;
    return Positioned.fromRect(
      rect: r,
      child: Transform(
        alignment: onRight ? Alignment.centerLeft : Alignment.centerRight,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.00042)
          ..rotateY(angle),
        child: ClipRRect(
          borderRadius: corners,
          child: Stack(
            fit: StackFit.expand,
            children: [
              face,
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: onRight ? Alignment.centerLeft : Alignment.centerRight,
                    end: onRight ? Alignment.centerRight : Alignment.centerLeft,
                    colors: [
                      Color.fromRGBO(0, 0, 0, 0.3 * lift),
                      Color.fromRGBO(0, 0, 0, 0.1 * lift),
                      Color.fromRGBO(255, 255, 255, 0.14 * lift),
                    ],
                    stops: const [0, 0.55, 1],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything on one side of [x].
class _Side extends CustomClipper<Rect> {
  const _Side(this.x, {required this.left});

  final double x;
  final bool left;

  @override
  Rect getClip(Size size) => left ? Rect.fromLTRB(0, 0, x, size.height) : Rect.fromLTRB(x, 0, size.width, size.height);

  @override
  bool shouldReclip(_Side old) => old.x != x || old.left != left;
}

/// Still until [from], then easing out to the end.
class _LastPart extends Curve {
  const _LastPart(this.from);

  final double Function() from;

  @override
  double transformInternal(double t) {
    final f = from();
    return t <= f ? 0 : Curves.easeOut.transform(((t - f) / (1 - f)).clamp(0.0, 1.0));
  }
}
