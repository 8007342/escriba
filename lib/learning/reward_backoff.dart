/// How often the page may shine (`nf-ink-and-bling` D2 to D6). Pure Dart.
library;

/// The numbers of levels, praise, effects and the fire.
class RewardConfig {
  const RewardConfig({
    this.firstGap = 3,
    this.gapGrowth = 2,
    this.goodBeauty = 0.75,
    this.goodWeakest = 0.50,
    this.goodMatch = 0.75,
    this.woahBeauty = 0.90,
    this.woahFewStrokesBeauty = 0.95,
    this.woahWeakest = 0.75,
    this.woahMatch = 0.85,
    this.woahFeatures = 4,
    this.woahWordMean = 0.90,
    this.woahWordWeakest = 0.75,
    this.woahWordMatch = 0.94,
    this.woahWordLikeness = 0.97,
    this.goodWordMarks = 0.15,
    this.goodWordMean = 0.80,
    this.goodWordWeakest = 0.60,
    this.goodWordMatch = 0.90,
    this.praiseFrom = 0.90,
    this.praiseUsual = 0.75,
    this.praiseRest = 20,
    this.bestYetBy = 0.10,
    this.bestKept = 10,
    this.shownFrom = 3,
  });

  /// First tries before the first effect of a day, and what the gap is
  /// multiplied by after every effect.
  final int firstGap, gapGrowth;

  final double goodBeauty, goodWeakest, goodMatch;

  /// A woah; with one or two strokes there is less to get wrong, so it needs
  /// [woahFewStrokesBeauty].
  final double woahBeauty, woahFewStrokesBeauty, woahWeakest, woahMatch;

  /// Of a word: the mean and the weakest of its size, proportions and place on
  /// the line, and how well it fits the model.
  /// [goodWordMarks]: how far a mark may be from its place, as a share of the
  /// letter.
  final double goodWordMarks;

  /// [woahWordLikeness]: of a word compared with real hands, which are all
  /// more alike.
  final double woahWordMean, woahWordWeakest, woahWordMatch, woahWordLikeness, goodWordMean, goodWordWeakest, goodWordMatch;

  /// Qualities that must have been measured for a woah.
  final int woahFeatures;

  /// A quality is praised from this score on; one never measured before is
  /// compared with [praiseUsual]; a note rests for [praiseRest] cards.
  final double praiseFrom, praiseUsual;
  final int praiseRest;

  /// "Your best one yet" is this much better than the best before.
  final double bestYetBy;

  /// Attempts kept per quality for the thermometer, and how many must have
  /// been measured before it is drawn.
  final int bestKept, shownFrom;
}

/// The one rule every effect and the lighting of the fire obey: an effect may
/// play when at least [gap] first tries have passed since the last one, and
/// each effect doubles [gap] until the next practice day.
class RewardBackoff {
  RewardBackoff({this.config = const RewardConfig()}) : gap = config.firstGap;

  factory RewardBackoff.fromJson(Object? json, {RewardConfig config = const RewardConfig()}) {
    final b = RewardBackoff(config: config);
    if (json is! Map) return b;
    int count(String key, int or) => (json[key] as num?)?.toInt() ?? or;
    b
      ..day = json['day'] as String?
      ..gap = count('gap', b.gap)
      ..since = count('since', 0)
      ..played = count('n', 0);
    if (json['shown'] case final Map m) {
      b.shown.addAll({for (final e in m.entries) '${e.key}': (e.value as num).toInt()});
    }
    return b;
  }

  final RewardConfig config;

  /// The local date of the last first try ("2026-12-31").
  String? day;
  int gap;

  /// First tries since the last effect.
  int since = 0;

  /// Effects played so far, and for each effect the value of [played] when
  /// it last played.
  int played = 0;
  final Map<String, int> shown = {};

  static String dayOf(DateTime at) {
    final l = at.toLocal();
    String two(int n) => '$n'.padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)}';
  }

  /// Whether the first try being made at [at], which is not counted yet, may
  /// have an effect.
  bool allowsNext(DateTime at) => day == dayOf(at) ? since + 1 >= gap : 1 >= config.firstGap;

  /// Whether an effect may play now, the last first try being counted.
  bool get allowsNow => since >= gap;

  /// A first try, whatever its result.
  void card(DateTime at) {
    final today = dayOf(at);
    if (day != today) {
      day = today;
      gap = config.firstGap;
      since = 0;
    }
    since++;
  }

  /// An effect played ([id]), or the fire was lit (null).
  void effect([String? id]) {
    since = 0;
    gap *= config.gapGrowth;
    if (id != null) shown[id] = ++played;
  }

  /// Of [ids], the one shown longest ago; one never shown comes first.
  String? longestAgo(Iterable<String> ids) {
    String? best;
    for (final id in ids) {
      if (best == null || (shown[id] ?? 0) < (shown[best] ?? 0)) best = id;
    }
    return best;
  }

  Map<String, Object?> toJson() => {'day': day, 'gap': gap, 'since': since, 'shown': shown, 'n': played};
}
