/// Lays a sentence out as a page of somebody's notebook.
///
/// [compose] is a pure function: the same sentence, page and seed give the
/// same page. It knows nothing of the screen; what the app keeps for itself on
/// a page (the lifting corner, the controls beside the box) comes in with
/// [ScribblePage], so the postcard of `nf-share-scribble` is composed by it too.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'cells.dart';
import 'face.dart';
import 'library.dart';
import 'model.dart';
import 'mulberry.dart';
import 'pictures.dart';
import 'scribble_config.dart';
import 'spec.dart';

/// The paper a scribble is laid out on.
class ScribblePage {
  const ScribblePage(
    this.size, {
    this.margin = 0,
    this.leftHanded = false,
    this.keepOut = const [],
    this.leastBox = 0,
    this.rail = Size.zero,
    this.spare = 0,
    this.pictures = false,
    this.lines = 1,
    this.apart = false,
    this.above = 0,
    this.aboveTitle = 0,
    this.foot = 0,
    this.under = 0,
    this.also = const [],
    this.cue = Size.zero,
    this.floor = 0,
  });

  final Size size;

  /// From the left edge to the red margin line; text starts behind it.
  final double margin;
  final bool leftHanded;

  /// Where nothing may lie.
  final List<Rect> keepOut;

  /// The least height of the box, whatever the page's width.
  final double leastBox;

  /// Room for the controls, at the end of the box's line on the hand's side.
  final Size rail;

  /// The share of the height to leave free for notes, where the sentence can
  /// spare it.
  final double spare;

  /// Whether a drawing of the word asked for may stand among the others.
  final bool pictures;

  /// The most lines a long answer is written on, in one box.
  final int lines;

  /// Several words have a box each.
  final bool apart;

  /// Room over every line of the sentence, and of the title, for what stands
  /// over its words.
  final double above, aboveTitle;

  /// With less room for what comes beside the sentence.
  ScribblePage less({double? above, double? foot, double under = 0, double low = 1, bool corner = true, int? lines, bool? apart}) => ScribblePage(
    size,
    margin: margin,
    leftHanded: leftHanded,
    keepOut: corner ? keepOut : const [],
    leastBox: leastBox * low,
    rail: rail,
    pictures: pictures,
    lines: lines ?? this.lines,
    apart: apart ?? this.apart,
    above: above ?? this.above,
    aboveTitle: above == null ? aboveTitle : 0,
    foot: foot ?? this.foot,
    also: also,
    cue: low < 1 ? Size.zero : cue,
    floor: floor,
    under: under,
  );

  /// What may be written instead of the answer: the box is wide enough for the
  /// longest of them.
  final List<String> also;

  /// From the bottom up, where no button may stand: a small note of the app
  /// lies there at times.
  final double floor;

  /// Room under the first box, at its left end, for a word about it.
  final Size cue;

  /// Room under the sentence for the tools.
  final double foot;

  /// Paper left under that, for a slip that is laid there later. Notes and
  /// doodles may lie on it till then.
  final double under;
}

const _gapMark = '\uFFFC';
const _rad = math.pi / 180;

/// [recent]: templates shown lately, avoided when others fit. [template] is
/// taken when it fits: a postcard asks for the look of the page it shows.
ScribbleSpec compose(
  ScribbleSentence s,
  ScribbleLibrary library,
  ScribblePage page,
  int seed, {
  ScribbleFace? face,
  List<String> recent = const [],
  String? template,
}) {
  ScribbleSpec? on(ScribblePage p, {bool plainly = true, bool yields = false, double holds = 1, bool flows = false}) =>
      _Composer(s, library, p, seed, face ?? ScribbleFace.of(s.lang)).run(recent, template, plainly: plainly, yields: yields, holds: holds, flows: flows);
  // A long sentence on small paper gives up first what comes beside it, then
  // a part of the width of its box, and at last the size of its letters.
  final beside = page.under + page.spare > 0;
  // A phone on its side has room for the plainest page only.
  if (page.size.height < ScribbleConfig.lowPaper) {
    return on(page.less(), yields: true, holds: 0.78) ??
        on(page.less(above: 0, low: 0.75), yields: true, holds: 0.78) ??
        on(page.less(above: 0, low: 0.75, corner: false), yields: true, holds: 0) ??
        on(page.less(above: 0, foot: 0, low: 0.75), yields: true, holds: 0) ??
        on(page.less(above: 0, foot: 0, low: 0.75, corner: false), yields: true, holds: 0) ??
        on(page.less(above: 0, foot: 0, low: 0.5, corner: false), yields: true, holds: 0) ??
        on(page.less(above: 0, foot: 0, low: 0.5, corner: false, lines: 1, apart: false), yields: true, holds: 0, flows: true)!;
  }
  return on(page, plainly: false) ??
      (page.under > 0 ? on(page.less(under: page.under * 0.7), plainly: false) : null) ??
      (page.under > 0 ? on(page.less(under: page.under * 0.55), plainly: false) : null) ??
      (page.under > 0 ? on(page.less(under: page.under * 0.4), plainly: false) : null) ??
      (beside ? on(page.less(), plainly: false) : null) ??
      on(page) ??
      (beside ? on(page.less()) : null) ??
      (page.above > 0 ? on(page.less(above: page.above / 2)) : null) ??
      on(page.less(above: page.above / 2), holds: 0.78) ??
      (page.under > 0 ? on(page.less(above: page.above / 2, under: page.under * 0.55), yields: true) : null) ??
      on(page.less(above: page.above / 2), yields: true) ??
      on(page.less(above: 0), yields: true) ??
      on(page.less(above: 0), yields: true, holds: 0.78) ??
      on(page.less(above: 0, foot: 0), yields: true, holds: 0.78) ??
      on(page.less(above: 0, foot: 0), yields: true, holds: 0) ??
      // At last lower lines, and some of it under the corner that lifts after
      // the answer.
      on(page.less(above: 0, foot: 0, low: 0.75), yields: true, holds: 0) ??
      on(page.less(above: 0, foot: 0, low: 0.75, corner: false), yields: true, holds: 0) ??
      on(page.less(above: 0, foot: 0, low: 0.5, corner: false), yields: true, holds: 0) ??
      on(page.less(above: 0, foot: 0, low: 0.5, corner: false, lines: 1, apart: false), yields: true, holds: 0, flows: true)!;
}

/// The text as the lines it is written in: its own, or the items of a list and
/// the turns of a conversation written in one go.
List<String> scribbleLines(ScribbleSentence s) {
  final own = s.text.split('\n');
  if (own.length > 1) return own;
  final t = s.text;
  if (s.kind == 'dialogue') {
    for (final (between, end, start) in const [
      ('」「', '」', '「'),
      ('" "', '"', '"'),
      ('” “', '”', '“'),
      ('» «', '»', '«'),
      (' — ', '', '— '),
      (' —', '', '—'),
    ]) {
      if (end.isEmpty && !t.startsWith('—')) continue;
      final p = t.split(between);
      if (p.length < 2 || p.length > 4) continue;
      return [
        for (final (i, x) in p.indexed) '${i == 0 ? '' : start}$x${i == p.length - 1 ? '' : end}',
      ];
    }
  }
  if (s.kind == 'list' || s.kind == 'recipe') {
    final p = t.split(RegExp(r'(?<=[,،、。])\s*'));
    if (p.length >= 3 && p.length <= 7 && p.every((x) => x.length <= 22 && x.isNotEmpty)) {
      return [for (final x in p) x.replaceFirst(RegExp(r'[,،、]$'), '')];
    }
  }
  return own;
}

/// Words laid out in the space of a block: positions from its top left.
class _Block {
  double w = 0, h = 0;
  final List<(SpecPart Function(Turned), Rect)> parts = [];
  List<Rect> boxes = [];
  Rect? rail, foot, cue;

  /// Grows it by [l], [t], [r] and [b].
  void pad(double l, double t, double r, double b) {
    for (var i = 0; i < parts.length; i++) {
      parts[i] = (parts[i].$1, parts[i].$2.translate(l, t));
    }
    boxes = [for (final x in boxes) x.translate(l, t)];
    rail = rail?.translate(l, t);
    foot = foot?.translate(l, t);
    cue = cue?.translate(l, t);
    w += l + r;
    h += t + b;
  }
}

/// A row with its content chosen, before it has a size.
class _Row {
  _Row(this.of, this.angle, this.align, this.seed);

  final ScribbleRow of;

  /// In radians; mirrored for a script written from the right.
  final double angle;
  final String align;
  final int seed;
  String? frame, mark;
  Color? paper;
  List<ScribbleArt> art = const [];
  List<String> lines = const [];
  int first = 0;

