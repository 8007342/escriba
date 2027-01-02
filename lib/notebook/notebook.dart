import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../app/section.dart';
import '../app/view_models.dart';
import '../notebook_ui/drawn_icons.dart';
import '../notebook_ui/marker_tab.dart';
import '../notebook_ui/marks.dart';
import '../notebook_ui/raster_paint.dart';
import '../notebook_ui/ruled.dart' show RuledPage;
import '../notebook_ui/theme.dart';
import '../scribbles/sticker.dart';
import 'edge_tags.dart';
import 'page_flip.dart';
import 'paper_page.dart';
import 'paper_painter.dart';
import 'pages/pages.dart';
import 'spiral_painter.dart';
import 'tab_notes.dart';
import 'top_tabs.dart';

/// Geometry of the notebook for one screen size.
///
/// The notebook fills the screen: the desk shows only as a thin margin,
/// just wide enough for the sticky tabs (section tabs on the right edge, with
/// the run's pages below them, and on the top edge Scribbles, the settings and
/// the practice modes) and the cover around the pages. For a left hand it lies
/// the other way round: the side tabs are on the left edge and, in portrait,
/// the spiral on the right.
/// There is no fixed aspect ratio, so nothing is letterboxed; the ruling
/// ([RuleMetrics.forPage]) grows with the page.
@immutable
class NotebookLayout {
  const NotebookLayout._({
    required this.landscape,
    required this.pages,
    required this.cover,
    required this.tabProtrude,
    required this.verticalTabLabels,
    this.foldedBack,
    this.leftHanded = false,
  });

  /// Landscape: two-page spread, spiral down the middle. Portrait: the
  /// notebook folded back on itself, one page with the spiral on its left
  /// edge and the folded-under back half peeking out behind it.
  ///
  factory NotebookLayout.of(Size s, {bool leftHanded = false}) {
    final right = NotebookLayout._right(s);
    if (!leftHanded) return right;
    Rect m(Rect r) => Rect.fromLTRB(s.width - r.right, r.top, s.width - r.left, r.bottom);
    return NotebookLayout._(
      landscape: right.landscape,
      pages: [for (final p in right.pages.reversed) m(p)],
      cover: m(right.cover),
      foldedBack: right.foldedBack == null ? null : m(right.foldedBack!),
      tabProtrude: right.tabProtrude,
      verticalTabLabels: right.verticalTabLabels,
      leftHanded: true,
    );
  }

  factory NotebookLayout._right(Size s) {
    final landscape = s.width >= s.height;
    final shortest = math.min(s.width, s.height);
    // Desk margin on the edges without tabs.
    final pad = (shortest * 0.012).clamp(4.0, 12.0);
    // Room below the notebook; above it the tabs stand, a fingertip high
    // where the screen allows.
    final below = landscape ? (shortest * 0.028).clamp(14.0, 26.0) : (s.width * 0.05).clamp(18.0, 30.0);
    final above = landscape ? (shortest * 0.056).clamp(22.0, 48.0) : (s.width * 0.066).clamp(38.0, 60.0);
    if (landscape) {
      final protrude = (s.width * 0.085).clamp(60.0, 132.0);
      final coverX = (s.width * 0.01).clamp(6.0, 16.0);
      final coverY = (s.height * 0.014).clamp(6.0, 16.0);
      final top = above + coverY;
      final bottom = s.height - below - coverY * 1.25;
      final left = pad + coverX;
      final right = s.width - pad - protrude;
      final pw = (right - left) / 2;
      final l = Rect.fromLTRB(left, top, left + pw, bottom);
      final r = Rect.fromLTRB(left + pw, top, right, bottom);
      final spread = l.expandToInclude(r);
      return NotebookLayout._(
        landscape: true,
        pages: [l, r],
        cover: Rect.fromLTRB(spread.left - coverX, spread.top - coverY, spread.right + coverX, spread.bottom + coverY * 1.25),
        tabProtrude: protrude,
        verticalTabLabels: false,
      );
    }
    // A portrait page is narrow: the tabs stay slim, labels run along the edge.
    const vertical = true;
    final protrude = (s.width * 0.065).clamp(26.0, 52.0);
    // The coils wrap round the left edge of the page.
    const spiral = 18.0;
    final fold = (s.width * 0.008).clamp(3.0, 7.0);
    final top = above + fold;
    final page = Rect.fromLTRB(pad + spiral, top, s.width - pad - protrude, s.height - below - fold * 1.6);
    return NotebookLayout._(
      landscape: false,
      pages: [page],
      // The front cover is folded round behind the back: only its edge
      // shows, a little below and right of the folded-under pages.
      cover: Rect.fromLTRB(page.left + 4, page.top + fold * 0.6, page.right + fold * 1.6, page.bottom + fold * 1.6),
      foldedBack: Rect.fromLTRB(page.left + 2, page.top + fold * 0.3, page.right + fold * 0.8, page.bottom + fold * 0.8),
      tabProtrude: protrude,
      verticalTabLabels: vertical,
    );
  }

