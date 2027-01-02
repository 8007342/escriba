/// Shape comparison of a whole written word at letter scale (pure Dart).
///
/// The 64² grid of single glyphs is too coarse for a word: letters shrink
/// to a few pixels, a short stroke looks like a dot, and the tolerance
/// covers half a letter. Here one em is always [kWordEm] pixels, however
/// long the word is, and the learner's ink is aligned elastically along the
/// line: a hand never spaces its letters exactly like the font, and that
/// must not count against their shapes.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'arabic_dots.dart';
import 'config.dart';
import 'detail.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'reference_mask.dart' show dotsInComponent;

/// Pixels per em of a word raster.
const double kWordEm = 64;

/// Resolution factor of the mask the dots are recognised on.
const int kWordHiRes = 3;

/// A group of dots of one letter-sized place in the reference word.
class WordDots {
  WordDots(this.centre, this.count, this.above);
  final P2 centre;
  final int count;

  /// Above the letters' middle (ت ن) rather than under them (ب ي).
  final bool above;
}

typedef _OwnDots = ({List<int> pixels, P2 centre, int count, bool above});

/// A word rendered from the style font, prepared for comparison. Its
/// coordinates are word pixels ([kWordEm] per em) with the text's centre at
/// [centreX] and its baseline at [baselineY].
class WordReference {
  WordReference._({
    required this.word,
    required this.centreX,
    required this.baselineY,
    required this.skeleton,
    required this.points,
    required this.dt,
    required this.lines,
    required this.dots,
    required this.dotsPlaced,
    required this.marks,
    required this.bounds,
  });

  /// Builds the reference from a mask rendered at [kWordHiRes]× resolution.
  /// [owner]: the [letterTint] of the letter each of its pixels belongs to.
  factory WordReference.fromMask(String word, Mask hi, {required double centreX, required double baselineY, Uint8List? owner}) {
    const f = kWordHiRes;
    final body = hi.copy();
    var comps = connectedComponents(hi);
    final singles = <(P2, int)>[];
    final marks = <P2>[];
    const em = kWordEm * f;
    final own = owner == null ? null : _lettersDots(word, hi, owner);
    for (final d in own ?? const <_OwnDots>[]) {
      for (final i in d.pixels) {
        // With the soft edge between two colours.
        for (final j in [i, i - 1, i + 1, i - hi.width, i + hi.width]) {
          if (j >= 0 && j < body.data.length) body.data[j] = 0;
        }
      }
    }
    if (own != null) comps = [for (final c in connectedComponents(body)) if (c.length > 20) c];
    for (final c in comps) {
      final pts = [for (final i in c) P2(i % hi.width + 0.5, i ~/ hi.width + 0.5)];
      final b = Bounds.of(pts)!;
      final extent = math.max(b.width, b.height) + 1;
      if (extent > 0.42 * em || comps.length < 2 && own == null) continue;
      final r = _thickness(c, hi.width, b);
      final minor = math.min(b.width, b.height) + 1;
      final centre = P2(b.centerX / f, b.centerY / f);
      // A dot group is compact: about as thin as its thickest part. A hamza
      // or a madda is a small line, written like any other part.
      final low = centre.y > baselineY - 0.2 * kWordEm && centre.y < baselineY + 0.02 * kWordEm && extent > 0.2 * em;
      if (own == null && !low && minor <= 4.4 * r && c.length >= 0.42 * (b.width + 1) * (b.height + 1)) {
        singles.add((centre, dotsInComponent(pts)));
        for (final i in c) {
          body.data[i] = 0;
        }
      } else {
        marks.add(centre);
      }
    }
    final skeleton = zhangSuenThin(downsample(body, f));
    final whole = body.isEmpty ? zhangSuenThin(downsample(hi, f)) : skeleton;
    final lines = [
      for (final l in traceSkeleton(whole))
        if (l.length > 1) smoothPolyline(l),
    ];
    final bounds = whole.bounds;
    final mid = bounds == null ? baselineY : _median([for (final p in whole.points) p.y]);
    final (dots, placed) = own != null
        ? ([for (final d in own) WordDots(d.centre * (1 / f), d.count, d.above)], true)
        : _spelledDots(word, _groupDots(singles, mid));
    return WordReference._(
      word: word,
      centreX: centreX,
      baselineY: baselineY,
      skeleton: whole,
      points: whole.points,
      dt: distanceTransform(whole),
      lines: lines,
      dots: dots,
      dotsPlaced: placed,
      marks: marks,
      bounds: bounds,
    );
  }

  final String word;
  final double centreX;
  final double baselineY;

  /// Centreline of the letters without their dots.
  final Mask skeleton;
  final List<P2> points;
  final Float64List dt;
  final List<List<P2>> lines;
  final List<WordDots> dots;

  /// Every dotted letter has its own entry in [dots], in its place. False
  /// when the font's dots could not be told apart: [dots] then only has
  /// one entry per letter with the right counts, at approximate places.
  final bool dotsPlaced;

  /// Small parts that are not dots (hamza, madda, a tick).
  final List<P2> marks;
  final Bounds? bounds;

  late final bool arabic = isArabic(word);
  bool get isEmpty => bounds == null;
  int get dotCount => dots.fold(0, (n, d) => n + d.count);

