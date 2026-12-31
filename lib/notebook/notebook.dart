import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import '../app/section.dart';
import '../app/view_models.dart';
import '../notebook_ui/fountain_pen.dart';
import '../notebook_ui/marker_tab.dart';
import '../notebook_ui/marks.dart';
import '../notebook_ui/raster_paint.dart';
import '../notebook_ui/theme.dart';
import '../scribbles/sticker.dart';
import 'edge_tags.dart';
import 'page_flip.dart';
import 'paper_page.dart';
import 'paper_painter.dart';
import 'pages/pages.dart';
import 'pages/quick_settings_sheet.dart';
import 'spiral_painter.dart';

/// Geometry of the notebook for one screen size.
///
/// The notebook fills the screen: the desk shows only as a thin margin,
/// just wide enough for the sticky tabs (section tabs on the right edge, with
/// the run's pages below them in Practice, and the practice modes on the top
/// edge) and the cover around the pages.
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
  });

  /// Landscape: two-page spread, spiral down the middle. Portrait: the
  /// notebook folded back on itself, one page with the spiral on its left
  /// edge and the folded-under back half peeking out behind it.
  ///
  /// [leftHanded], landscape: the run's tags are on the left edge, which
  /// keeps a strip free for them.
  factory NotebookLayout.of(Size s, {bool leftHanded = false}) {
    final landscape = s.width >= s.height;
    final shortest = math.min(s.width, s.height);
    // Desk margin on the edges without tabs.
    final pad = (shortest * 0.012).clamp(4.0, 12.0);
    // Room for the bookmarks sticking out of the top edge (and as much below):
    // in Practice they carry handwritten labels and are tapped, so they get
    // a fingertip's height where the screen allows.
    final edgeTab = landscape ? (shortest * 0.028).clamp(14.0, 26.0) : (s.width * 0.05).clamp(18.0, 30.0);
    if (landscape) {
      final protrude = (s.width * 0.085).clamp(60.0, 132.0);
      final coverX = (s.width * 0.01).clamp(6.0, 16.0);
      final coverY = (s.height * 0.014).clamp(6.0, 16.0);
      final top = edgeTab + coverY;
      final bottom = s.height - edgeTab - coverY * 1.25;
      final left = pad + coverX + (leftHanded ? protrude * EdgeTag.activeOut + 4 : 0);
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
    final top = edgeTab + fold;
    final page = Rect.fromLTRB(pad + spiral, top, s.width - pad - protrude, s.height - edgeTab - fold * 1.6);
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

  /// Gap between, and width of, the labelled notes on a page [width] wide.
  static double noteGap(double width) => width < 480 ? 8.0 : 12.0;
  static double noteWidth(double width) => math.min((width - 16 - 4 * noteGap(width)) / 5, 84.0);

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

  /// Label size of the section tabs: the longest ("Languages") must fit the
  /// part that sticks out.
  double get tabLabelSize => verticalTabLabels
      ? (tabProtrude * 0.4).clamp(15.0, 20.0)
      : math.min(tabPage.height * 0.0445 * 0.84, tabProtrude / 4.9).clamp(12.0, 28.0);

  Rect get spread => pages.length == 1 ? pages.first : pages.first.expandToInclude(pages.last);

  /// The page carrying the section tabs on its right edge.
  Rect get tabPage => pages.last;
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
  bool _quickOpen = false;

  late final AnimationController _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) setState(() => _from = null);
    });

  late final AnimationController _quickAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  bool get quickSettingsOpen => _quickOpen;

  /// Opens or closes the half-unrolled Quick Settings sheet over the notepad.
  void toggleQuickSettings([bool? open]) {
    final next = open ?? !_quickOpen;
    if (next == _quickOpen) return;
    setState(() => _quickOpen = next);
    if (reduceMotion(context)) {
      _quickAnim.value = next ? 1 : 0;
    } else if (next) {
      _quickAnim.forward();
    } else {
      _quickAnim.reverse();
    }
    _tellCardShown();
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

  /// Page order: sections in tab order; in Practice the run's first page,
  /// its overview, then the active card.
  static int _ordinal(NotebookPlace p) => p.section.index * PracticeLeaf.values.length + p.leaf.index;

  @override
  void initState() {
    super.initState();
    _tellCardShown();
    widget.reveal?.addStatusListener(_revealed);
    widget.viewModels.practice.addListener(_focusMoved);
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

  void _tellCardShown() {
    final practice = widget.viewModels.practice;
    final open = (widget.reveal?.isCompleted ?? true) && !_quickOpen;
    practice.setCardShown(open && _section == Section.practice && _leaf == PracticeLeaf.now);
    practice.scribbles?.setShown(open: open, here: _section == Section.practice && _leaf == PracticeLeaf.scribble);
  }

  /// The page now lying on [side], as a picture (null: not painted yet).
  ui.Image? pictureOf(PageSide side, double dpr) {
    final page = _key(_here, side).currentContext?.findRenderObject();
    if (page is! RenderRepaintBoundary || !page.attached || kDebugMode && page.debugNeedsPaint) return null;
    return page.toImageSync(pixelRatio: dpr);
  }

  /// [child] moved by [hidden] while [Notebook.reveal] is at 0.
  Widget _slideOut(Offset hidden, Widget child) {
    final reveal = widget.reveal;
    if (reveal == null) return child;
    return AnimatedBuilder(
      animation: reveal,
      builder: (context, child) => Transform.translate(offset: hidden * (1 - reveal.value), child: child),
      child: child,
    );
  }

  /// What the notes on the top edge show: the mode in force, and the modes
  /// that have nothing to give yet; and which hand writes, for the tags.
  late (PracticeMode, Set<PracticeMode>, bool, bool) _focus;

  (PracticeMode, Set<PracticeMode>, bool, bool) _focusNow() {
    final f = widget.viewModels.practice.focus;
    return (f.mode, f.closed.keys.toSet(), f.offersModes, _leftHanded);
  }

  void _focusMoved() {
    final f = _focusNow();
    if (f.$1 == _focus.$1 && f.$3 == _focus.$3 && f.$4 == _focus.$4 && f.$2.length == _focus.$2.length && f.$2.containsAll(_focus.$2)) return;
    setState(() => _focus = f);
  }

  /// A mode note: practise it at once. One with nothing to give yet opens
  /// the quick settings, which say why.
  void _onMode(PracticeMode mode) {
    if (_focus.$2.contains(mode)) return toggleQuickSettings(true);
    final changed = mode != _focus.$1;
    widget.viewModels.practice.setMode(mode);
    if (_quickOpen) toggleQuickSettings(false);
    if (_leaf != PracticeLeaf.now) goTo(Section.practice);
    if (changed) {
      SemanticsService.sendAnnouncement(View.of(context), modeAnnouncement(mode), Directionality.of(context));
    }
  }

  /// Turns to [to] with a page flip (instant when reduce-motion is on). In
  /// Practice, [leaf] picks the run's page (default: the active card).
  /// Without [flip] it is there at once (the caller turned the pages).
  void goTo(Section to, {PracticeLeaf leaf = PracticeLeaf.now, bool flip = true}) {
    final target = (section: to, leaf: to == Section.practice ? leaf : PracticeLeaf.now);
    if (target == _here && _from == null) return;
    if (_flip.isAnimating) {
      _flip.stop();
      _from = null;
    }
    final from = _here;
    setState(() {
      _section = target.section;
      _leaf = target.leaf;
      if (!flip || reduceMotion(context) || from == target) {
        _from = null;
      } else {
        _from = from;
        _forward = _ordinal(target) > _ordinal(from);
        _flip.forward(from: 0);
      }
    });
    if (_quickOpen) {
      _quickOpen = false;
      _quickAnim.value = 0;
    }
    if (_section == Section.practice) widget.viewModels.practice.noteLeaf(_leaf);
    // Away from the card, an automatic check waits for the learner.
    _tellCardShown();
  }

  /// Turns to one of the practice run's pages.
  void openPracticeLeaf(PracticeLeaf leaf, {bool flip = true}) => goTo(Section.practice, leaf: leaf, flip: flip);

  @override
  void dispose() {
    widget.viewModels.practice.removeListener(_focusMoved);
    widget.reveal?.removeStatusListener(_revealed);
    widget.viewModels.practice
      ..setCardShown(false)
      ..scribbles?.setShown(open: false, here: true);
    _flip.dispose();
    _quickAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final layout = NotebookLayout.of(c.biggest, leftHanded: _leftHanded);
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
              ..._edgeTabs(layout, c.biggest),
              ..._sectionTabs(layout, under: true),
              ..._pages(layout),
              ..._edgeTabTouch(layout, c.biggest),
              ...scribbleSticker(layout, this),
              if (_section == Section.practice) _quickSettingsOverlay(layout),
              if (_from == null) ..._sectionTabs(layout, under: false),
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

  Widget _page(NotebookPlace p, PageSide side) {
    final s = p.section;
    final number = side == PageSide.single ? s.index + 1 : s.index * 2 + (side == PageSide.left ? 1 : 2);
    return RepaintBoundary(
      key: _key(p, side),
      child: PaperPage(
        side: side,
        number: number,
        child: underSticker(
          this,
          on: s == Section.practice && side != PageSide.right,
          child: SectionPage(
            section: s,
            side: side,
            viewModels: widget.viewModels,
            practiceLeaf: p.leaf,
            onPracticeLeaf: (leaf) => openPracticeLeaf(leaf),
            onSection: (s) => goTo(s),
          ),
        ),
      ),
    );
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
        _at(l, _page(f ? from : _here, PageSide.left), key: const Key('page-left')),
        _at(r, _page(f ? _here : from, PageSide.right), key: const Key('page-right')),
        Positioned.fill(
          child: PageFlip(
            key: const Key('page-flip-leaf'),
            animation: _flip,
            leftRect: l,
            rightRect: r,
            forward: f,
            front: _page(from, f ? PageSide.right : PageSide.left),
            back: _page(_here, f ? PageSide.left : PageSide.right),
          ),
        ),
      ];
    }
    final p = layout.pages[0];
    if (from == null) return [_at(p, _page(_here, PageSide.single), key: const Key('page-single'))];
    // Portrait: the page lifts off over the spiral (forward) or a page comes
    // back over it (backward); the other page waits underneath.
    return [
      _at(p, _page(_forward ? _here : from, PageSide.single), key: const Key('page-single')),
      Positioned.fill(
        child: PageFlip.single(
          key: const Key('page-flip-leaf'),
          animation: _flip,
          pageRect: p,
          forward: _forward,
          front: _page(_forward ? from : _here, PageSide.single),
        ),
      ),
    ];
  }

  // ------------------------------------------------------------------- tabs

  /// Section tabs on the right edge. Painted under the page (the page hides
  /// the tucked part), plus a faint tint of each tab through the paper.
  List<Widget> _sectionTabs(NotebookLayout layout, {required bool under}) {
    final page = layout.tabPage;
    final n = Section.values.length;
    // The upper part of the edge; the run's tags have the lower.
    final slot = page.height * 0.57 / math.max(n, 5);
    final h = slot * 0.78;
    final top0 = page.top + page.height * 0.05;
    const underlap = 18.0;
    final out = <Widget>[];
    for (final s in Section.values) {
      final active = s == _section;
      final y = top0 + s.index * slot + (slot - h) / 2;
      final protrude = layout.tabProtrude * (active ? 1 : 0.84);
      if (under) {
        out.add(
          Positioned(
            left: page.right - underlap,
            top: y,
            width: protrude + underlap,
            height: h,
            child: _slideOut(
              Offset(-protrude, 0),
              MarkerTab(
                key: Key('tab-${s.name}'),
                color: s.color,
                label: s.label,
                edge: TabEdge.right,
                active: active,
                verticalLabel: layout.verticalTabLabels,
                underlap: underlap,
                labelSize: layout.tabLabelSize,
                seed: s.name,
                onTap: () => goTo(s),
              ),
            ),
          ),
        );
      } else {
        out.add(
          Positioned(
            left: page.right - underlap,
            top: y + 1,
            width: underlap,
            height: h - 2,
            child: MarkerTabShadow(color: s.color),
          ),
        );
      }
    }
    return out;
  }

  /// The bookmarks on the top edge and the tags below the section tabs.
  /// Outside Practice they are unlabelled decoration (like the markers in a
  /// well-used notebook). In Practice the top edge has "quick" and the
  /// practice modes, and the tags are the run's pages: "start", "so far",
  /// "now" (the active card) and "calligraphy". The one in force sticks out
  /// further. The bottom edge is bare: the palm rests there.
  List<Widget> _edgeTabs(NotebookLayout layout, Size screen) {
    final top = layout.pages.last;
    final w = math.min(top.width * 0.1, 46.0);
    // They stick out into the desk margin, stopping just short of the
    // screen edge.
    final stick = _stick(layout, screen);
    const under = 10.0;
    final tags = edgeTags(layout, leftHanded: _leftHanded);
    Widget tab(Rect r, Color c, String seed) => Positioned.fromRect(
      rect: r,
      child: _slideOut(Offset(0, stick), MarkerTab(color: c, edge: TabEdge.top, seed: seed)),
    );
    if (_section != Section.practice) {
      return [
        tab(Rect.fromLTWH(top.right - top.width * 0.42, top.top - stick, w, stick + under), NotebookPalette.lime, 't1'),
        tab(
          Rect.fromLTWH(top.right - top.width * 0.26, top.top - stick * 0.8, w, stick * 0.8 + under),
          NotebookPalette.pink,
          't2',
        ),
        for (final (i, color) in const [(0, NotebookPalette.lime), (2, NotebookPalette.blue)])
          _edgeTag(tags[i], color: color, seed: 'e$i'),
      ];
    }
    final labelSize = math.max(10.0, stick * 0.62);
    return [
      for (final n in _notes(layout, screen))
        Positioned.fromRect(
          rect: n.rect(stick * (n.active ? 1 : 0.82), under),
          child: _slideOut(
            Offset(0, stick),
            MarkerTab(
              color: n.color,
              label: n.label,
              edge: TabEdge.top,
              active: n.active,
              faint: n.faint,
              underlap: under,
              labelSize: labelSize,
              seed: n.id,
            ),
          ),
        ),
      for (final t in tags)
        _edgeTag(t, color: t.leaf.color, seed: t.leaf.tabId, active: t.leaf == _leaf, label: t.leaf.label, drawing: t.leaf == PracticeLeaf.pen ? const FountainPen() : null),
    ];
  }

  Widget _edgeTag(EdgeTag t, {required Color color, required String seed, bool active = false, String? label, Widget? drawing}) =>
      Positioned.fromRect(
        rect: t.rect(active: active),
        child: _slideOut(
          Offset(t.atLeft ? t.out(active: active) : -t.out(active: active), 0),
          MarkerTab(
            color: color,
            label: label,
            drawing: drawing,
            edge: t.atLeft ? TabEdge.left : TabEdge.right,
            active: active,
            underlap: EdgeTag.under,
            verticalLabel: t.vertical,
            labelSize: t.labelSize,
            seed: seed,
          ),
        ),
      );

  static double _stick(NotebookLayout layout, Size screen) =>
      math.max(8.0, math.min(layout.spread.top, screen.height - layout.spread.bottom) - 3);

  /// The labelled notes of Practice on the top edge, left to right.
  List<_Note> _notes(NotebookLayout layout, Size screen) {
    final top = layout.pages.last;
    final gap = NotebookLayout.noteGap(top.width);
    final w = NotebookLayout.noteWidth(top.width);
    final modes = _focus.$3 ? PracticeMode.values : const <PracticeMode>[];
    final right = top.right - 8;
    double topX(int i) => right - (modes.length + 1 - i) * w - (modes.length - i) * gap;
    return [
      _Note(
        id: 'practice-quick',
        label: 'quick',
        spoken: 'quick settings',
        color: NotebookPalette.purple,
        left: topX(0),
        width: w,
        edge: top.top,
        active: _quickOpen,
        onTap: toggleQuickSettings,
      ),
      for (final (i, m) in modes.indexed)
        _Note(
          id: 'practice-mode-${m.name}',
          label: m.name,
          spoken: switch (m) {
            PracticeMode.mix => 'practise everything',
            PracticeMode.letters => 'practise letters only',
            PracticeMode.words => _focus.$2.contains(m) ? 'words, they open after three letters' : 'practise words only',
            PracticeMode.review => _focus.$2.contains(m) ? 'review, nothing learned yet' : 'quick review, ten cards',
          },
          color: switch (m) {
            PracticeMode.mix => NotebookPalette.blue,
            PracticeMode.letters => NotebookPalette.yellow,
            PracticeMode.words => NotebookPalette.lime,
            PracticeMode.review => NotebookPalette.pink,
          },
          left: topX(i + 1),
          width: w,
          edge: top.top,
          active: m == _focus.$1,
          faint: _focus.$2.contains(m),
          onTap: () => _onMode(m),
        ),
    ];
  }

  /// The notes are slim, fingers are not: each has a touch area that reaches
  /// into the page's margin, above the pages and below the quick settings.
  List<Widget> _edgeTabTouch(NotebookLayout layout, Size screen) {
    if (_section != Section.practice) return const [];
    final stick = _stick(layout, screen);
    // In landscape the first rule of the page holds things to tap.
    final reach = math.max(6.0, layout.landscape ? math.min(44 - stick, layout.pages.last.height * 0.02) : 44 - stick);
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
    return [
      for (final n in _notes(layout, screen)) touch(n.rect(stick, reach), n.id, n.spoken, n.active, n.onTap),
      for (final t in edgeTags(layout, leftHanded: _leftHanded))
        touch(t.touch(screen), t.leaf.tabId, t.leaf.spoken, t.leaf == _leaf, () => openPracticeLeaf(t.leaf)),
    ];
  }

  /// Half-unrolled notepad overlay: lifts the top half of the notepad to
  /// reveal the ruled Quick Settings sheet tucked underneath while preserving
  /// the active card's ink below.
  Widget _quickSettingsOverlay(NotebookLayout layout) {
    final target = layout.pages.last;
    final sheetHeight = math.max(260.0, target.height * 0.62);
    return AnimatedBuilder(
      animation: _quickAnim,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_quickAnim.value);
        if (t <= 0) return const SizedBox.shrink();
        final revealedH = sheetHeight * t;
        return Positioned.fromRect(
          rect: target,
          child: Stack(
            children: [
              // Tap the lower half of the pad to roll Quick Settings back up.
              // Opaque: the closing tap must not also ink the slot beneath.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => toggleQuickSettings(false),
                  child: ColoredBox(color: Color.fromRGBO(28, 22, 16, 0.16 * t)),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: revealedH,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    minHeight: sheetHeight,
                    maxHeight: sheetHeight,
                    child: SizedBox(
                      height: sheetHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          boxShadow: [
                            BoxShadow(
                              color: Color.fromRGBO(28, 22, 16, 0.28 * t),
                              blurRadius: 16 * t,
                              offset: Offset(0, 8 * t),
                            ),
                          ],
                        ),
                        child: PaperPage(
                          side: layout.landscape ? PageSide.right : PageSide.single,
                          number: 0,
                          child: child!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      child: QuickSettingsSheet(
        vm: widget.viewModels.practice,
        onClose: () => toggleQuickSettings(false),
      ),
    );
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
      rect: Rect.fromLTRB(p.left - over, p.top, p.left + 30, p.bottom),
      child: const IgnorePointer(
        child: RasterizedPaint(
          painter: SpiralPainter(mode: SpiralMode.left, paperEdgeX: over, holeInset: 11),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- dog-ears

  List<Widget> _dogEars(NotebookLayout layout) {
    // No corner to turn while a card is written: the palm lies on it.
    if (_from != null || _section == Section.practice && (_leaf == PracticeLeaf.now || _leaf == PracticeLeaf.scribble)) return const [];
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

/// A labelled sticky note on the top edge.
class _Note {
  const _Note({
    required this.id,
    required this.label,
    required this.spoken,
    required this.color,
    required this.left,
    required this.width,
    required this.edge,
    required this.active,
    required this.onTap,
    this.faint = false,
  });

  final String id, label, spoken;
  final Color color;
  final double left, width;

  /// Where the page begins.
  final double edge;
  final bool active, faint;
  final VoidCallback onTap;

  /// [out] past the page's edge and [into] the page.
  Rect rect(double out, double into) =>
      Rect.fromLTWH(left, edge - out, width, out + into);
}