  /// Drawings use spare paper up to this much larger.
  double grow = 1;

  _Block? block;
  Size size = Size.zero;
  double get bandHeight => size.height;
}

class _Composer {
  _Composer(this.s, this.lib, this.page, this.seed, this.face)
    : W = page.size.width,
      H = page.size.height,
      lines = scribbleLines(s);

  final ScribbleSentence s;
  final ScribbleLibrary lib;
  final ScribblePage page;
  final int seed;
  final ScribbleFace face;
  final double W, H;
  final List<String> lines;

  late final double boxH =
      math.max(W * ScribbleConfig.boxHeight, page.leastBox) * (s.isLetter && face.dense ? ScribbleConfig.letterSquare : 1);

  /// The words with a box each, or all of the answer.
  late final List<String> boxed = page.apart && !s.isWhole && s.answer.contains(' ') ? s.answer.split(' ') : [s.answer];

  /// The widest text each box must hold: its own, or what may stand there too.
  late final List<String> longest = [
    for (final (i, t) in boxed.indexed)
      [
        t,
        for (final o in page.also)
          if (boxed.length == 1)
            o
          else if (o.split(' ') case final w when w.length == boxed.length)
            w[i],
      ].reduce((a, b) => _natural(b) > _natural(a) ? b : a),
  ];

  /// The same for one box.
  String get _asOne => longest.length == 1 ? longest.single : s.answer;

  /// How wide the box [i] must be at least, so that its text can be written at
  /// a good size: as wide as its line can be for the longest.
  double _must(int i) {
    final n = _signsOf(longest[i]);
    if (n < 2) return 0;
    final wish = boxH * (face.square ? 0.62 : face.joined ? 0.24 : 0.28) * n;
    return _holds * math.min(wish, _widestBox * 0.8) * (stack.length > 1 ? 1 / stack.length : 1);
  }

  /// A box with a line of its own, beside the controls.
  late final double _widestBox = math.min(W * ScribbleConfig.boxWidest, W * (1 - ScribbleConfig.edge) - page.margin - W * 0.04 - page.rail.width);

  /// The lines the one box has.
  late final List<String> stack = () {
    // A word is never broken; only Japanese has no spaces to go by.
    final breaks = s.answer.contains(' ') || face.dense && s.answer.runes.length > 5;
    if (page.lines < 2 || boxed.length > 1 || !breaks) return [s.answer];
    final wide = _natural(longest.single), most = _widestBox;
    // A little too long is written a little smaller.
    return wide <= most * ScribbleConfig.squeeze ? [s.answer] : linesOf(s.answer, math.min(page.lines, (wide / most / ScribbleConfig.squeeze).ceil()));
  }();

  /// The height of the whole box.
  late final double tall = stack.length == 1 ? boxH : boxH * ScribbleConfig.lineOfMany * stack.length;

  // ------------------------------------------------------------------- inks

  static const _write = [Color(0xFF1F2E5A), Color(0xFF26282E), Color(0xFF2F4FA8)];
  static const _accents = [Color(0xFFC62828), Color(0xFF2E7D32), Color(0xFF6A3FA0)];
  static const _others = [Color(0xFF2F4FA8), Color(0xFF6A3FA0), Color(0xFF2E7D32), Color(0xFFC2571A)];
  static const _pencil = Color(0xFF7D838C);
  static const _highlighters = [Color(0xFFFFE95C), Color(0xFFFFB3CF), Color(0xFFCBF07F), Color(0xFFA9DEFA), Color(0xFFFFD09A)];
  static const _notes = [Color(0xFFFFF2A0), Color(0xFFFFD6E4), Color(0xFFD3ECFB), Color(0xFFE0F3C2)];

  late final Color write, accent, second, highlighter, notePaper;

  Color ink(String role) => switch (role) {
    'accent' => accent,
    'second' => second,
    'pencil' => _pencil,
    _ => write,
  };

  // --------------------------------------------------------------- choosing

  ScribbleSpec? run(List<String> recent, String? wanted, {bool plainly = false, bool yields = false, double holds = 1, bool flows = false}) {
    _flows = flows;
    _yield = yields;
    _holds = holds;
    final r = Mulberry32.stream(seed, 'ink');
    write = r.pick(_write);
    accent = r.pick(_accents);
    second = r.pick([for (final c in _others) if (c != accent && c != write) c]);
    highlighter = r.pick(_highlighters);
    notePaper = r.pick(_notes);

    final rt = Mulberry32.stream(seed, 'template');
    final many = lines.length > 1;
    final fit = [
      for (final t in lib.templates)
        if (t.suits(s) && (!s.isWhole || t.rows.any((r) => r.type == 'title' || r.type == 'side')) && (t.lines == null || t.lines == many) && t.id != 'plain') t,
    ];
    // Detailed pages come more often, and the fewer kinds a template is made
    // for, the better it knows this one.
    double weight(ScribbleTemplate t) => (t.detailed ? 1.5 : 1.0) * (t.kinds.length <= 4 ? 2.2 : 1.0);
    final order = <ScribbleTemplate>[];
    for (final group in [
      [for (final t in fit) if (t.id == wanted) t],
      [for (final t in fit) if (t.id != wanted && !recent.contains(t.id)) t],
      [for (final t in fit) if (t.id != wanted && recent.contains(t.id)) t],
    ]) {
      final left = [...group];
      while (left.isNotEmpty) {
        final t = rt.weighted(left, weight);
        left.remove(t);
        order.add(t);
      }
    }
    if (!plainly) {
      for (final t in order) {
        final spec = _try(t, plain: false);
        if (spec != null) return spec;
      }
      return null;
    }
    final plain = lib.templates.firstWhere((t) => t.id == 'plain');
    return _try(plain, plain: true);
  }

  /// Whether a drawing may be on this page at all.
  bool allowed(ScribbleArt a) => !a.shows(s.avoid) && (s.item == null || !a.spoils.contains(s.item));

  bool _inMood(ScribbleArt a) => a.moods.isEmpty || a.moods.contains(s.mood);

  late final Set<String> _broad = {...s.topics, 'any', 'food', 'music', 'sea', 'nature', 'animals', 'school', 'landscape', 'light'};

  /// The drawings for one place, the likeliest first in weight.
  List<ScribbleArt> _mains(Set<String> used, List<String> want, Mulberry32 r, int n) {
    final pool = [
      for (final a in lib.art)
        if (a.role == 'main' && !a.isFlag && allowed(a)) a,
    ];
    final out = <ScribbleArt>[];
    final named = [for (final t in s.tags) if (!_broad.contains(t)) t];
    double byTag(ScribbleArt a) {
      final i = named.indexWhere(a.tags.contains);
      return i < 0 ? 0 : (3.0 / (i + 1)) * (_inMood(a) ? 1 : 0.4);
    }

    while (out.length < n) {
      bool free(ScribbleArt a) => !used.contains(a.id);
      var c = [for (final a in pool) if (free(a) && byTag(a) > 0) a];
      double Function(ScribbleArt) w = byTag;
      if (c.isEmpty) {
        c = [for (final a in pool) if (free(a) && a.tags.contains(s.topics.first) && _inMood(a)) a];
        w = (a) => 1;
      }
      if (c.isEmpty) {
        c = [for (final a in pool) if (free(a) && (s.topics.any(a.tags.contains) || want.any(a.tags.contains))) a];
      }
      // One stranger is a doodle; two are confusing.
      if (c.isEmpty || out.isNotEmpty && w(c.first) == 1) break;
      final a = r.weighted(c, w);
      out.add(a);
      used.add(a.id);
    }
    return out;
  }

  // ----------------------------------------------------------------- laying

  static const _propTags = {'calendar': 'calendar', 'stave': 'musical note', 'question': 'question', 'clouds': 'cloud', 'exclaim': 'exclamation'};

