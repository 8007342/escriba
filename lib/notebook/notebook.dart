import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app/section.dart';
import '../app/view_models.dart';
import '../notebook_ui/marker_tab.dart';
import '../notebook_ui/marks.dart';
import '../notebook_ui/raster_paint.dart';
import '../notebook_ui/theme.dart';
import 'page_flip.dart';
import 'paper_page.dart';
import 'paper_painter.dart';
import 'pages/pages.dart';
import 'spiral_painter.dart';

/// Geometry of the notebook for one screen size.
///
/// The notebook fills the screen: the desk shows only as a thin margin,
/// just wide enough for the sticky tabs (section tabs on the right edge,
/// bookmarks on the top and bottom edges) and the cover around the pages.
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
  factory NotebookLayout.of(Size s) {
    final landscape = s.width >= s.height;
    final shortest = math.min(s.width, s.height);
    // Desk margin on the edges without tabs.
    final pad = (shortest * 0.012).clamp(4.0, 12.0);
    // Room for the bookmarks sticking out of the top and bottom edges.
    final edgeTab = (shortest * 0.024).clamp(10.0, 22.0);
    if (landscape) {
      final protrude = (s.width * 0.085).clamp(60.0, 132.0);
      final coverX = (s.width * 0.01).clamp(6.0, 16.0);
      final coverY = (s.height * 0.014).clamp(6.0, 16.0);
      final top = edgeTab + coverY;
      final bottom = s.height - edgeTab - coverY * 1.25;
      final left = pad + coverX;
      final right = s.width - pad - protrude;
      final pw = (right - left) / 2;
      final l = Rect.fromLTRB(left, top, left + pw, bottom);
      final r = Rect.fromLTRB(left + pw, top, right, bottom);
      final spread = l.expandToInclude(r);
      return NotebookLayout._(
        landscape: true,
        pages: [l, r],
        cover: Rect.fromLTRB(
          spread.left - coverX,
          spread.top - coverY,
          spread.right + coverX,
          spread.bottom + coverY * 1.25,
        ),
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
      foldedBack: Rect.fromLTRB(
        page.left + 2,
        page.top + fold * 0.3,
        page.right + fold * 0.8,
        page.bottom + fold * 0.8,
      ),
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

  Rect get spread => pages.length == 1 ? pages.first : pages.first.expandToInclude(pages.last);

  /// The page carrying the section tabs on its right edge.
  Rect get tabPage => pages.last;
}

/// The open notebook: cover, pages, spiral, sticky-tab navigation and page
/// turning between sections.
class Notebook extends StatefulWidget {
  const Notebook({super.key, required this.viewModels, this.initial = Section.practice});

  final NotebookViewModels viewModels;
  final Section initial;

  @override
  State<Notebook> createState() => NotebookState();
}

class NotebookState extends State<Notebook> with SingleTickerProviderStateMixin {
  late Section _section = widget.initial;
  Section? _from;
  bool _forward = true;

  late final AnimationController _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) setState(() => _from = null);
    });

  // One key per page so a page keeps its state when it moves between the
  // flip layers and the resting spread.
  final Map<(Section, PageSide), GlobalKey> _keys = {};
  GlobalKey _key(Section s, PageSide side) =>
      _keys.putIfAbsent((s, side), () => GlobalKey(debugLabel: '${s.name}-${side.name}'));

  Section get section => _section;

  /// Turns to [to] with a page flip (instant when reduce-motion is on).
  void goTo(Section to) {
    if (to == _section && _from == null) return;
    if (_flip.isAnimating) {
      _flip.stop();
      _from = null;
    }
    final from = _section;
    setState(() {
      _section = to;
      if (reduceMotion(context) || from == to) {
        _from = null;
      } else {
        _from = from;
        _forward = to.index > from.index;
        _flip.forward(from: 0);
      }
    });
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final layout = NotebookLayout.of(c.biggest);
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
              ..._decorTabs(layout, c.biggest),
              ..._sectionTabs(layout, under: true),
              ..._pages(layout),
              if (_from == null) ..._sectionTabs(layout, under: false),
              _spiral(layout),
              ..._dogEars(layout),
            ],
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------------ pages

  Widget _page(Section s, PageSide side) {
    final number = side == PageSide.single ? s.index + 1 : s.index * 2 + (side == PageSide.left ? 1 : 2);
    return KeyedSubtree(
      key: _key(s, side),
      child: PaperPage(
        side: side,
        number: number,
        child: SectionPage(section: s, side: side, viewModels: widget.viewModels),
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
          _at(l, _page(_section, PageSide.left), key: const Key('page-left')),
          _at(r, _page(_section, PageSide.right), key: const Key('page-right')),
        ];
      }
      // Forward: the right page turns over to the left, showing the new
      // left page on its back. Backward: the mirror image.
      final f = _forward;
      return [
        _at(l, _page(f ? from : _section, PageSide.left), key: const Key('page-left')),
        _at(r, _page(f ? _section : from, PageSide.right), key: const Key('page-right')),
        Positioned.fill(
          child: PageFlip(
            key: const Key('page-flip-leaf'),
            animation: _flip,
            leftRect: l,
            rightRect: r,
            forward: f,
            front: _page(from, f ? PageSide.right : PageSide.left),
            back: _page(_section, f ? PageSide.left : PageSide.right),
          ),
        ),
      ];
    }
    final p = layout.pages[0];
    if (from == null) return [_at(p, _page(_section, PageSide.single), key: const Key('page-single'))];
    // Portrait: the page lifts off over the spiral (forward) or a page comes
    // back over it (backward); the other page waits underneath.
    return [
      _at(p, _page(_forward ? _section : from, PageSide.single), key: const Key('page-single')),
      Positioned.fill(
        child: PageFlip.single(
          key: const Key('page-flip-leaf'),
          animation: _flip,
          pageRect: p,
          forward: _forward,
          front: _page(_forward ? from : _section, PageSide.single),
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
    final band = page.height * 0.8;
    final slot = band / math.max(n, 5);
    // Tabs grow with the page on large screens.
    final h = math.min(
      slot - 6,
      layout.verticalTabLabels ? math.max(96.0, page.height * 0.1) : math.max(60.0, page.height * 0.085),
    );
    final top0 = page.top + page.height * 0.08;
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
            child: MarkerTab(
              key: Key('tab-${s.name}'),
              color: s.color,
              label: s.label,
              edge: TabEdge.right,
              active: active,
              verticalLabel: layout.verticalTabLabels,
              // The longest label ("Languages") must fit the protruding part.
              labelSize: layout.verticalTabLabels
                  ? (layout.tabProtrude * 0.4).clamp(15.0, 20.0)
                  : math.min(h * 0.42, layout.tabProtrude / 4.9).clamp(12.0, 28.0),
              seed: s.name,
              onTap: () => goTo(s),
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

  /// Unlabelled page markers on the top and bottom edges (decoration, like
  /// the bookmarks in a well-used notebook).
  List<Widget> _decorTabs(NotebookLayout layout, Size screen) {
    final top = layout.pages.last;
    final bottom = layout.pages.first;
    final w = math.min(top.width * 0.1, 46.0);
    // They stick out into the desk margin, stopping just short of the
    // screen edge.
    final stick = math.max(8.0, math.min(layout.spread.top, screen.height - layout.spread.bottom) - 3);
    Widget tab(Rect r, Color c, TabEdge e, String seed) => Positioned.fromRect(
      rect: r,
      child: MarkerTab(color: c, edge: e, seed: seed),
    );
    return [
      tab(
        Rect.fromLTWH(top.right - top.width * 0.42, top.top - stick, w, stick + 10),
        NotebookPalette.lime,
        TabEdge.top,
        't1',
      ),
      tab(
        Rect.fromLTWH(top.right - top.width * 0.26, top.top - stick * 0.8, w, stick * 0.8 + 10),
        NotebookPalette.pink,
        TabEdge.top,
        't2',
      ),
      tab(
        Rect.fromLTWH(bottom.left + bottom.width * 0.22, bottom.bottom - 10, w, stick + 10),
        NotebookPalette.blue,
        TabEdge.bottom,
        'b1',
      ),
      tab(
        Rect.fromLTWH(bottom.left + bottom.width * 0.38, bottom.bottom - 10, w, stick * 0.85 + 10),
        NotebookPalette.yellow,
        TabEdge.bottom,
        'b2',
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
    if (_from != null) return const [];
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