  static List<WordDots> _groupDots(List<(P2, int)> singles, double mid) {
    final left = [...singles];
    final out = <WordDots>[];
    while (left.isNotEmpty) {
      final group = [left.removeLast()];
      for (var grew = true; grew;) {
        grew = false;
        for (var i = left.length - 1; i >= 0; i--) {
          if (group.any((g) => g.$1.distanceTo(left[i].$1) < 0.22 * kWordEm)) {
            group.add(left.removeAt(i));
            grew = true;
          }
        }
      }
      final c = centroid(group.map((g) => g.$1));
      out.add(WordDots(c, group.fold(0, (n, g) => n + g.$2), c.y < mid));
    }
    return out;
  }

  /// The rendered dot [groups] with the counts the spelling of an Arabic
  /// [word] gives them (right to left, above and below apart).
  static (List<WordDots>, bool) _spelledDots(String word, List<WordDots> groups) {
    if (!isArabic(word)) return (groups, true);
    final out = <WordDots>[];
    var placed = true;
    for (final above in const [true, false]) {
      final want = [
        for (final r in word.runes)
          if (kArabicDots[String.fromCharCode(r)] case (final n, final a) when a == above) n,
      ];
      final have = groups.where((g) => g.above == above).toList()..sort((a, b) => b.centre.x.compareTo(a.centre.x));
      if (have.length == want.length) {
        out.addAll([for (final (i, n) in want.indexed) WordDots(have[i].centre, n, above)]);
        continue;
      }
      placed = false;
      final near = have.isNotEmpty ? have : groups;
      for (final (i, n) in want.indexed) {
        if (near.isEmpty) {
          out.add(WordDots(const P2(0, 0), n, above));
        } else {
          out.add(WordDots(near[math.min(i, near.length - 1)].centre, n, above));
        }
      }
    }
    return (out, placed);
  }

  /// The dots of each dotted letter of [word], in hi-res pixels, by whose ink
  /// they are (null: some letter's dots are not to be seen by themselves).
  static List<_OwnDots>? _lettersDots(String word, Mask hi, Uint8List owner) {
    const em = kWordEm * kWordHiRes;
    final runes = word.runes.toList(), parts = <int, List<(List<int>, Bounds)>>{};
    for (var tint = 1; tint <= 7; tint++) {
      if (tint > runes.length) break;
      final own = Mask(hi.width, hi.height);
      for (var i = 0; i < owner.length; i++) {
        if (owner[i] == tint) own.data[i] = 1;
      }
      parts[tint] = [
        for (final c in connectedComponents(own))
          if (c.length > 20) (c, Bounds.of([for (final i in c) P2(i % hi.width + 0.5, i ~/ hi.width + 0.5)])!),
      ];
    }
    final out = <_OwnDots>[];
    final taken = <int>{};
    for (final (at, r) in runes.indexed) {
      final want = kArabicDots[String.fromCharCode(r)];
      if (want == null) continue;
      final (n, above) = want;
      final all = parts[letterTint(at)]!;
      // The dots are the outermost small solid parts on their side. In a long
      // word two letters share a colour: theirs comes first, from the right.
      final twins = [for (var i = letterTint(at) - 1; i < runes.length; i += 7) if (kArabicDots.containsKey(String.fromCharCode(runes[i]))) i];
      final small = [
        for (final (i, (c, b)) in all.indexed)
          if (!taken.contains(letterTint(at) * 1000 + i) && math.max(b.width, b.height) + 1 <= 0.42 * em && math.min(b.width, b.height) + 1 <= 4.4 * _thickness(c, hi.width, b) && c.length >= 0.42 * (b.width + 1) * (b.height + 1)) i,
      ]..sort((i, j) => all[i].$2.centerY.compareTo(all[j].$2.centerY) * (above ? 1 : -1));
      if (twins.length > 1) small.sort((i, j) => all[j].$2.centerX.compareTo(all[i].$2.centerX));
      final pixels = <int>[];
      var count = 0, used = 0;
      for (final i in small) {
        if (count >= n || used == n || all.length - used < 2) break;
        final c = all[i].$1;
        count += dotsInComponent([for (final i in c) P2(i % hi.width + 0.5, i ~/ hi.width + 0.5)]);
        pixels.addAll(c);
        taken.add(letterTint(at) * 1000 + i);
        used++;
      }
      if (pixels.isEmpty) return null;
      final b = Bounds.of([for (final i in pixels) P2(i % hi.width + 0.5, i ~/ hi.width + 0.5)])!;
      out.add((pixels: pixels, centre: P2(b.centerX, b.centerY), count: n, above: above));
    }
    return out;
  }

  static double _median(List<double> v) {
    if (v.isEmpty) return 0;
    v.sort();
    return v[v.length ~/ 2];
  }

  /// Radius of the thickest place of a component (its pixels, row-major in
  /// a mask [width] wide, with bounds [b]).
  static double _thickness(List<int> pixels, int width, Bounds b) {
    final x0 = b.minX.floor() - 1, y0 = b.minY.floor() - 1;
    final w = b.maxX.floor() - x0 + 2, h = b.maxY.floor() - y0 + 2;
    final outside = Mask(w, h);
    outside.data.fillRange(0, w * h, 1);
    final own = [for (final i in pixels) (i ~/ width - y0) * w + i % width - x0];
    for (final i in own) {
      outside.data[i] = 0;
    }
    final dt = distanceTransform(outside);
    return own.fold(0.0, (r, i) => math.max(r, dt[i]));
  }
}