  ScribbleSpec? _try(ScribbleTemplate t, {required bool plain}) {
    final r = Mulberry32.stream(seed, t.id);
    final art = Mulberry32.stream(seed, 'art');
    final used = <String>{};
    final rows = <_Row>[];
    final flip = face.rtl ? -1 : 1;
    final lines = _flows ? [this.lines.join(' ')] : this.lines, title = _flows && !s.isWhole ? null : s.title;

    for (final (i, row) in t.rows.indexed) {
      final (lo, hi) = row.angle;
      final hold = row.type == 'body' ? ScribbleConfig.boxTurn : 20.0;
      _Row make([double lean = 0]) => _Row(
        row,
        ((r.between(lo, hi) + lean).clamp(-hold, hold)) * _rad * flip,
        row.align == 'any' ? r.pick(const ['start', 'start', 'center', 'end']) : row.align,
        hash32([seed, i, rows.length]),
      )
        ..frame = row.frame.isEmpty ? null : r.pick(row.frame)
        ..mark = row.marks.isEmpty ? null : r.pick(row.marks);
      switch (row.type) {
        case 'title':
          if (title != null) rows.add(make());
        case 'side':
          final a = make()..art = _mains(used, row.want, art, 1);
          if (title != null || a.art.isNotEmpty) rows.add(a);
        case 'body':
          if (row.bubbles && lines.length > 1) {
            for (final (k, l) in lines.indexed) {
              final own = _Row(row, r.between(-3, 3) * _rad, k.isEven ? 'start' : 'end', hash32([seed, i, k]))
                ..frame = 'bubble${k.isEven ? '' : '2'}'
                ..lines = [l]
                ..first = k;
              rows.add(own);
            }
          } else {
            rows.add(make()..lines = lines);
          }
        case 'art':
          final a = make()..art = _mains(used, row.want, art, row.count);
          if (a.art.isNotEmpty) rows.add(a);
        case 'land':
          final c = [
            for (final a in lib.art)
              if (a.kind == 'landscape' && allowed(a) && !used.contains(a.id)) a,
          ];
          if (c.isNotEmpty) {
            final a = art.weighted(c, (a) => s.tags.any((t) => !_broad.contains(t) && a.tags.contains(t)) ? 4 : 1);
            used.add(a.id);
            rows.add(make()..art = [a]);
          }
        case 'prop':
          final k = [for (final p in row.props) if (!s.avoid.contains(_propTags[p])) p];
          if (k.isNotEmpty) rows.add(make()..frame = r.pick(k));
      }
    }
    if (plain) return _place(t, rows, r, art, used, plain: true);
    // First everything, then without what can be spared.
    final got = _place(t, rows, r, art, used);
    if (got != null) return got;
    final less = [for (final x in rows) if (!x.of.optional) x];
    return less.length == rows.length ? null : _place(t, less, r, art, used);
  }

  ScribbleSpec? _place(ScribbleTemplate t, List<_Row> rows, Mulberry32 r, Mulberry32 art, Set<String> used, {bool plain = false}) {
    var top = H * 0.03, bottom = H * 0.97;
    // What is laid under the buttons later lies above the corner that lifts.
    if (page.under > 0) {
      for (final k in page.keepOut) {
        if (k.center.dy > H / 2) bottom = math.min(bottom, k.top);
      }
    }
    final left = page.margin + W * 0.025, right = W * (1 - ScribbleConfig.edge) - W * 0.015;
    final start = r.between(1.12, 1.34);
    for (var round = 0; round < 2; round++) {
      final spec = _fit(t, rows, Rect.fromLTRB(left, top, right, bottom), start, Mulberry32(hash32([seed, round, 7])), art, used, plain);
      if (spec != null) return spec;
      if (page.keepOut.isEmpty && page.floor == 0) return null;
      // What is laid under the buttons later may lie on the floor.
      bottom = math.min(bottom, H - math.max(0, page.floor - page.under));
      for (final k in page.keepOut) {
        if (k.center.dy > H / 2) {
          bottom = math.min(bottom, k.top);
        } else {
          top = math.max(top, k.bottom);
        }
      }
    }
    return null;
  }

  ScribbleSpec? _fit(ScribbleTemplate t, List<_Row> rows, Rect area, double start, Mulberry32 r, Mulberry32 art, Set<String> used, bool plain) {
    final least = W * 0.022;
    final steps = plain ? 26 : 15;
    // With room for the notes first, at the cost of a few sizes at most.
    const forNotes = 9;
    final all = area.height;
    for (final (i, high) in [
      if (page.spare > 0)
        for (var i = 0; i < forNotes; i++) (i, all * (1 - page.spare)),
      for (var i = 0; i <= steps; i++) (i, all),
    ]) {
      final k = start - i * 0.05;
      var total = 0.0, ok = true;
      for (final row in rows) {
        ok = _measure(row, k, area, plain);
        if (!ok) break;
        total += row.bandHeight;
      }
      if (!ok || total + least * (rows.length - 1) > high) continue;
      // Much paper left: larger drawings.
      for (final row in rows) {
        if (row.of.type != 'art' && row.of.type != 'land') continue;
        final before = row.bandHeight;
        for (final g in const [1.6, 1.4, 1.2, 1.0]) {
          row.grow = g;
          if (_measure(row, k, area, plain) && total - before + row.bandHeight < high * 0.84 || g == 1) break;
        }
        if (row.grow == 1) _measure(row, k, area, plain);
        total += row.bandHeight - before;
      }
      return _build(t, rows, area, total, r, art, used, plain);
    }
    return null;
  }

  /// Gives [row] its size at the scale [k]; false when it cannot be.
  bool _measure(_Row row, double k, Rect area, bool plain) {
    final c = math.cos(row.angle), n = math.sin(row.angle).abs();
    Size turned(double w, double h) => Size(w * c + h * n, w * n + h * c);
    switch (row.of.type) {
      case 'body' || 'title' || 'side':
        var room = area.width;
        for (var tries = 0; tries < 5; tries++) {
          final b = switch (row.of.type) {
            'body' => _body(row, k, room, plain),
            'title' => _title(row, k, room),
            _ => _side(row, k, room),
          };
          if (b == null) return false;
          final size = turned(b.w, b.h);
          if (size.width <= area.width + 0.5) {
            row
              ..block = b
              ..size = size;
            return true;
          }
          room -= size.width - area.width + 1;
        }
        return false;
      case 'art' || 'land':
        final b = _pictures(row, k, area);
        final size = turned(b.w, b.h);
        if (size.width > area.width) return false;
        row
          ..block = b
          ..size = size;
        return true;
      default:
        final (wide, high) = switch (row.frame) {
          'divider' => (0.62, 0.035),
          'stave' => (0.72, 0.17),
          'calendar' => (0.46, 0.40),
          'question' => (0.17, 0.27),
          'exclaim' => (0.14, 0.2),
          'tictactoe' => (0.24, 0.24),
          'clouds' => (0.5, 0.16),
          'stars' => (0.5, 0.09),
          _ => (0.4, 0.1),
        };
        final b = _Block()
          ..w = math.min(area.width * 0.95, W * wide * math.min(1.1, k + 0.1))
          ..h = W * high * math.min(1.1, k + 0.1);
        final kind = row.frame!, unit = W * 0.06, ink = this.ink(row.of.ink), own = row.seed;
        b.parts.add(((p) => SpecSketch(p, kind, ink: ink, seed: own, unit: unit, paper: highlighter), Rect.fromLTWH(0, 0, b.w, b.h)));
        row
          ..block = b
          ..size = turned(b.w, b.h);
        return true;
    }
  }

  // ------------------------------------------------------------------- text

  final Map<(String, String), double> _widths = {};

  double widthOf(String text, String family, double size) {
    if (text.isEmpty) return 0;
    final at100 = _widths[(text, family)] ??= (TextPainter(
      text: TextSpan(text: text, style: scribbleStyle(family, 100)),
      textDirection: face.direction,
      maxLines: 1,
    )..layout()).width;
    return at100 * size / 100 * 1.005;
  }

  /// A drawn line of words, its rectangle [r] being the line's full height.
  void _write1(_Block b, String text, Rect r, String family, double size, Color ink, String pen, {bool title = false, bool? rtl}) {
    b.parts.add((
      (p) => SpecText(p, text, size: size, family: family, ink: ink, pen: pen, rtl: rtl ?? face.rtl, title: title),
      r,
    ));
  }

  static final _noStart = RegExp(r'^[。、！？」』）,.!?:;…»ーっゃゅょッャュョぁぃぅぇぉ・〜％”’)]');
  static final _noEnd = RegExp(r'[「『（«“(¿¡]$');
  static final _bare = RegExp(r'^[!?.,:;…»)”%؟،؛]+$');

  /// What may not be broken apart: words, with their marks and the gap.
  List<String> _tokens(String line) {
    final out = <String>[];
    for (final w in line.split(' ')) {
      if (w.isEmpty) continue;
      if (out.isNotEmpty && (_bare.hasMatch(w) || RegExp(r'^([«“(]|—)$').hasMatch(out.last))) {
        out.last = '${out.last} $w';
      } else if (face.dense) {
        // After a mark a line may end; a word's own characters stay together
        // unless the word is longer than a line's fair share.
        var piece = '', since = 0;
        void put() {
          if (piece.isNotEmpty) out.add(piece);
          piece = '';
        }

        final runes = [for (final c in w.runes) String.fromCharCode(c)];
        for (final (i, c) in runes.indexed) {
          final next = i + 1 < runes.length ? runes[i + 1] : '';
          piece += c;
          final mark = '。、！？」!?'.contains(c);
          final far = runes.length - since > 9 && piece.length >= 3 && 'はがをにでともへや'.contains(c);
          final before = !s.isLetter && next == _gapMark;
          final aside = !s.isLetter && c == _gapMark || before || '「『'.contains(next) && next.isNotEmpty;
          if ((mark || far || aside) && next.isNotEmpty && !_noStart.hasMatch(next) && (next != _gapMark || mark || !s.isLetter) && !_noEnd.hasMatch(piece)) {
            put();
            if (mark) since = i + 1;
            _glue.add(out.length);
            if (before && !mark && !far) _torn.add(out.length);
          }
        }
        put();
      } else {
        out.add(w);
      }
    }
    return out;
  }