  final bool landscape;

  /// Page rectangles: [left, right] or [single].
  final List<Rect> pages;
  final Rect cover;
  final double tabProtrude;
  final bool verticalTabLabels;

  /// Portrait: the folded-under back half of the notebook (its last page),
  /// peeking out between the front page and the cover. Null in landscape.
  final Rect? foldedBack;

  bool get folded => foldedBack != null;

  /// The side tabs are on the left edge.
  final bool leftHanded;

  /// The spiral is on the right edge of the only page.
  bool get mirrored => leftHanded && !landscape;

  /// Label size of the section tabs: the longest ("Languages") must fit the
  /// part that sticks out.
  double get tabLabelSize => verticalTabLabels
      ? (tabProtrude * 0.4).clamp(15.0, 20.0)
      : math.min(tabPage.height * 0.0445 * 0.84, tabProtrude / 4.9).clamp(12.0, 28.0);

  Rect get spread => pages.length == 1 ? pages.first : pages.first.expandToInclude(pages.last);

  /// The page carrying the section tabs on its outer edge.
  Rect get tabPage => leftHanded ? pages.first : pages.last;

  /// The room above the pages for the tabs of the top edge.
  double get topRoom => pages.first.top - 3;
}

/// The open notebook: cover, pages, spiral, sticky-tab navigation and page
/// turning between sections.
class Notebook extends StatefulWidget {
  const Notebook({super.key, required this.viewModels, this.initial, this.reveal});

  final NotebookViewModels viewModels;

  /// Where it opens (null: the active card).
  final NotebookPlace? initial;

  /// While the cover opens (0 to 1): the tabs and notes slide out from under
  /// the pages, and the card counts as shown only once it has completed.
  /// Null: open from the start.
  final Animation<double>? reveal;

  @override
  State<Notebook> createState() => NotebookState();
}

/// One place in the notebook: a section, and in Practice one of the run's
/// pages ([PracticeLeaf.now] for every other section).
typedef NotebookPlace = ({Section section, PracticeLeaf leaf});

class NotebookState extends State<Notebook> with TickerProviderStateMixin {
  late Section _section = widget.initial?.section ?? Section.practice;
  late PracticeLeaf _leaf = _section == Section.practice ? widget.initial?.leaf ?? PracticeLeaf.now : PracticeLeaf.now;
  NotebookPlace? _from;
  bool _forward = true;
  /// The exercise last open, card or scribble: a settings page leads back
  /// to it.
  late PracticeLeaf _exercise = _leaf == PracticeLeaf.scribble ? PracticeLeaf.scribble : PracticeLeaf.now;

  /// The settings page last open, for the one tab they share on a phone.
  PracticeLeaf _settings = PracticeLeaf.pen;

  late final AnimationController _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..addStatusListener((s) {
      if (s != AnimationStatus.completed) return;
      setState(_landed);
      _tellCardShown();
      if (!_hello && _tabsOut.value < 1) _tabsOut.forward();
    });