/// The dots the learner wrote against the reference's.
enum DotVerdict { ok, missing, extra }

/// One stretch of the line: how well ink and model agree there.
class WordWindow {
  const WordWindow(this.x, this.dx, this.dy, this.match, this.coverage, this.extraInk);

  /// Centre in the reference.
  final double x;

  /// Where the ink sits relative to the model.
  final double dx, dy;
  final double match, coverage, extraInk;
}

/// The comparison of an attempt with a [WordReference].
class WordComparison {
  WordComparison._(this.ref, this._fit, this.windows, this.dots, this.extent, this.sizeRatio, this.aspectRatio,
      this.offset, this._ink, this._inkDt, this._dotStrokes, this._dotAt);

  static WordComparison? of(List<GradingStroke> strokes, GradingFrame frame, WordReference ref, Stage0Thresholds t) {
    final rb = ref.bounds;
    if (rb == null || frame.unit <= 0) return null;
    final k = kWordEm / frame.unit;
    P2 place(GPoint p) => P2((p.x - frame.box.centerX) * k + ref.centreX, (p.y - frame.baselineY) * k + ref.baselineY);
    final raw = [
      for (final s in strokes)
        if (s.points.isNotEmpty) [for (final p in s.points) place(p)],
    ];
    final all = Bounds.of(raw.expand((s) => s));
    if (all == null) return null;

    // Size: a provisional scale from the width tells dots from letters,
    // then the letters are fitted onto the model's (each axis on its own,
    // within the freedom a hand has).
    final k0 = _scale(rb.width, all.width);
    bool small(List<P2> s) {
      final b = Bounds.of(s)!;
      return math.max(b.width, b.height) * k0 <= _maxDot;
    }

    final separateDots = t.requireDots;
    final bodyish = separateDots ? raw.where((s) => !small(s)).toList() : raw;
    _Fit fitOf(List<List<P2>> letters) {
      final ib = Bounds.of((letters.isEmpty ? raw : letters).expand((s) => s))!;
      final sx = _scale(rb.width, ib.width);
      final sy = _scale(rb.height, ib.height).clamp(sx / 1.5, sx * 1.5);
      return _Fit(P2(ib.centerX, ib.centerY), P2(rb.centerX, rb.centerY), sx, sy, frame, ref, k);
    }

    List<List<P2>> apply(_Fit f) => [
      for (final s in raw) [for (final p in s) f.map(p)],
    ];
    var fit = fitOf(bodyish);
    var fitted = apply(fit);
    if (separateDots) {
      // Now a hamza or a short piece of a letter can be told from a dot:
      // fit again on everything that is a letter.
      final dot = _pieces(fitted, [for (final s in fitted) _isDot(s, ref)], ref);
      fit = fitOf([
        for (final (i, s) in raw.indexed)
          if (!dot[i]) s,
      ]);
      fitted = apply(fit);
    }
    final sx = fit.sx, sy = fit.sy;
    final ib = Bounds.of([for (final s in fitted) ...s])!;
    final letters = Bounds.of([
      for (final (i, s) in raw.indexed)
        if (!separateDots || !_isDot(fitted[i], ref)) ...s,
    ]) ?? ib;

    var isDot = _pieces(fitted, [for (final s in fitted) separateDots && _isDot(s, ref)], ref);
    late List<List<P2>> ink;
    late Float64List inkDt;
    var windows = const <WordWindow>[];
    // Aligned, a dot written beside its place and a short piece of a letter
    // are told apart by where they really are: sort them again, once.
    for (var pass = 0; pass < 2; pass++) {
      ink = [
        for (final (i, s) in fitted.indexed)
          if (!isDot[i]) _dense(s),
      ];
      inkDt = distanceTransform(
        rasterizeStrokes(ink, penWidth: 1.5, size: ref.skeleton.width, height: ref.skeleton.height),
      );
      windows = _align(ref, [for (final s in ink) ...s], inkDt, t);
      if (!separateDots || pass > 0) break;
      final there = [for (final s in fitted) _unshift(s, windows)];
      final again = _pieces(there, [for (final s in there) _isDot(s, ref)], ref);
      if (Iterable<int>.generate(again.length).every((i) => again[i] == isDot[i])) break;
      isDot = again;
    }
    final dotStrokes = [
      for (final (i, s) in fitted.indexed)
        if (isDot[i]) _unshift(s, windows),
    ];
    return WordComparison._(
      ref,
      fit,
      windows,
      separateDots ? _checkDots(dotStrokes, ref) : DotVerdict.ok,
      (all.width + 1) / (rb.width + 1),
      1 / sx,
      sy / sx,
      P2((letters.centerX - rb.centerX) / kWordEm, (letters.maxY - rb.maxY) / kWordEm),
      ink,
      inkDt,
      dotStrokes,
      [for (final (i, _) in fitted.indexed) if (isDot[i]) i],
    );
  }

  final WordReference ref;
  final _Fit _fit;
  final List<WordWindow> windows;
  final DotVerdict dots;

  /// Ink width over the model's, as written.
  final double extent;

  /// Written size over the model's, and height over width against it.
  final double sizeRatio, aspectRatio;