  /// Of those, before the box: a word may go on there, so a line ends there
  /// only for want of room.
  final Set<int> _torn = {};

  /// Places in the last [_tokens] where no space stood.
  final Set<int> _glue = {};

  /// The plainest page takes a shorter box rather than none.
  bool _yield = false;

  /// Nothing else helps: one box, no title (but for what a whole sentence is asked by),
  /// and the lines run on.
  bool _flows = false;

  /// How much of the width its text needs a box must have: all of it, where
  /// any page comes out.
  double _holds = 1;

  /// The characters that take room of their own.
  static int _signsOf(String text) =>
      text.runes.where((c) => c >= 0x20 && !(c >= 0x0591 && c <= 0x05C7) && !(c >= 0x064B && c <= 0x065F)).length;

  /// The width [text] is written in when there is room.
  double _natural(String text) {
    final n = _signsOf(text);
    return n <= 1 ? boxH : boxH * (0.3 + (face.square ? 0.94 : 0.55) * n * 1.1);
  }

  double _boxWidth(double room) {
    // The same for every letter of a script, so that it does not tell i from m.
    if (s.isLetter) {
      return boxH * (face.square ? 1 : face.joined ? ScribbleConfig.letterWideJoined : ScribbleConfig.letterWide);
    }
    // Lines, and a whole sentence, take what there is.
    if (s.isWhole || stack.length > 1) return math.min(W * ScribbleConfig.boxWidest, room);
    final wide = _natural(_asOne);
    return wide == boxH ? boxH : math.min(math.min(wide, W * ScribbleConfig.boxWidest), room);
  }

  /// The boxes of a line, from the [first] on, in [room] for all of them.
  List<double> _widthsOf(int first, int count, double room) {
    if (boxed.length == 1) return [_boxWidth(room)];
    final wide = [for (var i = first; i < first + count; i++) math.min(_natural(longest[i]), W * ScribbleConfig.boxWidest)];
    final k = math.min(1.0, room / wide.fold(0.0, (a, b) => a + b));
    return [for (final w in wide) w * k];
  }

  double _railRoom = 0;

  static int _marks(String line) => _gapMark.allMatches(line).length;

  _Block? _body(_Row row, double k, double room, bool plain) {
    var (pl, pt, pr, pb) = _padding(row.frame);
    if (face.rtl) (pl, pr) = (pr, pl);
    _patched = _solid(row.frame);
    // The controls stand upright beside a turned box.
    _railRoom = page.rail.width + page.rail.height / 2 * math.sin(row.angle).abs();
    // Before the text gets small, the box gets narrower.
    final tiny = plain && _yield;
    final least = tiny ? 0.026 : ScribbleConfig.leastText;
    final size = (row.of.size * k).clamp(least, ScribbleConfig.mostText) * W * face.scale;
    // Smaller than the smallest: the same try again would not fit either.
    if (!tiny && row.of.size * k < least * 0.92) return null;
    final pad = W * 1.0;
    final signs = row.of.list != null && row.lines.length > 1;
    final indent = signs ? size * 1.15 : 0.0;
    final inner = room - (pl + pr) * pad - indent;
    if (inner < W * 0.3) return null;
    final b = _Block();
    final rows = <(List<String>, bool, int)>[]; // pieces, starts a paragraph, paragraph
    for (final (p, line) in row.lines.indexed) {
      final broken = _break(line.replaceFirst('{}', [for (final _ in boxed) _gapMark].join(' ')), size, inner);
      if (broken == null) return null;
      for (final (i, l) in broken.indexed) {
        rows.add(([l], i == 0, p));
      }
    }
    final widths = <double>[], firsts = <int>[];
    var seen = 0;
    for (final (l, _, _) in rows) {
      firsts.add(seen);
      widths.add(_lineWidth(l.first, seen, size, inner));
      seen += _marks(l.first);
    }
    final widest = math.max(widths.fold(0.0, math.max), page.foot > 0 ? math.min(inner, math.max(W * 0.5, 5.6 * 44)) : 0.0);
    final centred = row.align == 'center' && !signs;
    var y = 0.0;
    var number = 0;
    for (final (i, (l, first, para)) in rows.indexed) {
      final line = l.first;
      final hasBox = line.contains(_gapMark);
      y += page.above;
      final h = hasBox ? math.max(tall + boxH * 0.2 + size * 0.1, _hasRail(line, firsts[i]) ? page.rail.height : 0.0) : size * face.line;
      if (first && para > 0) y += size * (signs ? 0.28 : 0.2);
      final slack = widest - widths[i];
      final lead = centred ? slack / 2 : 0.0; // from the side the writing starts
      final punch = row.of.punch && row.lines.length > 1 && para == row.lines.length - 1;
      final colour = row.frame == 'board' ? const Color(0xFFF7F5EC) : punch ? accent : ink(row.of.ink);
      final pen = row.frame == 'board' ? 'chalk' : punch ? 'sharpie' : row.of.pen;
      // x counts from the start side, and is mirrored for writing from the right.
      Rect at(double x, double w) {
        final fromStart = indent + lead + x;
        final whole = widest + indent;
        return Rect.fromLTWH(face.rtl ? whole - fromStart - w : fromStart, y, w, h);
      }

      if (signs && first) {
        number++;
        final sign = row.of.list!;
        final r0 = Rect.fromLTWH(face.rtl ? widest + indent - size * 0.85 : 0, y + h / 2 - size * 0.42, size * 0.8, size * 0.8);
        final own = hash32([row.seed, para]), done = !hasBox && own.isEven;
        final kind = sign == 'number' ? 'number$number' : sign == 'check' ? (done ? 'ticked' : 'unticked') : sign;
        final u = size;
        b.parts.add(((p) => SpecSketch(p, kind, ink: accent, seed: own, unit: u), r0));
      }
      if (!hasBox) {
        _write1(b, line, at(0, widths[i]), face.body, size, colour, pen);
      } else {
        final words = line.split(_gapMark), count = words.length - 1, first = firsts[i];
        if (face.joined && s.isLetter) {
          final (a, z) = arabicJoins(words[0], s.answer, words[1]);
          words
            ..[0] = a
            ..[1] = z;
        }
        final rest = _restWidth(line, first, size), wide = _widthsOf(first, count, inner - rest);
        final rail = _hasRail(line, first) ? _railRoom : 0.0;
        // The controls stand at the line's end on the hand's side.
        final railFirst = rail > 0 && (page.leftHanded != face.rtl);
        var x = railFirst ? rail : 0.0;
        for (final (j, piece) in words.indexed) {
          final t = piece.trim();
          if (t.isNotEmpty) {
            if (j > 0) x += _gap(piece.startsWith(' '), size);
            final w = widthOf(t, face.body, size);
            _write1(b, t, at(x, w), face.body, size, colour, pen);
            x += w;
            if (j < count) x += _gap(piece.endsWith(' '), size);
          } else if (j > 0 && j < count) {
            x += boxH * ScribbleConfig.betweenBoxes;
          }
          if (j == count) break;
          final bw = wide[j], slot = at(x, bw);
          b.boxes.add(Rect.fromCenter(center: slot.center, width: bw, height: tall));
          x += bw;
        }
        if (rail > 0) {
          final spot = at(railFirst ? 0 : x, rail);
          b.rail = Rect.fromCenter(center: spot.center, width: page.rail.width * ScribbleSpec.railShown, height: page.rail.height);
        }
      }
      if (hasBox && firsts[i] == 0 && !page.cue.isEmpty) {
        final box = b.boxes.first;
        final c = Rect.fromLTWH(
          math.max(0, math.min(box.left, widest + indent - page.cue.width)),
          box.bottom + boxH * ScribbleConfig.readBand,
          page.cue.width,
          page.cue.height,
        );
        b.cue = c;
        y = math.max(y, c.bottom - h);
      }
      y += h;
    }
    b
      ..w = widest + indent
      ..h = y;
    b.pad(pl * pad, pt * pad, pr * pad, pb * pad);
    if (row.frame case final f?) {
      final paper = switch (f) {
        'sticky' => notePaper,
        'card' || 'torn' || 'receipt' => const Color(0xFFFFFCF2),
        'graph' => const Color(0xFFF9FCFF),
        'board' => const Color(0xFF31493F),
        'sign' => const Color(0xFFF3DDB8),
        _ => null,
      };
      final colour = f == 'bubble' || f == 'bubble2' ? (row.first.isEven ? write : second) : f == 'boxed' || f == 'cloudy' ? second : write;
      final own = row.seed, u = size, kind = f == 'bar' && face.rtl ? 'bar2' : f;
      b.parts.insert(0, ((p) => SpecSketch(p, kind, ink: colour, seed: own, unit: u, paper: paper), Rect.fromLTWH(0, 0, b.w, b.h)));
    }
    if (page.foot > 0 && row.first + row.lines.length == lines.length) {
      b
        ..foot = Rect.fromLTWH(pl * pad, b.h, b.w - (pl + pr) * pad, page.foot)
        ..h += page.foot + page.under;
    }
    return b;
  }

