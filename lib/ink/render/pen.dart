// The learner's pen: one tip, hand and ink for every script. It shapes only
// what is drawn; the samples that are stored and graded never see it.

import 'dart:math' as math;
import 'dart:ui' show Color;

import 'brushes.dart';
import 'shimmer.dart';

export 'shimmer.dart' show Shimmer;

enum PenTip {
  /// A broad nib: its angle makes the line thick and thin.
  reed('reed'),

  /// A pointed brush: tapers where it lands and lifts.
  brush('brush'),

  /// A round tip that swells a little under the hand.
  round('round pen');

  const PenTip(this.label);

  final String label;
}

enum TipSize {
  fine('fine', 0.72),
  medium('medium', 1),
  broad('broad', 1.35);

  const TipSize(this.label, this.scale);

  final String label;
  final double scale;
}

/// The inks, from dark to light; the last three are the light ones. No red,
/// no green and no amber: the teacher writes in them. The names are stored.
enum InkColor {
  black('black', Color(0xFF16161A)),
  midnight('midnight', Color(0xFF0F2F38)),
  blueBlack('blue-black', Color(0xFF1F2E5A)),
  indigo('indigo', Color(0xFF2B2A6B)),
  aubergine('aubergine', Color(0xFF3D1F3F)),
  sepia('sepia', Color(0xFF5A3A22)),
  teal('teal', Color(0xFF0E5563)),
  violet('violet', Color(0xFF4B2A7B)),
  plum('plum', Color(0xFF6A1F4A)),
  slate('slate', Color(0xFF4F5F85)),
  turquoise('turquoise', Color(0xFF1E8A9A)),
  lilac('lilac', Color(0xFF7A5BC0)),
  rose('rose', Color(0xFFA04474)),
  mint('mint', Color(0xFF45B39A)),
  sky('sky', Color(0xFF5AA8DC)),
  blossom('blossom', Color(0xFFE07FB0));

  const InkColor(this.label, this.color);

  final String label;
  final Color color;
}

class PenSettings {
  const PenSettings({
    this.tip = PenTip.reed,
    this.size = TipSize.medium,
    this.color = InkColor.blueBlack,
    this.shimmer = Shimmer.none,
    this.leftHanded = false,
    this.pressure = true,
    this.tilt = false,
    this.picked = true,
    this.lentBefore = false,
  });

  /// Another pair was lent at an earlier launch: the ink has changed.
  final bool lentBefore;

  /// Reads what [toJson] wrote; anything unknown is the usual pen's.
  factory PenSettings.fromJson(Object? json) {
    final j = json is Map ? json : const {};
    const usual = PenSettings();
    T pick<T extends Enum>(List<T> values, String key, T or) => values.asNameMap()[j[key]] ?? or;
    bool flag(String key, bool or) => j[key] is bool ? j[key] as bool : or;
    return PenSettings(
      tip: pick(PenTip.values, 'tip', usual.tip),
      size: pick(TipSize.values, 'size', usual.size),
      color: pick(InkColor.values, 'color', usual.color),
      shimmer: pick(Shimmer.values, 'shimmer', usual.shimmer),
      leftHanded: flag('leftHanded', usual.leftHanded),
      pressure: flag('pressure', usual.pressure),
      tilt: flag('tilt', usual.tilt),
      picked: j['color'] != null,
    );
  }

  final PenTip tip;
  final TipSize size;
  final InkColor color;
  final Shimmer shimmer;

  /// Erasers and buttons keep clear of a left hand. The nib's angle does not
  /// change: it belongs to the letters, not to the hand.
  final bool leftHanded;

  /// Pressing harder widens the line.
  final bool pressure;

  /// Leaning the pen far over widens the line.
  final bool tilt;

  /// The learner picked the ink and its accent. Until then each launch lends
  /// another pair (`launchInks`), which is not stored.
  final bool picked;

  /// The same pen in a pair that nobody picked.
  PenSettings inUnpicked(InkColor color, Shimmer shimmer, {bool before = false}) => PenSettings(
    tip: tip,
    size: size,
    color: color,
    shimmer: shimmer,
    leftHanded: leftHanded,
    pressure: pressure,
    tilt: tilt,
    picked: false,
    lentBefore: before,
  );

  Map<String, Object?> toJson() => {
    'tip': tip.name,
    'size': size.name,
    if (picked) ...{'color': color.name, 'shimmer': shimmer.name},
    'leftHanded': leftHanded,
    'pressure': pressure,
    'tilt': tilt,
  };

  /// An ink or an accent given is a pick, of the other one too.
  PenSettings copyWith({
    PenTip? tip,
    TipSize? size,
    InkColor? color,
    Shimmer? shimmer,
    bool? leftHanded,
    bool? pressure,
    bool? tilt,
  }) => PenSettings(
    tip: tip ?? this.tip,
    size: size ?? this.size,
    color: color ?? this.color,
    shimmer: shimmer ?? this.shimmer,
    leftHanded: leftHanded ?? this.leftHanded,
    pressure: pressure ?? this.pressure,
    tilt: tilt ?? this.tilt,
    picked: picked || color != null || shimmer != null,
    lentBefore: lentBefore,
  );

  /// The brush for letters whose em is [unit] px, in a hand whose broad pen
  /// is [nibWidth] em wide and held at [nibAngle].
  Brush brushOn({required double unit, required double nibWidth, required double nibAngle}) {
    final reed = math.max(1.6, math.min(18.0, unit * nibWidth) * size.scale);
    final lean = tilt ? 0.8 : 0.0;
    return switch (tip) {
      PenTip.reed => BroadNibBrush(
        color: color.color,
        size: reed,
        shimmer: shimmer,
        leanEffect: lean,
        nibAngle: nibAngle,
        hairline: math.max(1, reed * 0.2),
        pressureEffect: pressure ? 0.3 : 0,
        squareDots: true,
      ),
      PenTip.brush => PointedBrush(
        color: color.color,
        // The outline is up to 1.8 times this wide under a heavy hand.
        size: reed * 0.72,
        shimmer: shimmer,
        leanEffect: lean,
        fixedPressure: !pressure,
      ),
      PenTip.round => PressurePenBrush(
        color: color.color,
        size: reed * 0.62,
        shimmer: shimmer,
        leanEffect: lean,
        fixedPressure: !pressure,
      ),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is PenSettings &&
      other.tip == tip &&
      other.size == size &&
      other.color == color &&
      other.shimmer == shimmer &&
      other.leftHanded == leftHanded &&
      other.pressure == pressure &&
      other.tilt == tilt;

  @override
  int get hashCode => Object.hash(tip, size, color, shimmer, leftHanded, pressure, tilt);
}