  /// Written centre (x) and bottom (y) against the model's, in em.
  final P2 offset;
  final List<List<P2>> _ink;
  final Float64List _inkDt;

  /// The learner's dots, where the model has them.
  final List<List<P2>> _dotStrokes;

  /// Which of the written strokes (without empty ones) they are.
  final List<int> _dotAt;

  double _mean(double Function(WordWindow) f) =>
      windows.isEmpty ? 0 : windows.fold(0.0, (a, w) => a + f(w)) / windows.length;
  double _min(double Function(WordWindow) f) => windows.isEmpty ? 0 : windows.map(f).reduce(math.min);

  double get match => _mean((w) => w.match);
  double get coverage => _mean((w) => w.coverage);
  double get extraInk => _mean((w) => w.extraInk);
  double get worst => _min((w) => w.match);
  double get worstCoverage => _min((w) => w.coverage);

  /// Every stretch of the word reads like the model.
  bool passes(Stage0Thresholds t) =>
      dots == DotVerdict.ok && match >= t.matchThreshold && worst >= t.wordWindowMatch && worstCoverage >= t.wordWindowCoverage;

  /// The learner's ink (canvas) and the model's parts (placed on the ink)
  /// that do not agree, in the stretches that fail.
  ({List<List<P2>> extra, List<List<P2>> missing}) departures(Stage0Thresholds t) {
    WordWindow near(double x) => _near(windows, x);
    if (windows.isEmpty) return (extra: const [], missing: const []);
    final tol = t.tolerance + 1.5;
    final extra = <List<P2>>[], missing = <List<P2>>[];
    for (final s in _ink) {
      _runs(s, (p) {
        final w = near(p.x);
        return _at(ref.dt, ref.skeleton, p.x - w.dx, p.y - w.dy) > tol;
      }, (r) => extra.add([for (final p in r) _fit.toCanvas(p)]));
    }
    for (final l in ref.lines) {
      P2 onInk(P2 q) {
        final w = near(q.x);
        return P2(q.x + w.dx, q.y + w.dy);
      }

      _runs(l, (q) {
        final p = onInk(q);
        return _at(_inkDt, ref.skeleton, p.x, p.y) > tol;
      }, (r) => missing.add([for (final q in r) _fit.toCanvas(onInk(q))]));
    }
    return (extra: extra, missing: missing);
  }

  /// The stretches that fail, side by side ones as one, a quarter of a letter
  /// wider on each side because the alignment drifts.
  List<InkStretch> stretches(Stage0Thresholds t) {
    final out = <InkStretch>[];
    (double, double, double)? open;
    void close() {
      final o = open;
      if (o == null) return;
      open = null;
      final a = _fit.toCanvas(P2(o.$1, 0)).x, b = _fit.toCanvas(P2(o.$2, 0)).x;
      final x0 = math.min(a, b), x1 = math.max(a, b);
      out.add(InkStretch(x0, x1, [
        for (final s in _ink) for (final r in clipX([for (final p in s) _fit.toCanvas(p)], x0, x1)) if (r.length > 1) r,
      ], o.$3));
    }

    const half = 0.5 * 0.25 * kWordEm + 0.15 * kWordEm;
    for (final w in windows) {
      if (w.match >= t.wordWindowMatch && w.coverage >= t.wordWindowCoverage) {
        close();
        continue;
      }
      final x = w.x + w.dx;
      open = (open?.$1 ?? x - half, x + half, math.min(open?.$3 ?? 1, w.match));
    }
    close();
    return out;
  }

  /// What is wrong with the dots (null: nothing, or it cannot be told).
  DotDetail? dotDetail() {
    if (dots == DotVerdict.ok) return null;
    P2 canvas(P2 p) {
      final w = _near(windows, p.x);
      return _fit.toCanvas(P2(p.x + w.dx, p.y + w.dy));
    }

    final written = [for (final s in _dotStrokes) (centroid(s), _countOf(s, ref))];
    final low = written.fold(0, (a, w) => a + w.$2.$1), high = written.fold(0, (a, w) => a + w.$2.$2);
    final want = ref.dotCount;
    final fault = high < want ? DotFault.missing : low > want ? DotFault.extra : DotFault.misplaced;
    if (!ref.dotsPlaced || windows.isEmpty) {
      return fault == DotFault.misplaced ? null : DotDetail(fault: fault, want: want, have: fault == DotFault.missing ? high : low, single: false);
    }
    // One dash may stand for a whole group.
    final wanted = [for (final d in ref.dots) (d.centre, d.count)];
    final each = [
      for (final (c, n) in written)
        for (var i = 0; i < n.$1; i++) c + P2(i * 0.01, 0),
    ];
    final diff = compareDots(wanted, each, 0.45 * kWordEm);
    // Of one place that is short of dots or has too many, the numbers.
    final at = ref.dots.isEmpty
        ? null
        : fault == DotFault.extra
        ? (diff.extra.isEmpty ? null : ref.dots.reduce((a, b) => a.centre.distanceTo(diff.extra.first) < b.centre.distanceTo(diff.extra.first) ? a : b))
        : (diff.missing.length == 1 ? ref.dots.firstWhere((d) => d.centre == diff.missing.first) : null);
    final here = at == null ? 0 : each.where((p) => p.distanceTo(at.centre) <= 0.45 * kWordEm).length;
    return DotDetail(
      fault: fault,
      want: at?.count ?? want,
      have: at == null ? (fault == DotFault.missing ? high : low) : here,
      above: at?.above,
      places: [for (final p in fault == DotFault.extra ? diff.extra : diff.missing) canvas(p)],
      radius: 0.2 * kWordEm / _fit.sx / _fit.k,
      single: false,
    );
  }