  static bool _solid(String? frame) => const {'sticky', 'card', 'torn', 'receipt', 'graph', 'board', 'sign'}.contains(frame);

  /// Around the text: left, top, right, bottom, as shares of the page's width.
  (double, double, double, double) _padding(String? frame) => switch (frame) {
    null => (0, 0, 0, 0),
    'sticky' => (0.045, 0.055, 0.05, 0.08),
    'card' => (0.05, 0.085, 0.04, 0.045),
    'torn' => (0.045, 0.05, 0.045, 0.06),
    'receipt' => (0.045, 0.06, 0.045, 0.07),
    'graph' => (0.05, 0.05, 0.05, 0.05),
    'board' => (0.055, 0.06, 0.055, 0.06),
    'sign' => (0.05, 0.05, 0.05, 0.05),
    'window' => (0.045, 0.09, 0.045, 0.045),
    'cloudy' => (0.06, 0.065, 0.06, 0.065),
    'thought' => (0.075, 0.07, 0.075, 0.12),
    'bubble' || 'bubble2' => (0.05, 0.035, 0.05, 0.065),
    'bar' => (0.06, 0, 0, 0),
    'quotes' => (0.055, 0.075, 0.055, 0.085),
    _ => (0.045, 0.045, 0.045, 0.045),
  };

  /// Between the letters and the box: the band the reader looks at stays clear.
  double _gap(bool space, double size) => s.isLetter && !space
      ? math.max(size * 0.05, boxH * (ScribbleConfig.letterBand + (_patched ? 0.02 : 0.0)))
      : math.max(size * (space ? 0.3 : 0.18), boxH * (_patched ? 0.15 : space ? 0.13 : 0.105));

  /// White paper is laid under the box: a joined letter must not reach it.
  bool _patched = false;

  /// [first]: how many boxes stand in the lines before.
  double _lineWidth(String line, int first, double size, double inner) {
    final w = _restWidth(line, first, size), n = _marks(line);
    return n == 0 ? w : w + _widthsOf(first, n, math.max(0, inner - w)).fold(0.0, (a, b) => a + b);
  }

  /// The controls stand beside the last box.
  bool _hasRail(String line, int first) => line.contains(_gapMark) && first + _marks(line) == boxed.length;

  /// A line without its boxes.
  double _restWidth(String line, int first, double size) {
    if (!line.contains(_gapMark)) return widthOf(line, face.body, size);
    final words = line.split(_gapMark);
    var w = _hasRail(line, first) ? _railRoom : 0.0;
    for (final (j, t) in words.indexed) {
      if (t.trim().isEmpty) {
        if (j > 0 && j < words.length - 1) w += boxH * ScribbleConfig.betweenBoxes;
        continue;
      }
      w += widthOf(t.trim(), face.body, size);
      if (j > 0) w += _gap(t.startsWith(' '), size);
      if (j < words.length - 1) w += _gap(t.endsWith(' '), size);
    }
    return w;
  }

  /// [line] in lines no wider than [room], as even as they can be.
  List<String>? _break(String line, double size, double room) {
    _glue.clear();
    _torn.clear();
    final t = _tokens(line);
    final glue = {..._glue}, torn = {..._torn};
    String join(int a, int b) {
      final o = StringBuffer(t[a]);
      for (var i = a + 1; i < b; i++) {
        if (!glue.contains(i)) o.write(' ');
        o.write(t[i]);
      }
      return o.toString();
    }

    // What the answer needs; a long one is content with a box of twice its
    // height, or with a whole line.
    final whole = _boxWidth(room - _railRoom);
    // Square characters need no more than their own squares.
    final ideal = _boxWidth(double.infinity);
    final squares = face.square ? boxH * (0.1 + 0.75 * _signsOf(_asOne)) : double.infinity;
    final wish = math.min(math.min(whole, squares), math.max(math.min(ideal, boxH * 2), ideal * 0.62)) * (_yield ? 0.6 : 1);
    final least = math.max(wish, boxed.length == 1 ? _must(0) : 0.0);
    // No room for the longest text on this paper: another look is needed.
    if (boxed.length == 1 && least > whole + 0.5) return null;
    final n = t.length, before = [0];
    for (final x in t) {
      before.add(before.last + _marks(x));
    }
    // With a box for each word, one that is narrower than its word needs
    // stands on the next line.
    double needs(int first, int count) => boxed.length == 1
        ? least
        : [for (var i = first; i < first + count; i++) math.min(_natural(longest[i]), W * ScribbleConfig.boxWidest)].fold(0.0, (a, b) => a + b) * (_yield ? 0.5 : 0.8);
    // Each of the boxes of a line, too.
    bool roomy(int first, int count, double room) {
      if (boxed.length == 1 || count == 0) return true;
      final w = _widthsOf(first, count, room);
      return [for (var i = 0; i < count; i++) w[i] >= _must(first + i) - 0.5].every((x) => x);
    }


    final cost = List.filled(n + 1, double.infinity)..[0] = 0;
    final from = List.filled(n + 1, 0);
    for (var b = 1; b <= n; b++) {
      for (var a = b - 1; a >= 0; a--) {
        final l = join(a, b);
        final gap = l.contains(_gapMark), rest = _restWidth(l, before[a], size);
        final w = _lineWidth(l, before[a], size, room);
        // The gap's line must leave room to write in.
        if (w > room + 0.5 || gap && room - rest < needs(before[a], before[b] - before[a]) - 0.5 || gap && !roomy(before[a], before[b] - before[a], room - rest)) {
          if (widthOf(l.replaceAll(_gapMark, ''), face.body, size) > room) break;
          continue;
        }
        final slack = (room - w) / room;
        final c = cost[a] + 0.12 + (torn.contains(a) ? 1.2 : 0) + (b == n ? slack * slack * 0.25 + (b - a == 1 && n > 2 && !gap ? 0.25 : 0) : slack * slack);
        if (c < cost[b]) {
          cost[b] = c;
          from[b] = a;
        }
      }
    }
    if (cost[n].isInfinite) return null;
    final out = <String>[];
    for (var b = n; b > 0; b = from[b]) {
      out.insert(0, join(from[b], b));
    }
    return out;
  }

