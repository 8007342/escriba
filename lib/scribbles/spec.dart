/// What a composed page holds, ready to be painted. Two pages are the same
/// when their [ScribbleSpec.toJson] is.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'scribble_config.dart';

/// A rectangle turned about its centre.
class Turned {
  const Turned(this.center, this.size, [this.angle = 0]);

  Turned.rect(Rect r, [this.angle = 0]) : center = r.center, size = r.size;

  final Offset center;
  final Size size;

  /// In radians, clockwise.
  final double angle;

  Rect get flat => Rect.fromCenter(center: center, width: size.width, height: size.height);

  Turned grow(double x, [double? y]) => Turned(center, Size(size.width + 2 * x, size.height + 2 * (y ?? x)), angle);

  List<Offset> get corners {
    final c = math.cos(angle), s = math.sin(angle), w = size.width / 2, h = size.height / 2;
    return [
      for (final (x, y) in [(-w, -h), (w, -h), (w, h), (-w, h)]) center + Offset(x * c - y * s, x * s + y * c),
    ];
  }

  /// The upright rectangle around it.
  Rect get bounds {
    final p = corners;
    var r = Rect.fromPoints(p[0], p[2]);
    r = r.expandToInclude(Rect.fromPoints(p[1], p[3]));
    return r;
  }

  double get area => size.width * size.height;

  /// Whether they share some ground (separating axes).
  bool hits(Turned o) {
    if (!bounds.overlaps(o.bounds)) return false;
    final a = corners, b = o.corners;
    for (final turn in [angle, angle + math.pi / 2, o.angle, o.angle + math.pi / 2]) {
      final axis = Offset(math.cos(turn), math.sin(turn));
      (double, double) shadow(List<Offset> l) {
        var lo = double.infinity, hi = -double.infinity;
        for (final p in l) {
          final d = p.dx * axis.dx + p.dy * axis.dy;
          lo = math.min(lo, d);
          hi = math.max(hi, d);
        }
        return (lo, hi);
      }

      final (a1, a2) = shadow(a);
      final (b1, b2) = shadow(b);
      if (a2 <= b1 + 1e-6 || b2 <= a1 + 1e-6) return false;
    }
    return true;
  }

  /// The share of this that lies under [o], by sampling.
  double under(Turned o) {
    if (!hits(o)) return 0;
    const n = 12;
    final c = math.cos(angle), s = math.sin(angle);
    var inside = 0;
    for (var i = 0; i < n; i++) {
      for (var j = 0; j < n; j++) {
        final x = ((i + .5) / n - .5) * size.width, y = ((j + .5) / n - .5) * size.height;
        if (o.holds(center + Offset(x * c - y * s, x * s + y * c))) inside++;
      }
    }
    return inside / (n * n);
  }

  bool holds(Offset p) {
    final d = p - center, c = math.cos(-angle), s = math.sin(-angle);
    return (d.dx * c - d.dy * s).abs() <= size.width / 2 && (d.dx * s + d.dy * c).abs() <= size.height / 2;
  }

  List<double> toJson() => [
    for (final v in [center.dx, center.dy, size.width, size.height]) (v * 100).round() / 100,
    (angle * 1e5).round() / 1e5,
  ];
}

sealed class SpecPart {
  const SpecPart(this.place);

  final Turned place;
  List<Object?> toJson();
}

/// Words in one ink, on one line.
class SpecText extends SpecPart {
  const SpecText(super.place, this.text, {required this.size, required this.family, required this.ink, this.pen = 'ballpoint', this.rtl = false, this.title = false});

  final String text;
  final double size;
  final String family;
  final Color ink;

  /// `ballpoint`, `sharpie`, `pencil` or `chalk`.
  final String pen;
  final bool rtl;
  final bool title;

  @override
  List<Object?> toJson() => ['text', text, ...place.toJson(), (size * 100).round() / 100, family, ink.toARGB32(), pen];
}

/// A drawing of the library.
class SpecDrawing extends SpecPart {
  const SpecDrawing(super.place, this.id, {required this.ink, this.flipX = false, this.flipY = false, this.over = false, this.adornment = false, this.hint = false});

  final String id;
  final Color ink;
  final bool flipX, flipY;

  /// Lies over another drawing: the paper hides what is beneath.
  final bool over;
  final bool adornment;

  /// It shows the word asked for (`pictures.dart`).
  final bool hint;

  @override
  List<Object?> toJson() => ['art', id, ...place.toJson(), ink.toARGB32(), flipX, flipY, over];
}

/// Something the app draws by hand itself: a frame, a mark, a prop
/// (`props.dart`).
class SpecSketch extends SpecPart {
  const SpecSketch(super.place, this.kind, {required this.ink, required this.seed, this.paper, this.unit = 10});

  final String kind;
  final Color ink;
  final int seed;

  /// The colour of the paper, or of the highlighter.
  final Color? paper;

  /// The text size it goes with: pens and wobble are in proportion.
  final double unit;

  @override
  List<Object?> toJson() => ['sketch', kind, ...place.toJson(), ink.toARGB32(), paper?.toARGB32(), seed];
}

/// A composed page.
class ScribbleSpec {
  const ScribbleSpec({
    required this.sentence,
    required this.template,
    required this.seed,
    required this.size,
    required this.box,
    required this.rail,
    required this.parts,
    required this.cleared,
    required this.ink,
    this.letter = false,
  });

  /// Ids of the sentence and of the template.
  final String sentence, template;
  final int seed;
  final Size size;

  /// Where the answer is written, turned with its line.
  final Turned box;

  /// Kept free for the controls beside the box (null: none asked for).
  final Turned? rail;

  /// One letter inside a word is asked: its box stands close to its
  /// neighbours.
  final bool letter;

  /// In painting order.
  final List<SpecPart> parts;

  /// The box lies on a sticky note or the like: its ground is painted in
  /// paper white.
  final bool cleared;

  /// The ink the sentence is written in.
  final Color ink;

  Iterable<SpecText> get texts => parts.whereType();
  Iterable<SpecDrawing> get drawings => parts.whereType();

  /// The box with the band around it whose ink is still read.
  Turned get reading => box.grow(box.size.height * (letter ? ScribbleConfig.letterBand : ScribbleConfig.readBand));

  /// Without some of its [parts].
  ScribbleSpec without(Set<SpecPart> gone) => ScribbleSpec(
    sentence: sentence,
    template: template,
    seed: seed,
    size: size,
    box: box,
    rail: rail,
    parts: [for (final p in parts) if (!gone.contains(p)) p],
    cleared: cleared,
    ink: ink,
    letter: letter,
  );

  Map<String, Object?> toJson() => {
    'sentence': sentence,
    'template': template,
    'seed': seed,
    'size': [size.width, size.height],
    'box': box.toJson(),
    'rail': rail?.toJson(),
    'parts': [for (final p in parts) p.toJson()],
  };
}