  /// Whether the axolotl of the first launch is open: a page without tabs.
  bool get _hello => _leaf == PracticeLeaf.hello && _section == Section.practice;

  /// The tabs, tucked in while it is, come out once it has turned away.
  late final AnimationController _tabsOut;
  AnimationController _tabsAt() => AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: _hello ? 0 : 1,
  );

  /// Turns to the axolotl, or from it to the card.
  void _helloMoved() {
    final hello = widget.viewModels.hello!;
    if (hello.due == _hello) return;
    if (hello.due) {
      _tabsOut.value = 0;
      return goTo(Section.practice, leaf: PracticeLeaf.hello);
    }
    // What the drawing told counts from the new page on.
    _turn((section: Section.practice, leaf: PracticeLeaf.now), change: hello.applyTells);
    if (reduceMotion(context)) _tabsOut.value = 1;
  }

  /// The pages that turn away, as they looked.
  Map<PageSide, ui.Image> _leaving = const {};

  void _landed() {
    _from = null;
    for (final i in _leaving.values) {
      i.dispose();
    }
    _leaving = const {};
  }

  // One key per page so a page keeps its state when it moves between the
  // flip layers and the resting spread.
  final Map<(Section, PracticeLeaf, PageSide), GlobalKey> _keys = {};
  GlobalKey _key(NotebookPlace p, PageSide side) => _keys.putIfAbsent(
    (p.section, p.leaf, side),
    () => GlobalKey(debugLabel: '${p.section.name}-${p.leaf.name}-${side.name}'),
  );

  Section get section => _section;

  /// The practice run's page open in Practice.
  PracticeLeaf get practiceLeaf => _leaf;

  NotebookPlace get _here => (section: _section, leaf: _leaf);

  PracticeMode get _mode => widget.viewModels.practice.focus.mode;

  /// A settings page, of either kind, only covers the open exercise.
  static bool _isSettings(NotebookPlace p) => p.section == Section.settings || p.leaf.isSettings;

  @override
  void initState() {
    super.initState();
    _tabsOut = _tabsAt();
    _tellCardShown();
    widget.reveal?.addStatusListener(_revealed);
    widget.viewModels.practice.addListener(_focusMoved);
    widget.viewModels.practice.scribbles?.addListener(_focusMoved);
    widget.viewModels.hello?.addListener(_helloMoved);
    _focus = _focusNow();
  }

  @override
  void didUpdateWidget(Notebook oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.reveal, widget.reveal)) return;
    oldWidget.reveal?.removeStatusListener(_revealed);
    widget.reveal?.addStatusListener(_revealed);
    _tellCardShown();
  }

  void _revealed(AnimationStatus _) => _tellCardShown();

  /// No clock runs while the cover opens or a page turns.
  void _tellCardShown() {
    final practice = widget.viewModels.practice;
    final lies = (widget.reveal?.isCompleted ?? true) && _from == null;
    practice.setCardShown(lies && _section == Section.practice && _leaf == PracticeLeaf.now);
    widget.viewModels.hello?.shown.value = lies && _hello;
    final covered = _isSettings(_here);
    practice.scribbles?.setShown(
      open: lies && !covered,
      here: covered ? _exercise == PracticeLeaf.scribble : _section == Section.practice && _leaf == PracticeLeaf.scribble,
    );
  }

  /// The page now lying on [side], as a picture (null: not painted yet).
  ui.Image? pictureOf(PageSide side, double dpr) {
    final page = _key(_here, side).currentContext?.findRenderObject();
    if (page is! RenderRepaintBoundary || !page.attached || kDebugMode && page.debugNeedsPaint) return null;
    return page.toImageSync(pixelRatio: dpr);
  }

  /// [child] moved by [hidden] while [Notebook.reveal] is at 0.
  Widget _slideOut(Offset hidden, Widget child) {
    final reveal = widget.reveal ?? kAlwaysCompleteAnimation;
    if (widget.reveal == null && widget.viewModels.hello == null) return child;
    return AnimatedBuilder(
      animation: Listenable.merge([reveal, _tabsOut]),
      builder: (context, child) =>
          Transform.translate(offset: hidden * (1 - math.min(reveal.value, Curves.easeOutCubic.transform(_tabsOut.value))), child: child),
      child: child,
    );
  }

  /// What the tabs show: the mode in force, the modes that have nothing to
  /// give yet, whether there are modes, which hand writes, and whether there
  /// are scribbles.
  late (PracticeMode, Set<PracticeMode>, bool, bool, bool) _focus;

  (PracticeMode, Set<PracticeMode>, bool, bool, bool) _focusNow() {
    final p = widget.viewModels.practice, f = p.focus;
    return (f.mode, f.closed.keys.toSet(), f.offersModes, _leftHanded, p.scribbles?.offered ?? false);
  }

  void _focusMoved() {
    final f = _focusNow(), was = _focus;
    if (f.$1 == was.$1 && f.$3 == was.$3 && f.$4 == was.$4 && f.$5 == was.$5 && f.$2.length == was.$2.length && f.$2.containsAll(was.$2)) {
      return;
    }
    // The hand may change while the page builds.
    setState(() => _focus = f);
  }

  bool _isOpen(TopTab t) =>
      _section == Section.practice && (t.mode == null ? t.leaf == _leaf : _leaf == PracticeLeaf.now && t.mode == _focus.$1);

  void _onTopTab(TopTab t) {
    if (t.isScribbles) return _toScribbles();
    if (_isOpen(t)) return;
    final mode = t.mode;
    if (mode == null) return openPracticeLeaf(t.leaf!);
    // Nothing to give yet: the run's first page says what it waits for.
    if (_focus.$2.contains(mode)) return openPracticeLeaf(PracticeLeaf.start);
    final changed = mode != _focus.$1;
    _turn((section: Section.practice, leaf: PracticeLeaf.now), mode: mode);
    if (changed) {
      SemanticsService.sendAnnouncement(View.of(context), modeAnnouncement(mode), Directionality.of(context));
    }
  }

  /// To the scribble that a settings page only covers, or to another one.
  void _toScribbles() {
    final c = widget.viewModels.practice.scribbles;
    if (c == null) return;
    c.s.speechScheduler.unlockFromGesture();
    if (_section == Section.practice && _leaf == PracticeLeaf.scribble) {
      if (c.missing) c.load();
      return;
    }
    final kept = _isSettings(_here) && _exercise == PracticeLeaf.scribble && c.sentence != null;
    _turn((section: Section.practice, leaf: PracticeLeaf.scribble), change: kept ? null : c.next);
  }

  /// Back from a settings page to the card or the scribble.
  void backToExercise() => openPracticeLeaf(_exercise);

  /// Turns to [to] with a page flip (instant when reduce-motion is on). In
  /// Practice, [leaf] picks the run's page (default: the active card).
  /// Without [flip] it is there at once (the caller turned the pages).
  void goTo(Section to, {PracticeLeaf leaf = PracticeLeaf.now, bool flip = true}) =>
      _turn((section: to, leaf: to == Section.practice ? leaf : PracticeLeaf.now), flip: flip);

  /// One page turn to [target], and to [mode] of the card. [change] is what
  /// else is new there: it runs once the old page has been pictured.
  void _turn(NotebookPlace target, {PracticeMode? mode, VoidCallback? change, bool flip = true}) {
    final practice = widget.viewModels.practice;
    final from = _here, was = _mode;
    if (target == from && (mode == null || mode == was)) return;
    final still = !flip || reduceMotion(context);
    final pictures = still ? const <PageSide, ui.Image>{} : _picturePages();
    _flip.stop();
    final forward = placeInBook(target, mode ?? was) > placeInBook(from, was);
    setState(() {
      _landed();
      _section = target.section;
      _leaf = target.leaf;
      if (_section == Section.practice) {
        if (_leaf == PracticeLeaf.now || _leaf == PracticeLeaf.scribble) _exercise = _leaf;
        if (_leaf.isSettings) _settings = _leaf;
      }
      if (still) return;
      _from = from;
      _leaving = pictures;
      _forward = forward;
    });
    // Away from the card, an automatic check waits for the learner; and what
    // comes waits until its page lies.
    _tellCardShown();
    if (mode != null) practice.setMode(mode);
    change?.call();
    if (_section == Section.practice) practice.noteLeaf(_leaf);
    if (!still) _flip.forward(from: 0);
  }

  Map<PageSide, ui.Image> _picturePages() {
    final dpr = math.min(2.0, MediaQuery.devicePixelRatioOf(context));
    return {for (final side in PageSide.values) side: ?pictureOf(side, dpr)};
  }

  /// Turns to one of the practice run's pages.
  void openPracticeLeaf(PracticeLeaf leaf, {bool flip = true}) => goTo(Section.practice, leaf: leaf, flip: flip);

  @override
  void dispose() {
    widget.viewModels.practice.removeListener(_focusMoved);
    widget.viewModels.practice.scribbles?.removeListener(_focusMoved);
    widget.reveal?.removeStatusListener(_revealed);
    widget.viewModels.hello?.removeListener(_helloMoved);
    _tabsOut.dispose();
    widget.viewModels.practice
      ..setCardShown(false)
      ..scribbles?.setShown(open: false, here: true);
    _flip.dispose();
    _landed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final layout = NotebookLayout.of(c.biggest, leftHanded: _leftHanded);
        _oneSettingsTab = settingsShareOneTab(layout);
        return SizedBox.fromSize(
          size: c.biggest,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: CoverPainter(
                      cover: layout.cover,
                      pages: layout.pages,
                      stackRight: !layout.folded,
                      stackLeft: layout.landscape,
                      foldedBack: layout.foldedBack,
                    ),
                  ),
                ),
              ),
              if (!_hello) ..._edgeTabs(layout),
              if (!_hello) ..._sectionTabs(layout, under: true),
              ..._pages(layout),
              if (!_hello) ..._touches(layout, c.biggest),
              if (!_hello) ...scribblesOver(layout, this),
              // Its notes wait until the axolotl is drawn.
              if (!_hello) Positioned.fill(
                child: TabNotes(
                  practice: widget.viewModels.practice,
                  page: layout.pages.first,
                  open: _here.section == Section.practice ? _leaf : null,
                  lies: _from == null && (widget.reveal?.isCompleted ?? true),
                  tabs: {
                    for (final t in _topTabs(layout))
                      if (t.icon != null)
                        for (final l in settingsShareOneTab(layout) ? PracticeLeaf.settings : [t.leaf!]) l: t.left + t.width / 2,
                  },
                  onOpen: openPracticeLeaf,
                ),
              ),
              if (_from == null && !_hello) ..._sectionTabs(layout, under: false),
              _spiral(layout),
              ..._dogEars(layout),
            ],
          ),
        );
      },
    );
  }

  bool get _leftHanded => widget.viewModels.practice.quickSettings.pen.leftHanded;

  // ------------------------------------------------------------------ pages

  /// The pages of the settings are chosen on the page itself.
  bool _oneSettingsTab = false;

  Widget _page(NotebookPlace p, PageSide side) {
    final s = p.section;
    final number = side == PageSide.single ? s.index + 1 : s.index * 2 + (side == PageSide.left ? 1 : 2);
    return RepaintBoundary(
      key: _key(p, side),
      child: PaperPage(
        side: side,
        number: number,
        mirrored: side == PageSide.single && _leftHanded,
        child: SectionPage(
          section: s,
          side: side,
          viewModels: widget.viewModels,
          practiceLeaf: p.leaf,
          onPracticeLeaf: (leaf) => openPracticeLeaf(leaf),
          onBack: backToExercise,
          onSection: (s) => goTo(s),
          settingsTabs: side != PageSide.right && _oneSettingsTab
              ? PracticeLeaf.settings
              : const [],
        ),
      ),
    );
  }

  /// The page that turns away: its picture, or a blank leaf when it had not
  /// been painted.
  Widget _old(NotebookPlace from, PageSide side) {
    final picture = _leaving[side];
    if (picture != null) return RawImage(image: picture, fit: BoxFit.fill);
    return from == _here
        ? PaperPage(side: side, number: 0, mirrored: side == PageSide.single && _leftHanded, child: const RuledPage(children: []))
        : _page(from, side);
  }

  Widget _at(Rect r, Widget child, {Key? key}) => Positioned.fromRect(key: key, rect: r, child: child);

  List<Widget> _pages(NotebookLayout layout) {
    final from = _from;
    if (layout.landscape) {
      final l = layout.pages[0], r = layout.pages[1];
      if (from == null) {
        return [
          _at(l, _page(_here, PageSide.left), key: const Key('page-left')),
          _at(r, _page(_here, PageSide.right), key: const Key('page-right')),
        ];
      }
      // Forward: the right page turns over to the left, showing the new
      // left page on its back. Backward: the mirror image.
      final f = _forward;
      return [
        _at(l, f ? _old(from, PageSide.left) : _page(_here, PageSide.left), key: const Key('page-left')),
        _at(r, f ? _page(_here, PageSide.right) : _old(from, PageSide.right), key: const Key('page-right')),
        Positioned.fill(
          child: PageFlip(
            key: const Key('page-flip-leaf'),
            animation: _flip,
            leftRect: l,
            rightRect: r,
            forward: f,
            front: _old(from, f ? PageSide.right : PageSide.left),
            back: _page(_here, f ? PageSide.left : PageSide.right),
          ),
        ),
        ..._noInk(layout),
      ];
    }
    final p = layout.pages[0];
    if (from == null) return [_at(p, _page(_here, PageSide.single), key: const Key('page-single'))];
    // Portrait: the page lifts off over the spiral or a page comes back over
    // it; the other page waits underneath. A later page comes from the right,
    // whichever side the spiral is on.
    final lifts = _forward != layout.mirrored;
    return [
      _at(p, lifts ? _page(_here, PageSide.single) : _old(from, PageSide.single), key: const Key('page-single')),
      Positioned.fill(
        child: PageFlip.single(
          key: const Key('page-flip-leaf'),
          animation: _flip,
          pageRect: p,
          forward: lifts,
          mirrored: layout.mirrored,
          front: lifts ? _old(from, PageSide.single) : _page(_here, PageSide.single),
        ),
      ),
      ..._noInk(layout),
    ];
  }

  /// A page takes no pen while it turns.
  List<Widget> _noInk(NotebookLayout layout) => [
    for (final p in layout.pages) _at(p, const AbsorbPointer(child: SizedBox.expand())),
  ];

  // ------------------------------------------------------------------- tabs

  /// Section tabs on the outer edge. Painted under the page (the page hides
  /// the tucked part), plus a faint tint of each tab through the paper.
  List<Widget> _sectionTabs(NotebookLayout layout, {required bool under}) {
    final page = layout.tabPage;
    final n = Section.values.length;
    // The upper part of the edge; the run's tags have the lower.
    final slot = page.height * 0.57 / math.max(n, 5);
    final h = slot * 0.78;
    final top0 = page.top + page.height * 0.05;
    const underlap = 18.0;
    final atLeft = layout.leftHanded;
    final edge = atLeft ? page.left : page.right;
    // Its box, [out] past the edge and [into] the page.
    Positioned at(double out, double into, double top, double height, Widget child) => Positioned.fromRect(
      rect: Rect.fromLTWH(atLeft ? edge - out : edge - into, top, out + into, height),
      child: child,
    );
    final out = <Widget>[];
    for (final s in Section.values) {
      final active = s == _section && !(_section == Section.practice && (_leaf.isSettings || _leaf == PracticeLeaf.scribble));
      final y = top0 + s.index * slot + (slot - h) / 2;
      final protrude = layout.tabProtrude * (active ? 1 : 0.84);
      out.add(
        under
            ? at(
                protrude,
                underlap,
                y,
                h,
                _slideOut(
                  Offset(atLeft ? protrude : -protrude, 0),
                  MarkerTab(
                    key: Key('tab-${s.name}'),
                    color: s.color,
                    label: s.label,
                    edge: atLeft ? TabEdge.left : TabEdge.right,
                    active: active,
                    verticalLabel: layout.verticalTabLabels,
                    underlap: underlap,
                    labelSize: layout.tabLabelSize,
                    seed: s.name,
                    onTap: () => goTo(s),
                  ),
                ),
              )
            : at(0, underlap, y + 1, h - 2, MarkerTabShadow(color: s.color)),
      );
    }
    return out;
  }

  List<TopTab> _topTabs(NotebookLayout layout) => topTabs(
    layout,
    scribbles: _focus.$5,
    modes: _focus.$3 ? PracticeMode.values : const [],
    closed: _focus.$2,
    shared: _settings,
  );

  /// The tabs on the top edge ([topTabs]) and the run's tags below the
  /// section tabs: "start", "so far" and "now" (the active card). The open
  /// one sticks out further. The bottom edge is bare: the palm rests there.
  List<Widget> _edgeTabs(NotebookLayout layout) {
    final room = layout.topRoom;
    return [
      for (final t in _topTabs(layout))
        Positioned.fromRect(
          rect: t.rect(room, active: _isOpen(t)),
          child: _slideOut(
            Offset(0, room),
            t.isScribbles
                ? IgnorePointer(child: RasterizedPaint(painter: ScribblesLabelPainter(open: _isOpen(t), under: TopTab.under)))
                : MarkerTab(
                    color: t.color,
                    label: t.label ?? '',
                    drawing: t.icon == null ? null : _drawing(t, layout),
                    edge: TabEdge.top,
                    active: _isOpen(t),
                    faint: _focus.$2.contains(t.mode),
                    underlap: TopTab.under,
                    labelSize: (room * 0.42).clamp(12.0, t.width * 0.36),
                    seed: t.id,
                  ),
          ),
        ),
      for (final t in edgeTags(layout)) _edgeTag(t, active: _section == Section.practice && t.leaf == _leaf),
    ];
  }

  /// A settings tab: its drawing and its name; the one tab of a phone stands
  /// for all of them.
  Widget _drawing(TopTab t, NotebookLayout layout) {
    final room = layout.topRoom;
    if (settingsShareOneTab(layout)) return DrawnIconView(DrawnIcon.sliders, size: math.min(t.width * 0.66, room * 0.6));
    if (!t.named(room)) return DrawnIconView(t.icon!, size: math.min(t.width * 0.72, room * 0.66));
    final word = (room * 0.33).clamp(14.0, 20.0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DrawnIconView(t.icon!, size: room * 0.9 - 4 - word),
        Text(
          t.leaf!.short,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(fontFamily: NotebookFonts.title, fontWeight: FontWeight.w700, fontSize: word, height: 0.9, color: NotebookPalette.ink),
        ),
      ],
    );
  }

  Widget _edgeTag(EdgeTag t, {required bool active}) => Positioned.fromRect(
    rect: t.rect(active: active),
    child: _slideOut(
      Offset(t.atLeft ? t.out(active: active) : -t.out(active: active), 0),
      MarkerTab(
        color: t.leaf.color,
        label: t.leaf.label,
        edge: t.atLeft ? TabEdge.left : TabEdge.right,
        active: active,
        underlap: EdgeTag.under,
        verticalLabel: t.vertical,
        labelSize: t.labelSize,
        seed: t.leaf.tabId,
      ),
    ),
  );

  /// Tabs are slim, fingers are not: each has a touch area above the pages
  /// that reaches into the page's margin where the part outside is short.
  List<Widget> _touches(NotebookLayout layout, Size screen) {
    final room = layout.topRoom;
    Widget touch(Rect r, String id, String spoken, bool active, VoidCallback onTap) => Positioned.fromRect(
      rect: r,
      child: Semantics(
        key: Key(id),
        identifier: id,
        button: true,
        selected: active,
        label: spoken,
        onTap: onTap,
        child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, excludeFromSemantics: true),
      ),
    );
    final page = layout.tabPage, atLeft = layout.leftHanded;
    final more = 44 - layout.tabProtrude * 0.84;
    return [
      for (final t in _topTabs(layout))
        touch(t.touch(room, landscape: layout.landscape), t.id, t.spoken, _isOpen(t), () => _onTopTab(t)),
      for (final t in edgeTags(layout))
        touch(t.touch(screen), t.leaf.tabId, t.leaf.spoken, _section == Section.practice && t.leaf == _leaf, () => openPracticeLeaf(t.leaf)),
      // The rest of a fingertip for a slim section tab.
      if (more > 0)
        for (final s in Section.values)
          Positioned.fromRect(
            rect: Rect.fromLTWH(atLeft ? page.left : page.right - more, page.top + page.height * (0.05 + 0.114 * (s.index + 0.11)), more, page.height * 0.089),
            child: GestureDetector(onTap: () => goTo(s), behavior: HitTestBehavior.opaque, excludeFromSemantics: true),
          ),
    ];
  }

  // ----------------------------------------------------------------- spiral

  Widget _spiral(NotebookLayout layout) {
    if (layout.landscape) {
      final spine = layout.pages[0].right;
      final r = Rect.fromLTRB(spine - 26, layout.spread.top, spine + 26, layout.spread.bottom);
      return Positioned.fromRect(
        key: const Key('spiral'),
        rect: r,
        child: const IgnorePointer(
          child: RasterizedPaint(painter: SpiralPainter(mode: SpiralMode.center)),
        ),
      );
    }
    final p = layout.pages[0];
    const over = 18.0;
    return Positioned.fromRect(
      key: const Key('spiral'),
      rect: layout.mirrored
          ? Rect.fromLTRB(p.right - 30, p.top, p.right + over, p.bottom)
          : Rect.fromLTRB(p.left - over, p.top, p.left + 30, p.bottom),
      child: IgnorePointer(
        child: Transform.flip(
          flipX: layout.mirrored,
          child: const RasterizedPaint(
            painter: SpiralPainter(mode: SpiralMode.left, paperEdgeX: over, holeInset: 11),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- dog-ears

  List<Widget> _dogEars(NotebookLayout layout) {
    // No corner to turn while a card is written (the palm lies on it), nor on
    // a settings page, which leads back.
    if (_from != null || _section == Section.practice && !PracticeLeaf.tagged.sublist(0, 2).contains(_leaf)) return const [];
    final i = _section.index;
    final prev = i > 0 ? Section.values[i - 1] : null;
    final next = i < Section.values.length - 1 ? Section.values[i + 1] : null;
    final s = (layout.tabPage.height * 0.04).clamp(30.0, 48.0);
    final out = <Widget>[];
    if (next != null) {
      final p = layout.pages.last;
      out.add(
        Positioned(
          left: p.right - s * 1.4,
          top: p.bottom - s * 1.4,
          child: DogEar(
            key: const Key('dogear-next'),
            corner: DogEarCorner.bottomRight,
            size: s,
            onTap: () => goTo(next),
          ),
        ),
      );
    }
    if (prev != null) {
      final p = layout.pages.first;
      out.add(
        Positioned(
          left: p.left,
          top: p.bottom - s * 1.4,
          child: DogEar(
            key: const Key('dogear-prev'),
            corner: DogEarCorner.bottomLeft,
            size: s,
            onTap: () => goTo(prev),
          ),
        ),
      );
    }
    return out;
  }
}

/// What is said when a mode is chosen.
String modeAnnouncement(PracticeMode mode) => switch (mode) {
  PracticeMode.mix => 'everything',
  PracticeMode.letters => 'letters only',
  PracticeMode.words => 'words only',
  PracticeMode.review => 'quick review',
};