  _Block? _title(_Row row, double k, double room) {
    // A meaning in Latin letters over a sentence in another script.
    final foreign = (this.face.rtl || this.face.square) && !RegExp(r'[\u0590-\u08FF\u3040-\u9FFF\uAC00-\uD7A3]').hasMatch(s.title!);
    final face = foreign ? ScribbleFace.of('en') : this.face;
    final sharpie = row.of.pen != 'ballpoint';
    final family = sharpie && !face.dense ? face.title : face.body;
    final scale = family == face.title ? face.titleScale * (face.title == face.body ? face.scale : 1) : face.scale;
    final (pl, pt, pr, pb) = _padding(row.frame);
    var inner = room - (pl + pr) * W * 0.8 - W * 0.02;
    if (row.mark == 'stars' || row.mark == 'bangs') inner -= W * 0.19;
    final tokens = _tokens(s.title!);
    final glue = {..._glue};
    _glue.clear();
    final wanted = (row.of.size * (0.55 + 0.45 * k)).clamp(0.05, 0.14);
    for (var size = wanted; size >= 0.044; size -= 0.004) {
      final px = size * W * scale;
      final l = <String>[];
      var fits = true;
      for (final (i, t) in tokens.indexed) {
        final more = l.isEmpty ? t : '${l.last}${glue.contains(i) ? '' : ' '}$t';
        if (l.isNotEmpty && widthOf(more, family, px) <= inner) {
          l.last = more;
        } else {
          l.add(t);
          fits = fits && widthOf(t, family, px) <= inner;
        }
      }
      // A word alone on the second line looks lost: a size smaller holds all.
      if (!fits || l.length > (s.isWhole ? 4 : 2) || l.length == 2 && size > wanted * 0.72) continue;
      final b = _Block();
      final w = [for (final x in l) widthOf(x, family, px)];
      final widest = w.reduce(math.max);
      final h = px * (face.joined ? 1.4 : 1.12);
      final role = row.frame == 'board' ? const Color(0xFFF7F5EC) : ink(row.of.ink);
      for (final (i, x) in l.indexed) {
        final lead = row.align == 'center' ? (widest - w[i]) / 2 : 0.0;
        final r = Rect.fromLTWH(this.face.rtl ? widest - lead - w[i] : lead, i * h, w[i], h);
        if (row.mark == 'highlight') {
          final own = hash32([row.seed, i]);
          b.parts.insert(0, ((p) => SpecSketch(p, 'swash', ink: write, seed: own, unit: px, paper: highlighter), Rect.fromLTRB(r.left - px * 0.18, r.top + px * 0.06, r.right + px * 0.18, r.bottom - px * 0.02)));
        }
        _write1(b, x, r, family, px, role, row.of.pen, title: true, rtl: this.face.rtl && !foreign);
      }
      b
        ..w = widest
        ..h = h * l.length;
      final all = Rect.fromLTWH(0, 0, b.w, b.h);
      final own = row.seed;
      final markInk = accent == role ? second : accent;
      switch (row.mark) {
        case 'underline' || 'underline2' || 'wavy' || 'zigzag':
          final last = l.length - 1;
          final lead = row.align == 'center' ? (widest - w[last]) / 2 : 0.0;
          final x = this.face.rtl ? widest - lead - w[last] : lead;
          final kind = row.mark!;
          b.h += px * 0.26;
          b.parts.add(((p) => SpecSketch(p, kind, ink: markInk, seed: own, unit: px), Rect.fromLTWH(x - px * 0.1, h * l.length - px * 0.04, w[last] + px * 0.2, px * 0.24)));
        case 'ring':
          b.pad(px * 0.5, px * 0.28, px * 0.5, px * 0.28);
          b.parts.add(((p) => SpecSketch(p, 'ring', ink: markInk, seed: own, unit: px), Rect.fromLTWH(0, 0, b.w, b.h)));
        case 'stars' || 'bangs' || 'rays':
          final kind = row.mark!, side = W * 0.095;
          if (kind == 'rays') {
            b.pad(px * 0.5, px * 0.42, px * 0.5, px * 0.2);
            b.parts.add(((p) => SpecSketch(p, 'rays', ink: markInk, seed: own, unit: px), Rect.fromLTWH(0, 0, b.w, b.h)));
          } else {
            b.pad(kind == 'stars' || this.face.rtl ? side : 0, 0, kind == 'stars' || !this.face.rtl ? side : 0, 0);
            final y = b.h / 2 - side * 0.35;
            for (final (i, x) in [if (kind == 'stars' || this.face.rtl) 0.0, if (kind == 'stars' || !this.face.rtl) b.w - side * 0.7].indexed) {
              final one = hash32([own, i]);
              b.parts.add(((p) => SpecSketch(p, kind == 'stars' ? 'star' : 'bang', ink: markInk, seed: one, unit: px), Rect.fromLTWH(x, y, side * 0.7, side * 0.7)));
            }
          }
        default:
      }
      if (row.frame case final f?) {
        final paper = switch (f) {
          'sticky' => notePaper,
          'torn' => const Color(0xFFFFFCF2),
          'board' => const Color(0xFF31493F),
          'sign' => const Color(0xFFF3DDB8),
          'banner' => highlighter,
          _ => null,
        };
        b.pad(pl * W * 0.8, pt * W * 0.55, pr * W * 0.8, pb * W * 0.55);
        b.parts.insert(0, ((p) => SpecSketch(p, f, ink: write, seed: own, unit: px, paper: paper), Rect.fromLTWH(0, 0, b.w, b.h)));
      }
      assert(all.width <= b.w + 0.01);
      if (page.aboveTitle > 0) b.pad(0, page.aboveTitle, 0, 0);
      return b;
    }
    return null;
  }

  /// The title beside a drawing.
  _Block? _side(_Row row, double k, double room) {
    final gap = W * 0.03;
    final a = row.art.firstOrNull;
    Size? pic;
    if (a != null) {
      final w = math.min(math.min(W * a.maxSize, W * 0.34 * math.min(1.15, k + 0.1)), W * 0.34 * k * a.aspect.clamp(0.6, 1.4));
      pic = Size(w, w / a.aspect);
    }
    _Block b;
    if (s.title == null) {
      b = _Block();
    } else {
      final t = _title(row, k, room - (pic == null ? 0 : pic.width + gap));
      if (t == null) return null;
      b = t;
    }
    if (pic == null || a == null) return b;
    final h = math.max(b.h, pic.height), w = b.w == 0 ? pic.width : math.min(room, math.max(b.w + gap + pic.width, room * 0.92));
    final textX = face.rtl ? w - b.w : 0.0;
    final picX = b.w == 0 ? 0.0 : face.rtl ? 0.0 : w - pic.width;
    b.pad(textX, (h - b.h) * 0.45, w - b.w - textX, h - b.h - (h - b.h) * 0.45);
    _picture(b, a, Rect.fromLTWH(picX, (h - pic.height) / 2, pic.width, pic.height), Mulberry32(row.seed), row.of.ink);
    return b;
  }

  // --------------------------------------------------------------- pictures

  void _picture(_Block b, ScribbleArt a, Rect r, Mulberry32 rnd, String role, {double turn = 0, bool over = false}) {
    final flipX = a.mirror && rnd.chance(0.5);
    final c = a.fullColour ? write : ink(role);
    b.parts.add((
      (p) => SpecDrawing(Turned(p.center, p.size, p.angle + turn), a.id, ink: c, flipX: flipX, over: over),
      r,
    ));
  }

  _Block _pictures(_Row row, double k, Rect area) {
    final rnd = Mulberry32(row.seed);
    final b = _Block();
    final land = row.of.type == 'land';
    final n = row.art.length;
    final tall = W * row.of.size * k.clamp(0.42, 1.3) * row.grow;
    var x = 0.0;
    final placed = <Rect>[];
    for (final (i, a) in row.art.indexed) {
      // The first is the big one; the others differ in size and stand lower or
      // higher, a little over their neighbour.
      final part = i == 0 ? 1.0 : rnd.between(0.55, 0.86);
      var w = math.sqrt(a.aspect) * tall * part;
      w = w.clamp(W * a.minSize * (n > 1 ? 0.7 : 0.85), W * a.maxSize * (land ? 1.3 : 1.12) * row.grow);
      w = math.min(w, area.width * (n > 1 ? 0.62 : 0.94));
      var h = w / a.aspect;
      if (h > tall * 1.12) {
        h = tall * 1.12;
        w = h * a.aspect;
      }
      if (i > 0) x += w > 0 && a.overlap && row.art[i - 1].overlap ? -math.min(w, placed.last.width) * rnd.between(0.0, 0.1) : W * 0.02;
      placed.add(Rect.fromLTWH(x, 0, w, h));
      x += w;
    }
    final high = placed.map((r) => r.height).reduce(math.max);
    final total = x;
    final squeeze = math.min(1.0, area.width * 0.97 / total);
    b
      ..w = total * squeeze
      ..h = high * squeeze;
    for (final (i, a) in row.art.indexed) {
      final p = placed[i];
      final y = (high - p.height) * (n > 1 ? rnd.between(0.1, 1) : 0.5);
      final r = Rect.fromLTWH(p.left * squeeze, y * squeeze, p.width * squeeze, p.height * squeeze);
      final lean = land ? 0.0 : (n > 1 ? rnd.between(-1, 1) * math.min(a.rotate, 9) * _rad : 0.0);
      _picture(b, a, r, rnd, i == 0 ? row.of.ink : rnd.pick(const ['second', 'accent', 'write']), turn: lean, over: i > 0);
    }
    if (row.frame case final f? when n == 1 && !land) {
      final p = b.w * 0.09;
      b.pad(p, p, p, f == 'photo' ? p * 2.4 : p);
      final own = row.seed;
      b.parts.insert(0, ((q) => SpecSketch(q, f, ink: write, seed: own, unit: W * 0.06, paper: const Color(0xFFFFFFFF)), Rect.fromLTWH(0, 0, b.w, b.h)));
    }
    return b;
  }

