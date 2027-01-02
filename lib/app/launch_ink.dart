import '../ink/render/pen.dart';
import '../storage/storage.dart';

/// The inks of a learner who has not picked one: each launch takes the next
/// pair (`r4-journeys` D7). All of them read well on the paper, and none looks
/// like the teacher's red or amber, to colour-blind eyes either
/// (`test/app/launch_ink_test.dart` works that out).
const launchInks = <(InkColor, Shimmer)>[
  (InkColor.blueBlack, Shimmer.gold),
  (InkColor.violet, Shimmer.rose),
  (InkColor.midnight, Shimmer.silver),
  (InkColor.lilac, Shimmer.gold),
  (InkColor.indigo, Shimmer.rose),
  (InkColor.aubergine, Shimmer.gold),
  (InkColor.blueBlack, Shimmer.silver),
  (InkColor.violet, Shimmer.gold),
  (InkColor.midnight, Shimmer.rose),
  (InkColor.lilac, Shimmer.rose),
  (InkColor.indigo, Shimmer.silver),
];

/// Which pair this launch writes in.
class LaunchInk {
  const LaunchInk([this.launch = 0]);

  /// Counts the launches without a pick, in the pref [key].
  final int launch;

  static const key = 'ink.launch';

  /// The next pair, unless an ink was picked. [stored]: the pen's setting.
  static Future<LaunchInk> next(Repository repo, Object? stored) async {
    final last = await repo.pref(key), n = last is int ? last : -1;
    if (PenSettings.fromJson(stored).picked) return LaunchInk(n < 0 ? 0 : n);
    await repo.putPref(key, n + 1);
    return LaunchInk(n + 1);
  }

  /// [pen], in this launch's pair if its ink was not picked.
  PenSettings on(PenSettings pen) {
    if (pen.picked) return pen;
    final (color, shimmer) = launchInks[launch % launchInks.length];
    return pen.inUnpicked(color, shimmer, before: launch > 0);
  }
}
