/// What the first drawing tells about the learner, each null unless it is
/// sure (`r4-axolotl/design.md` D5). Only a start: the learner can change it
/// all, and nothing leaves the device.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../app/writing_size.dart' show InputClass, WritingSize;
import '../ink/model.dart';
import 'figure.dart' show axolotlBounds, boundsOf;

class DrawingTells {
  const DrawingTells({this.leftHanded, this.input, this.size, this.secondsPerStroke, this.lean});

  final bool? leftHanded;
  final InputClass? input;
  final WritingSize? size;

  /// Kept, used for nothing yet.
  final double? secondsPerStroke;

  /// The usual angle of the pen, as Flutter gives it. Kept only.
  final double? lean;

  /// From the finished [strokes] in a box [side] wide, and what [palm] saw.
  factory DrawingTells.of(List<InkStroke> strokes, {required double side, PalmWatch? palm}) {
    final ink = [for (final s in strokes) if (!s.cancelled && s.samples.isNotEmpty) s];
    if (ink.isEmpty || side <= 0) return const DrawingTells();
    final kinds = {for (final s in ink) s.kind};
    final InputClass? input = kinds.length > 1
        ? null
        : switch (kinds.single) {
            InkPointerKind.touch => InputClass.coarse,
            InkPointerKind.pen || InkPointerKind.mouse => InputClass.fine,
            _ => null,
          };
    final drawn = boundsOf([for (final s in ink) [for (final p in s.samples) Offset(p.x, p.y)]]);
    final share = drawn.width / (axolotlBounds.width * side);
    final leans = [
      for (final s in ink)
        if (s.kind == InkPointerKind.pen)
          for (final p in s.samples) ?p.azimuth,
    ]..sort();
    final times = [for (final s in ink) s.durationMicros / 1e6]..sort();
    return DrawingTells(
      leftHanded: kinds.contains(InkPointerKind.pen) ? palm?.leftHanded : null,
      input: input,
      size: kinds.length > 1 || kinds.single != InkPointerKind.pen
          ? null
          : share < 0.55
          ? WritingSize.small
          : share > 1.3
          ? WritingSize.large
          : null,
      secondsPerStroke: times[times.length ~/ 2],
      lean: leans.isEmpty ? null : leans[leans.length ~/ 2],
    );
  }

  Map<String, Object?> toJson() => {
    'leftHanded': ?leftHanded,
    'input': ?input?.name,
    'size': ?size?.name,
    'secondsPerStroke': ?secondsPerStroke,
    'lean': ?lean,
  };
}

/// Notes on which side of the pen the palm rests.
class PalmWatch {
  final Map<int, Offset> _palms = {};
  int _left = 0, _right = 0, _strokes = 0;
  bool _counted = false;

  void palm(int pointer, Offset? at) => at == null ? _palms.remove(pointer) : _palms[pointer] = at;

  void penDown() => _counted = false;

  void pen(Offset at) {
    for (final p in _palms.values) {
      final d = p - at;
      // Near the pen and not above it; the other hand lies elsewhere.
      if (d.dx.abs() < 30 || d.distance > 320 || d.dy < -40) continue;
      d.dx < 0 ? _left++ : _right++;
      if (!_counted) _strokes++;
      _counted = true;
    }
  }

  bool? get leftHanded {
    final all = _left + _right;
    if (all < 120 || _strokes < 4 || math.max(_left, _right) < all * 0.9) return null;
    return _left > _right;
  }
}