  // --------------------------------------------------------------- the page

  ScribbleSpec? _build(ScribbleTemplate t, List<_Row> rows, Rect area, double total, Mulberry32 r, Mulberry32 art, Set<String> used, bool plain) {
    final spare = area.height - total;
    // The spare paper goes between the rows, by chance; too much of it stays
    // below, where a doodle or the hand can lie.
    final share = [for (var i = 0; i <= rows.length; i++) i == 0 ? r.between(0.25, 0.8) : i == rows.length ? r.between(0.5, 1.1) : r.between(0.7, 1.5)];
    // For what is laid under the buttons the paper is wanted below.
    if (page.under > 0) {
      share.first *= 0.3;
      share.last *= 2;
    }
    final sum = share.reduce((a, b) => a + b);
    final most = math.max(W * 0.13, H * 0.1);
    final gaps = [for (final x in share) math.min(spare * x / sum, most)];
    final rest = spare - gaps.reduce((a, b) => a + b);
    gaps[0] += rest * r.between(0.15, 0.4) * (page.under > 0 ? 0.3 : 1);

    final texts = <SpecPart>[], pictures = <SpecPart>[], grounds = <SpecPart>[], marks = <SpecPart>[], solid = <Turned>[];
    Turned? rail, foot, cue;
    final boxes = <Turned>[];
    var cleared = false;
    var y = area.top + gaps[0];
    for (final (i, row) in rows.indexed) {
      final b = row.block!;
      final free = area.width - row.size.width;
      final toStart = row.align == 'center' ? 0.5 : row.align == 'end' ? 1.0 : 0.0;
      var side = (toStart + (row.align == 'center' ? r.between(-0.2, 0.2) : r.between(-0.12, 0.12))).clamp(0.0, 1.0);
      if (face.rtl) side = 1 - side;
      var center = Offset(area.left + free * side + row.size.width / 2, y + row.size.height / 2);
      final angle = row.angle;
      if (row.of.type == 'land') center = Offset(center.dx, center.dy);
      final c = math.cos(angle), n = math.sin(angle);
      Turned put(Rect q) {
        final d = q.center - Offset(b.w / 2, b.h / 2);
        return Turned(center + Offset(d.dx * c - d.dy * n, d.dx * n + d.dy * c), q.size, angle);
      }

      for (final (make, q) in b.parts) {
        final part = make(put(q));
        switch (part) {
          case SpecText():
            texts.add(part);
          case SpecDrawing():
            pictures.add(part);
          case SpecSketch(:final kind) when kind == 'swash' || _framing.contains(kind):
            grounds.add(part);
            if (_framing.contains(kind)) solid.add(part.place);
          case SpecSketch():
            marks.add(part);
          case SpecInk(): // only `sprinkle` makes them, later
        }
      }
      if (b.boxes.isNotEmpty) {
        boxes.addAll(b.boxes.map(put));
        cleared = _solid(row.frame);
      }
      if (b.rail != null) rail = put(b.rail!);
      if (b.foot != null) foot = put(b.foot!);
      if (b.cue != null) cue = put(b.cue!);
      y += row.size.height + gaps[i + 1];
    }
    if (boxes.isEmpty) return null;
    final box = boxes.first;
    ScribbleSpec made(List<SpecPart> parts) => ScribbleSpec(
      sentence: s.id,
      template: t.id,
      seed: seed,
      size: page.size,
      box: box,
      rail: rail,
      parts: parts,
      cleared: cleared,
      ink: write,
      letter: s.isLetter,
      cells: boxes.length > 1
          ? [for (final (i, b) in boxes.indexed) (place: b, text: boxed[i])]
          : [
              if (stack.length > 1)
                for (final (i, t) in stack.indexed) (place: _strip(box, i), text: t),
            ],
      stacked: boxes.length == 1 && stack.length > 1,
      foot: foot,
      cue: cue,
    );

    final readings = made(const []).readings;

    // The box and the words must be clear of what the app keeps.
    for (final k in page.keepOut) {
      final z = Turned.rect(k);
      if (readings.any((r) => r.hits(z)) || (rail?.hits(z) ?? false) || (foot?.hits(z) ?? false) || texts.any((x) => x.place.hits(z)) || pictures.any((x) => x.place.hits(z))) return null;
    }
    if (!plain) _wordMark(t, texts, marks, grounds, readings, rail, r);

    final buttons = ScribbleSpec.buttonsAt(rail);
    if (math.max(foot?.bounds.bottom ?? 0, buttons?.bounds.bottom ?? 0) > H - page.floor) return null;
    if (pictures.any((x) => (buttons?.hits(x.place) ?? false) || readings.any(x.place.hits))) return null;
    final fixed = [
      ...readings,
      ?buttons,
      ?foot,
      ?cue,
      ...solid,
      for (final x in texts) x.place.grow(W * 0.012, x.place.size.height * ScribbleConfig.aroundText),
      // And what will stand over the words.
      if (page.above > 0)
        for (final x in texts.cast<SpecText>())
          if (!x.title) _over(x.place, page.above),
      for (final x in marks) x.place,
      for (final k in page.keepOut) Turned.rect(k),
    ];
    final adorned = plain && s.tags.isEmpty ? const <SpecDrawing>[] : _adorn(t, fixed, pictures.cast(), art, used);
    final free = W * H - boxes.fold(0.0, (a, b) => a + b.area) - texts.fold(0.0, (a, x) => a + x.place.area);
    double inked(Iterable<SpecDrawing> l) => l.fold(0, (a, d) => a + d.place.area * lib.byId[d.id]!.weight);
    final keep = [...adorned];
    while (keep.isNotEmpty && inked([...pictures.cast(), ...keep]) > free * ScribbleConfig.mostInk) {
      keep.removeLast();
    }
    // Alone it would be the answer.
    if (![...pictures.cast<SpecDrawing>(), ...keep].any((d) => !d.hint && _drawn(lib.byId[d.id]!))) keep.removeWhere((d) => d.hint);
    return made([...grounds, ...pictures, ...keep, ...texts, ...marks]);
  }

  /// The [i]th line of the [box].
  Turned _strip(Turned box, int i) {
    final h = box.size.height / stack.length, y = (i - (stack.length - 1) / 2) * h;
    return Turned(box.center + Offset(-math.sin(box.angle) * y, math.cos(box.angle) * y), Size(box.size.width, h), box.angle);
  }

  /// The paper [high] over [p].
  static Turned _over(Turned p, double high) {
    final y = -(p.size.height + high) / 2;
    return Turned(p.center + Offset(-math.sin(p.angle) * y, math.cos(p.angle) * y), Size(p.size.width, high), p.angle);
  }

  static const _framing = {
    'sticky', 'card', 'torn', 'receipt', 'graph', 'board', 'sign', 'window', 'cloudy', 'thought', 'bubble', 'bubble2',
    'boxed', 'double', 'brackets', 'bar', 'bar2', 'quotes', 'photo', 'banner', 'shout', 'tapebox', //
  };

  /// A line, a ring or a highlighter at one word of the sentence.
  void _wordMark(ScribbleTemplate t, List<SpecPart> texts, List<SpecPart> marks, List<SpecPart> grounds, List<Turned> readings, Turned? rail, Mulberry32 r) {
    final row = t.rows.where((x) => x.type == 'body').firstOrNull;
    if (row == null || row.marks.isEmpty) return;
    final kind = r.pick(row.marks);
    final words = <(SpecText, int, int)>[];
    for (final x in texts.cast<SpecText>()) {
      if (x.title) continue;
      for (final m in RegExp(r'[^\s.,!?:;…«»"“”「」、。！？—()،؟]+').allMatches(x.text)) {
        // Small words are not worth a mark.
        if (m.end - m.start < (face.square ? 2 : face.rtl ? 3 : 4)) continue;
        if (m.group(0)!.contains('\u200D')) continue;
        words.add((x, m.start, m.end));
      }
    }
    for (final (x, a, b) in r.shuffled(words).take(6)) {
      final p = layoutText(x);
      final boxes = p.getBoxesForSelection(TextSelection(baseOffset: a, extentOffset: b));
      if (boxes.isEmpty) continue;
      final from = boxes.map((q) => q.left).reduce(math.min), to = boxes.map((q) => q.right).reduce(math.max);
      final mid = (from + to) / 2 - p.width / 2, u = x.size;
      final c = math.cos(x.place.angle), n = math.sin(x.place.angle);
      Turned at(double dy, double w, double h) =>
          Turned(x.place.center + Offset(mid * c - dy * n, mid * n + dy * c), Size(w, h), x.place.angle);
      final w = to - from, own = hash32([seed, a, b]);
      final place = switch (kind) {
        'ring' => at(0, w + u * 0.62, u * 1.42),
        'highlight' => at(-u * 0.04, w + u * 0.3, u * 1.12),
        _ => at(u * 0.56, w + u * 0.12, u * 0.2),
      };
      // It must fit its word, and touch nothing else.
      if (readings.any(place.hits) || (rail != null && place.hits(rail))) continue;
      if (kind != 'highlight' && texts.any((o) => !identical(o, x) && o.place.grow(0, -o.place.size.height * 0.16).hits(place))) continue;
      if (kind == 'ring') {
        final line = x.text;
        if (a > 0 && line[a - 1] != ' ' || b < line.length && line[b] != ' ') continue;
      }
      if (kind == 'highlight') {
        grounds.add(SpecSketch(place, 'swash', ink: write, seed: own, unit: u, paper: highlighter));
      } else {
        marks.add(SpecSketch(place, kind, ink: x.ink == accent ? second : accent, seed: own, unit: u));
      }
      return;
    }
  }