  /// Where the dots of each Arabic letter are and where they belong (canvas).
  List<MarkPlace> get markPlaces {
    if (!ref.arabic || !ref.dotsPlaced) return const [];
    P2 canvas(P2 p) {
      final w = _near(windows, p.x);
      return _fit.toCanvas(P2(p.x + w.dx, p.y + w.dy));
    }

    final own = <WordDots, List<List<P2>>>{};
    final (sides, _) = _bySide(_dotStrokes, ref);
    for (final MapEntry(key: above, value: side) in sides.entries) {
      final want = _wantOn(ref, above), shares = _shareOut(side, want);
      if (shares != null) {
        for (final (i, s) in shares.indexed) {
          own[want[i]] = s;
        }
        continue;
      }
      for (final s in side) {
        final c = centroid(s);
        (own[want.reduce((a, b) => _reach(c, a) <= _reach(c, b) ? a : b)] ??= []).add(s);
      }
    }
    // Too far from every place to be taken for its dots: they are those of the
    // nearest letter that has none.
    final bare = [for (final d in ref.dots) if (!own.containsKey(d)) d];
    for (final s in _dotStrokes) {
      if (bare.isEmpty || sides.values.any((l) => l.any((o) => identical(o, s)))) continue;
      final c = centroid(s), near = bare.reduce((a, b) => _reach(c, a) <= _reach(c, b) ? a : b);
      if (_reach(c, near) < kWordEm) (own[near] ??= []).add(s);
    }
    return [
      for (final MapEntry(key: d, value: dots) in own.entries)
        if (centroid([for (final s in dots) centroid(s)]) case final at)
          MarkPlace(canvas(at), canvas(d.centre), (at - d.centre) * (1 / kWordEm), above: d.above, strokes: {
            for (final (i, s) in _dotStrokes.indexed)
              if (dots.any((o) => identical(o, s))) _dotAt[i],
          }),
    ];
  }

  /// The ink of the stretch around [x] (in the reference), as it was fitted.
  List<List<P2>> inkAround(double x, double half) {
    final w = _near(windows, x), out = <List<P2>>[];
    for (final s in _ink) {
      _runs(s, (p) => (p.x - w.dx - x).abs() <= half, out.add);
    }
    return out;
  }

  /// The model's lines at the ink's size and place (canvas).
  List<List<P2>> get modelOnInk => [
    for (final l in ref.lines) [for (final q in l) _fit.toCanvas(q)],
  ];

  static WordWindow _near(List<WordWindow> windows, double x) =>
      windows.reduce((a, b) => (a.x - x).abs() <= (b.x - x).abs() ? a : b);

  /// [s] moved to where the model has it (without the drift of the letters
  /// around it).
  static List<P2> _unshift(List<P2> s, List<WordWindow> windows) {
    if (windows.isEmpty) return s;
    final w = _near(windows, centroid(s).x);
    return [for (final p in s) P2(p.x - w.dx, p.y - w.dy)];
  }

  static void _runs(List<P2> pts, bool Function(P2) far, void Function(List<P2>) add) {
    var run = <P2>[];
    void close() {
      if (run.length > 1 && pathLength(run) >= 4) add(run);
      run = [];
    }

    for (final p in pts) {
      if (far(p)) {
        run.add(p);
      } else {
        close();
      }
    }
    close();
  }

  // ---------------------------------------------------------------- dots

  /// Longest extent (word pixels) of a stroke standing for dots.
  static const _maxDot = DotSizes.most * kWordEm;

  static double _extentOf(List<P2> s) {
    final b = Bounds.of(s)!;
    return math.max(b.width, b.height);
  }

  static double _distanceToDots(P2 c, WordReference ref) =>
      ref.dots.fold(double.infinity, (a, d) => math.min(a, d.centre.distanceTo(c)));

  /// Whether a stroke is a dot (or a dash for two or three) rather than a
  /// short part of a letter or a hamza.
  static bool _isDot(List<P2> s, WordReference ref) {
    final e = _extentOf(s);
    if (e > _maxDot) return false;
    final c = centroid(s);
    final toDots = _distanceToDots(c, ref);
    final toMark = ref.marks.fold(double.infinity, (a, m) => math.min(a, m.distanceTo(c)));
    // No piece of a letter is as small as a tap, wherever it is; a hamza may be
    // written in such pieces.
    if (ref.arabic && e <= DotSizes.tap * kWordEm) return toMark > 0.2 * kWordEm || toDots < toMark;
    if (toMark < toDots && toMark < 0.4 * kWordEm) return false;
    // Nor is a hook a dot where the word has a hamza and no dots (رأس).
    if (ref.arabic && ref.dots.isEmpty && ref.marks.isNotEmpty && pathLength(s) > 1.4 * e) return false;
    final onLetters = s.fold(0.0, (a, p) => a + math.min(20.0, _at(ref.dt, ref.skeleton, p.x, p.y))) / s.length;
    if (e <= 0.19 * kWordEm) {
      return onLetters > 2.5 && (onLetters > 6 || toDots < 0.3 * kWordEm || e < 0.06 * kWordEm || !ref.dotsPlaced);
    }
    return toDots < 0.35 * kWordEm && onLetters > (ref.arabic ? 3 : 4);
  }

  /// [isDot] without the pieces of an Arabic letter, when there are more dots
  /// than the word has: a hand that lifts at every joint leaves some as small
  /// as a tap, on the letter and next to its other strokes. Or it is the hamza.
  static List<bool> _pieces(List<List<P2>> strokes, List<bool> isDot, WordReference ref) {
    if (!ref.arabic) return isDot;
    final out = [...isDot];
    var have = 0;
    final doubtful = <(double, int)>[];
    for (final (i, s) in strokes.indexed) {
      if (!out[i]) continue;
      have += _countOf(s, ref).$1;
      final off = s.fold(0.0, (a, p) => a + math.min(20.0, _at(ref.dt, ref.skeleton, p.x, p.y))) / s.length;
      // A tap is a dot, and so is a circle.
      final e = _extentOf(s) / kWordEm;
      if (e < 0.05 || isCircle(s, kWordEm)) continue;
      if (off <= (e > DotSizes.circle ? 0.08 : 0.045) * kWordEm) doubtful.add((_distanceToDots(centroid(s), ref), i));
    }
    double toMark(int i) => ref.marks.fold(double.infinity, (a, m) => math.min(a, m.distanceTo(centroid(strokes[i]))));
    final hooks = [
      for (final (i, s) in strokes.indexed)
        if (out[i] && ref.marks.isNotEmpty && !isCircle(s, kWordEm) && _extentOf(s) > DotSizes.tap * kWordEm && pathLength(s) > 1.4 * _extentOf(s)) i,
    ]..sort((a, b) => toMark(a).compareTo(toMark(b)));
    for (final i in hooks.take(ref.marks.length)) {
      if (have <= ref.dotCount) break;
      if (toMark(i) > 0.6 * kWordEm) continue;
      out[i] = false;
      have -= _countOf(strokes[i], ref).$1;
    }
    doubtful.sort((a, b) => b.$1.compareTo(a.$1));
    for (final (_, i) in doubtful) {
      if (have <= ref.dotCount) break;
      if (!out[i]) continue;
      final joins = strokes.indexed.any((o) => !out[o.$1] && strokes[i].any((p) => o.$2.any((q) => q.distanceTo(p) < 0.08 * kWordEm)));
      if (!joins) continue;
      out[i] = false;
      have -= _countOf(strokes[i], ref).$1;
    }
    return out;
  }

  /// How many dots one stroke can stand for.
  static (int, int) _countOf(List<P2> s, WordReference ref) {
    if (ref.arabic) return dotsInStroke(s, kWordEm);
    final e = _extentOf(s) / kWordEm;
    return e <= 0.11 ? (1, 1) : (e <= 0.19 ? (1, 2) : (2, 3));
  }

  static DotVerdict _checkDots(List<List<P2>> strokes, WordReference ref) {
    if (!ref.dotsPlaced) {
      // Only the number can be checked.
      var a = 0, b = 0;
      for (final s in strokes) {
        final (x, y) = _countOf(s, ref);
        a += x;
        b += y;
      }
      return b < ref.dotCount ? DotVerdict.missing : (a > ref.dotCount ? DotVerdict.extra : DotVerdict.ok);
    }
    if (ref.arabic) return _checkSpelled(strokes, ref);
    final lo = {true: 0, false: 0}, hi = {true: 0, false: 0}, want = {true: 0, false: 0};
    for (final d in ref.dots) {
      want[d.above] = want[d.above]! + d.count;
    }
    final served = <WordDots>{};
    final written = <WordDots, List<double>>{};
    var stray = 0;
    for (final s in strokes) {
      final c = centroid(s);
      WordDots? best;
      var bd = double.infinity;
      for (final d in ref.dots) {
        final dx = d.centre.x - c.x, dy = (d.centre.y - c.y) * 1.3;
        final dist = math.sqrt(dx * dx + dy * dy);
        if (dist < bd) {
          bd = dist;
          best = d;
        }
      }
      if (best == null || bd > 0.55 * kWordEm) {
        stray++;
        continue;
      }
      if (bd < 0.32 * kWordEm) served.add(best);
      (written[best] ??= []).add(c.x);
      final (a, b) = _countOf(s, ref);
      lo[best.above] = lo[best.above]! + a;
      hi[best.above] = hi[best.above]! + b;
    }
    for (final side in const [true, false]) {
      if (hi[side]! < want[side]!) return DotVerdict.missing;
    }
    // A dot group nobody served, although the count is right: the dots are
    // on the wrong letter.
    for (final d in ref.dots) {
      if (!served.contains(d) &&
          !strokes.any((s) => centroid(s).distanceTo(d.centre) < 0.3 * kWordEm)) {
        return DotVerdict.missing;
      }
    }
    // بنت and نبت have the same teeth and as many dots: what tells them
    // apart is which dot comes first along the line.
    if (_crossed(written)) return DotVerdict.missing;
    if (stray > 0 || lo[true]! > want[true]! || lo[false]! > want[false]!) return DotVerdict.extra;
    return DotVerdict.ok;
  }