  // ------------------------------------------------------------- adornments

  List<SpecDrawing> _adorn(ScribbleTemplate t, List<Turned> fixed, List<SpecDrawing> mains, Mulberry32 r, Set<String> used) {
    final quiet = s.mood == 'poetic' || s.mood == 'serious' || const {'haiku', 'poem', 'proverb'}.contains(s.kind);
    final formal = const {'email', 'sign'}.contains(s.kind);
    var budget = t.detailed ? 2 + r.below(4) : 1 + r.below(3);
    if (quiet) budget = math.min(budget, 1 + r.below(2));
    if (formal) budget = math.min(budget, 1);
    if (t.decor case final d?) budget = math.min(budget, d);
    final out = <SpecDrawing>[];

    bool clear(Turned p, {required bool cover, required bool edge}) {
      if (!edge) {
        final m = W * ScribbleConfig.edge;
        if (!Rect.fromLTRB(m, m, W - m, H - m).containsRect(p.bounds)) return false;
      }
      if (fixed.any(p.hits)) return false;
      for (final d in [...mains, ...out]) {
        final a = lib.byId[d.id]!;
        if (a.isFlag || !a.overlap || !cover || d.adornment) {
          if (p.grow(W * 0.008).hits(d.place)) return false;
        } else if (p.under(d.place) > ScribbleConfig.adornmentOver) {
          return false;
        }
      }
      return true;
    }

    // A named country brings its flag.
    final flags = [
      for (final a in lib.art)
        if (a.isFlag && allowed(a) && a.tags.any((t) => s.tags.contains(t) && t != 'flag' && t != 'country' && !_broad.contains(t) && !s.topics.contains(t))) a,
    ];
    if (flags.isNotEmpty) {
      final a = r.pick(flags);
      final p = _spot(a, r, clear, [...fixed, ...mains.map((d) => d.place)], tries: 40, from: 0.12, to: 0.2);
      if (p != null) out.add(SpecDrawing(p, a.id, ink: write, adornment: true));
    }

    // What is asked for, as one picture among others. It comes first here, so
    // that it finds a place.
    if (page.pictures) {
      final shows = picturesOf(s, lib);
      if (shows.isNotEmpty) {
        final a = r.pick(shows);
        used.addAll([for (final x in shows) x.id]);
        final p = _spot(a, r, clear, [...fixed, ...mains.map((d) => d.place)], tries: 90, from: 0.15, to: 0.3);
        if (p != null) out.insert(0, SpecDrawing(p, a.id, ink: r.pick([second, write, accent]), flipX: a.mirror && r.chance(0.5), adornment: true, hint: true));
      }
    }

    final pool = [
      for (final a in lib.art)
        if (allowed(a) && !used.contains(a.id) && (a.role == 'adornment' && a.kind != 'frame' || _small(a)))
          if (quiet
              ? a.tags.contains('nature') || a.tags.contains('landscape') || s.tags.any((t) => !_broad.contains(t) && a.tags.contains(t))
              : formal
              ? a.tags.contains('office') || a.tags.contains('paperclip') || a.kind == 'mark' || a.id == 'tape'
              : _inMood(a))
            a,
    ];
    double weight(ScribbleArt a) {
      var w = a.kind == 'landscape' ? (quiet ? 2.0 : 0.35) : a.anchor == 'any' ? 1.0 : 0.9;
      if (s.tags.any((t) => !_broad.contains(t) && a.tags.contains(t))) w *= 3.5;
      if (s.topics.any(a.tags.contains)) w *= 1.8;
      return w;
    }

    var corners = 0;
    for (var i = 0; i < budget && pool.isNotEmpty; i++) {
      final a = r.weighted(pool, weight);
      pool.remove(a);
      final flat = a.anchor == 'corner' || a.anchor == 'edge';
      if (flat && corners >= 1) continue;
      final others = [...fixed, ...mains.map((d) => d.place), ...out.map((d) => d.place)];
      final colour = a.role == 'main' ? r.pick([second, write, accent]) : r.pick(quiet ? [_pencil, second] : [accent, second, second, write, _pencil]);
      if (flat) {
        final d = _cornered(a, r, colour, (p) => clear(p, cover: false, edge: true));
        if (d != null) {
          out.add(d);
          corners++;
        }
        continue;
      }
      final p = _spot(a, r, clear, others);
      if (p == null) continue;
      final over = mains.any((d) => d.place.hits(p));
      out.add(SpecDrawing(p, a.id, ink: colour, flipX: a.mirror && r.chance(0.5), over: over, adornment: true));
    }
    return out;
  }

  /// A thing, not a flourish at the page's edge.
  static bool _drawn(ScribbleArt a) => a.kind != 'mark' && a.anchor != 'corner' && a.anchor != 'edge' && !a.isFlag;

  /// Main drawings that also do as a little doodle at the side.
  bool _small(ScribbleArt a) =>
      a.role == 'main' && a.kind == 'main' && a.minSize <= 0.24 && s.tags.any((t) => !_broad.contains(t) && a.tags.contains(t));

  /// The emptiest of the places tried for [a].
  Turned? _spot(
    ScribbleArt a,
    Mulberry32 r,
    bool Function(Turned, {required bool cover, required bool edge}) clear,
    List<Turned> others, {
    int tries = 24,
    double? from,
    double? to,
  }) {
    Turned? best;
    var room = -1.0;
    for (var i = 0; i < tries; i++) {
      final least = from ?? (a.role == 'main' ? math.max(0.16, a.minSize) : math.max(0.075, a.minSize * 0.8)), most = to ?? math.min(a.role == 'main' ? 0.24 : 0.2, a.maxSize);
      final shrink = 1 - (a.role == 'main' ? 0.15 : 0.35) * i / tries;
      final w = W * r.between(least, math.max(least, most)) * shrink;
      final size = Size(w, w / a.aspect);
      final turn = r.between(-1, 1) * math.min(a.rotate, a.isFlag ? 5 : 14) * _rad;
      final p = Turned(Offset(r.between(0.03, 0.97) * W, r.between(0.03, 0.97) * H), size, turn);
      if (!clear(p, cover: a.overlap && !a.isFlag, edge: false)) continue;
      var near = double.infinity;
      for (final o in others) {
        near = math.min(near, (o.bounds.shortestSide / 2 + (o.center - p.center).distance));
      }
      final score = near * r.between(0.75, 1.25);
      if (score > room) {
        room = score;
        best = p;
      }
    }
    return best;
  }

  /// A drawing that belongs in a corner or at an edge, flush with it.
  SpecDrawing? _cornered(ScribbleArt a, Mulberry32 r, Color ink, bool Function(Turned) clear) {
    final corner = a.anchor == 'corner';
    final where = corner ? const ['tl', 'tr', 'bl', 'br'] : (a.corners.isEmpty ? const ['bl', 'br'] : a.corners);
    for (final c in r.shuffled(where)) {
      for (final f in const [1.0, 0.8, 0.66]) {
        final w = W * math.min(a.size, corner ? 0.26 : 0.6) * f, h = w / a.aspect;
        final inset = corner || a.bleed ? 0.0 : W * ScribbleConfig.edge;
        final left = c.endsWith('l') ? inset : W - inset - w, top = c.startsWith('t') ? inset : H - inset - h;
        final p = Turned.rect(Rect.fromLTWH(left, top, w, h));
        if (!clear(p)) continue;
        return SpecDrawing(p, a.id, ink: ink, adornment: true, flipX: corner && c.endsWith('r'), flipY: corner && c.startsWith('b'));
      }
    }
    return null;
  }
}

extension on Rect {
  bool containsRect(Rect r) => r.left >= left && r.top >= top && r.right <= right && r.bottom <= bottom;
}