  /// Dots above and dots under the line come in another order than in the
  /// model ([written]: where the strokes of each place are along the line).
  static bool _crossed(Map<WordDots, List<double>> written) {
    double at(WordDots d) => written[d]!.reduce((a, b) => a + b) / written[d]!.length;
    for (final a in written.keys) {
      for (final b in written.keys) {
        if (a.above == b.above) continue;
        if (a.centre.x - b.centre.x > 0.12 * kWordEm && at(b) - at(a) > 0.08 * kWordEm) return true;
      }
    }
    return false;
  }

  static double _reach(P2 c, WordDots d) {
    final dx = d.centre.x - c.x, dy = (d.centre.y - c.y) * 1.3;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Arabic: on each side the strokes are shared out over the letters in the
  /// order of the line, each letter with what its spelling needs (`r4-marks`
  /// D4).
  static DotVerdict _checkSpelled(List<List<P2>> strokes, WordReference ref) {
    final (sides, stray) = _bySide(strokes, ref);
    final written = <WordDots, List<double>>{};
    var least = 0, most = 0, all = !stray;
    for (final MapEntry(key: above, value: side) in sides.entries) {
      final want = _wantOn(ref, above);
      final shares = _shareOut(side, want);
      if (shares == null) {
        all = false;
      } else {
        for (final (i, own) in shares.indexed) {
          written[want[i]] = [for (final s in own) centroid(s).x];
        }
      }
      for (final s in side) {
        final (a, b) = _countOf(s, ref);
        least += a;
        most += b;
      }
    }
    if (all && !_crossed(written)) return DotVerdict.ok;
    return stray && most >= ref.dotCount || least > ref.dotCount ? DotVerdict.extra : DotVerdict.missing;
  }

  static List<WordDots> _wantOn(WordReference ref, bool above) =>
      [for (final d in ref.dots) if (d.above == above) d]..sort((a, b) => b.centre.x.compareTo(a.centre.x));

  /// [strokes] over and under the letters (by the nearest dots), from right to
  /// left, and whether any is near no dots.
  static (Map<bool, List<List<P2>>>, bool) _bySide(List<List<P2>> strokes, WordReference ref) {
    final sides = {true: <List<P2>>[], false: <List<P2>>[]};
    var stray = false;
    for (final s in strokes) {
      final c = centroid(s);
      final best = ref.dots.fold<WordDots?>(null, (a, d) => a == null || _reach(c, d) < _reach(c, a) ? d : a);
      if (best == null || _reach(c, best) > DotSizes.reach * kWordEm) {
        stray = true;
      } else {
        sides[best.above]!.add(s);
      }
    }
    for (final side in sides.values) {
      side.sort((a, b) => centroid(b).x.compareTo(centroid(a).x));
    }
    return (sides, stray);
  }

  /// The strokes of each of [want], both from right to left, so that the
  /// number is right everywhere and the way to their places the shortest
  /// (null: there is none).
  static List<List<List<P2>>>? _shareOut(List<List<P2>> strokes, List<WordDots> want) {
    final n = strokes.length, m = want.length;
    final cost = [for (var i = 0; i <= m; i++) List.filled(n + 1, double.infinity)];
    final from = [for (var i = 0; i <= m; i++) List.filled(n + 1, 0)];
    cost[0][0] = 0;
    for (var i = 0; i < m; i++) {
      for (var j = 0; j < n; j++) {
        if (cost[i][j].isInfinite) continue;
        // Three dots are three strokes at most.
        for (var k = j + 1; k <= math.min(n, j + 3); k++) {
          final own = strokes.sublist(j, k);
          if (!areDots(own, want[i].count, kWordEm)) continue;
          final way = _reach(centroid([for (final s in own) centroid(s)]), want[i]);
          if (way > _group || own.any((s) => _reach(centroid(s), want[i]) > DotSizes.reach * kWordEm)) continue;
          if (cost[i][j] + way < cost[i + 1][k]) {
            cost[i + 1][k] = cost[i][j] + way;
            from[i + 1][k] = j;
          }
        }
      }
    }
    if (cost[m][n].isInfinite) return null;
    final out = <List<List<P2>>>[];
    for (var i = m, k = n; i > 0; i--) {
      out.add(strokes.sublist(from[i][k], k));
      k = from[i][k];
    }
    return out.reversed.toList();
  }

  /// How far the middle of a letter's dots may be from its place.
  static const _group = 0.42 * kWordEm;

  // ---------------------------------------------------------------- alignment

  static const _cap = 12.0;
  static const _halfWidth = 0.3 * kWordEm;
  static const _dxs = [-18, -15, -12, -9, -6, -3, 0, 3, 6, 9, 12, 15, 18];
  static const _dys = [-12, -9, -6, -3, 0, 3, 6, 9, 12];

  /// Slides a letter-wide window along the word and finds, for the whole
  /// row of windows at once (Viterbi), where the ink sits against the model:
  /// neighbouring windows may drift apart a little, never jump.
  static List<WordWindow> _align(WordReference ref, List<P2> ink, Float64List inkDt, Stage0Thresholds t) {
    final b = ref.bounds!;
    final n = math.max(1, (b.width / (0.25 * kWordEm)).round());
    final xs = [for (var i = 0; i < n; i++) b.minX + (i + 0.5) * b.width / n];
    final states = _dxs.length * _dys.length;
    final windows = <(double, List<P2>)>[];
    for (final x in xs) {
      var half = _halfWidth;
      var pts = <P2>[];
      // A stretch with almost no model ink (a gap) takes in more of it.
      while (pts.length < 16 && half < 1.2 * kWordEm) {
        pts = [for (final p in ref.points) if ((p.x - x).abs() <= half) p];
        if (pts.length < 16) half += 8;
      }
      windows.add((half, pts));
    }
    final costs = <Float64List>[];
    for (var i = 0; i < n; i++) {
      final (half, pts) = windows[i];
      final near = [for (final p in ink) if ((p.x - xs[i]).abs() <= half + 18) p];
      final c = Float64List(states);
      for (var s = 0; s < states; s++) {
        final (dx, dy) = _shift(s);
        c[s] = _distances(ref, xs[i], half, pts, near, inkDt, dx, dy, t, step: 2).cost + 0.02 * (dx.abs() + dy.abs());
      }
      costs.add(c);
    }
    final from = <Int32List>[];
    var acc = costs.first;
    for (var i = 1; i < n; i++) {
      final next = Float64List(states), f = Int32List(states);
      for (var s = 0; s < states; s++) {
        final a = s ~/ _dys.length, d = s % _dys.length;
        var best = double.infinity;
        for (var da = -2; da <= 2; da++) {
          for (var dd = -1; dd <= 1; dd++) {
            final pa = a + da, pd = d + dd;
            if (pa < 0 || pd < 0 || pa >= _dxs.length || pd >= _dys.length) continue;
            final p = pa * _dys.length + pd;
            final v = acc[p] + 0.35 * (da.abs() + dd.abs());
            if (v < best) {
              best = v;
              f[s] = p;
            }
          }
        }
        next[s] = best + costs[i][s];
      }
      from.add(f);
      acc = next;
    }
    var s = 0;
    for (var i = 1; i < states; i++) {
      if (acc[i] < acc[s]) s = i;
    }
    final chosen = List<int>.filled(n, 0);
    for (var i = n - 1; i >= 0; i--) {
      chosen[i] = s;
      if (i > 0) s = from[i - 1][s];
    }
    return [
      for (var i = 0; i < n; i++)
        () {
          final (half, pts) = windows[i];
          final (dx, dy) = _shift(chosen[i]);
          final d = _distances(ref, xs[i], half, pts, ink, inkDt, dx, dy, t);
          final shape = (1 - d.cost / 2 / t.chamferScale).clamp(0.0, 1.0);
          return WordWindow(xs[i], dx, dy, 0.5 * shape + 0.3 * d.coverage + 0.2 * (1 - d.extra), d.coverage, d.extra);
        }(),
    ];
  }

  static (double, double) _shift(int s) => (_dxs[s ~/ _dys.length].toDouble(), _dys[s % _dys.length].toDouble());

  /// Model → ink and ink → model distances in the window at [x], with the
  /// ink displaced by ([dx], [dy]) from the model.
  static ({double cost, double coverage, double extra}) _distances(WordReference ref, double x, double half,
      List<P2> model, List<P2> ink, Float64List inkDt, double dx, double dy, Stage0Thresholds t,
      {int step = 1}) {
    final tol = t.tolerance + 0.5;
    var a = 0.0, na = 0, hit = 0;
    for (var i = 0; i < model.length; i += step) {
      final d = _at(inkDt, ref.skeleton, model[i].x + dx, model[i].y + dy);
      a += math.min(d, _cap);
      if (d <= tol) hit++;
      na++;
    }
    var b = 0.0, nb = 0, far = 0;
    for (var i = 0; i < ink.length; i += step) {
      final px = ink[i].x - dx;
      if ((px - x).abs() > half) continue;
      final d = _at(ref.dt, ref.skeleton, px, ink[i].y - dy);
      b += math.min(d, _cap);
      if (d > tol) far++;
      nb++;
    }
    return (
      cost: (na == 0 ? _cap : a / na) + (nb == 0 ? _cap : b / nb),
      coverage: na == 0 ? 0 : hit / na,
      extra: nb == 0 ? 0 : far / nb,
    );
  }

  static double _at(Float64List dt, Mask size, double x, double y) {
    final xi = x.floor(), yi = y.floor();
    if (xi < 0 || yi < 0 || xi >= size.width || yi >= size.height) return double.infinity;
    return dt[yi * size.width + xi];
  }

  static double _scale(double want, double have) => have < 1 ? 1 : (want / have).clamp(0.3, 3.5);

  /// Points about one pixel apart.
  static List<P2> _dense(List<P2> s) => resample(s, math.max(2, pathLength(s).ceil() + 1));
}

/// Learner's word pixels → the model's, and back to the canvas.
class _Fit {
  const _Fit(this.from, this.to, this.sx, this.sy, this.frame, this.ref, this.k);
  final P2 from, to;
  final double sx, sy;
  final GradingFrame frame;
  final WordReference ref;
  final double k;

  P2 map(P2 p) => P2(to.x + (p.x - from.x) * sx, to.y + (p.y - from.y) * sy);
  P2 toCanvas(P2 q) {
    final x = from.x + (q.x - to.x) / sx, y = from.y + (q.y - to.y) / sy;
    return P2((x - ref.centreX) / k + frame.box.centerX, (y - ref.baselineY) / k + frame.baselineY);
  }
}
