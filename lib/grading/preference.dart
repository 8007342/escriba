import 'dart:math' as math;

import 'style_profile.dart';

/// One thumbs-up / thumbs-down on the learner's own attempt: its stage-1
/// feature scores (0..1, missing features omitted) and the vote.
class PreferenceRating {
  const PreferenceRating(this.scores, {required this.liked});

  final Map<String, double> scores;
  final bool liked;
}

/// Stage-2 personal preference (design D6): logistic regression over the
/// stage-1 feature scores, L2-regularised toward the expert prior weights,
/// trained on-device by Newton's method (8 parameters). Serialisable.
///
/// The model only re-weights *quality*; the grader never consults it for
/// legibility, and applies it only to legible attempts.
class PreferenceModel {
  PreferenceModel({
    required this.features,
    required List<double> prior,
    required this.priorBias,
    List<double>? weights,
    double? bias,
    this.lambda = 1.0,
    this.ratingCount = 0,
    Map<String, int>? styleVotes,
  }) : prior = List.unmodifiable(prior),
       weights = List.of(weights ?? prior),
       bias = bias ?? priorBias,
       styleVotes = styleVotes ?? {};

  /// Prior from a style's expert weights: w0 = [scale] · w / Σw, b0 = −scale/2,
  /// so an attempt scoring 1 everywhere starts at σ(scale/2) and 0 at σ(−scale/2).
  factory PreferenceModel.fromStyle(StyleProfile style, {double scale = 4, double lambda = 1.0}) {
    final total = QualityFeature.all.fold<double>(0, (s, f) => s + (style.weights[f] ?? 0));
    final prior = [for (final f in QualityFeature.all) total == 0 ? 0.0 : scale * (style.weights[f] ?? 0) / total];
    return PreferenceModel(features: QualityFeature.all, prior: prior, priorBias: -scale / 2, lambda: lambda);
  }

  factory PreferenceModel.fromJson(Map<String, dynamic> j) {
    List<double> d(String k) => [for (final v in (j[k] as List)) (v as num).toDouble()];
    return PreferenceModel(
      features: (j['features'] as List).cast<String>(),
      prior: d('prior'),
      priorBias: (j['priorBias'] as num).toDouble(),
      weights: d('weights'),
      bias: (j['bias'] as num).toDouble(),
      lambda: (j['lambda'] as num).toDouble(),
      ratingCount: (j['ratingCount'] as num?)?.toInt() ?? 0,
      styleVotes: {
        for (final e in ((j['styleVotes'] as Map?) ?? const {}).entries) e.key as String: (e.value as num).toInt(),
      },
    );
  }

  final List<String> features;
  final List<double> prior;
  final double priorBias;
  final List<double> weights;
  double bias;

  /// L2 strength toward the prior (per parameter).
  final double lambda;
  int ratingCount;

  /// Thumbs-up counts per style exemplar id; the most voted picks the model hand.
  final Map<String, int> styleVotes;

  /// Missing features are imputed with the prior's neutral value 0.5.
  List<double> _x(Map<String, double> scores) => [for (final f in features) scores[f] ?? 0.5];

  /// Probability the learner likes an attempt with these feature scores.
  double probability(Map<String, double> scores) {
    final x = _x(scores);
    var z = bias;
    for (var i = 0; i < x.length; i++) {
      z += weights[i] * x[i];
    }
    return 1 / (1 + math.exp(-z));
  }

  /// Re-fits on all [ratings] (Newton-Raphson on the penalised log-likelihood).
  void train(List<PreferenceRating> ratings, {int iterations = 25}) {
    final k = features.length + 1;
    final theta = [...weights, bias];
    final theta0 = [...prior, priorBias];
    final xs = [
      for (final r in ratings) [..._x(r.scores), 1.0],
    ];
    final ys = [for (final r in ratings) r.liked ? 1.0 : 0.0];
    for (var it = 0; it < iterations; it++) {
      final g = List<double>.generate(k, (i) => lambda * (theta[i] - theta0[i]));
      final h = List.generate(k, (i) => List<double>.generate(k, (j) => i == j ? lambda : 0));
      for (var n = 0; n < xs.length; n++) {
        var z = 0.0;
        for (var i = 0; i < k; i++) {
          z += theta[i] * xs[n][i];
        }
        final p = 1 / (1 + math.exp(-z));
        final w = p * (1 - p);
        for (var i = 0; i < k; i++) {
          g[i] += (p - ys[n]) * xs[n][i];
          for (var j = 0; j < k; j++) {
            h[i][j] += w * xs[n][i] * xs[n][j];
          }
        }
      }
      final step = _solve(h, g);
      var maxStep = 0.0;
      for (var i = 0; i < k; i++) {
        theta[i] -= step[i];
        maxStep = math.max(maxStep, step[i].abs());
      }
      if (maxStep < 1e-8) break;
    }
    for (var i = 0; i < features.length; i++) {
      weights[i] = theta[i];
    }
    bias = theta[k - 1];
    ratingCount = ratings.length;
  }

  void voteStyle(String styleId) => styleVotes[styleId] = (styleVotes[styleId] ?? 0) + 1;

  String? get preferredStyle {
    String? best;
    var n = 0;
    styleVotes.forEach((k, v) {
      if (v > n) {
        n = v;
        best = k;
      }
    });
    return best;
  }

  Map<String, Object> toJson() => {
    'features': features,
    'prior': prior,
    'priorBias': priorBias,
    'weights': weights,
    'bias': bias,
    'lambda': lambda,
    'ratingCount': ratingCount,
    'styleVotes': styleVotes,
  };
}

/// Solves A·x = b by Gaussian elimination with partial pivoting (A is SPD here).
List<double> _solve(List<List<double>> a0, List<double> b0) {
  final n = b0.length;
  final a = [
    for (final r in a0) [...r],
  ];
  final b = [...b0];
  for (var c = 0; c < n; c++) {
    var p = c;
    for (var r = c + 1; r < n; r++) {
      if (a[r][c].abs() > a[p][c].abs()) p = r;
    }
    final tr = a[c];
    a[c] = a[p];
    a[p] = tr;
    final tb = b[c];
    b[c] = b[p];
    b[p] = tb;
    final d = a[c][c];
    if (d.abs() < 1e-12) continue;
    for (var r = c + 1; r < n; r++) {
      final f = a[r][c] / d;
      if (f == 0) continue;
      for (var k = c; k < n; k++) {
        a[r][k] -= f * a[c][k];
      }
      b[r] -= f * b[c];
    }
  }
  final x = List<double>.filled(n, 0);
  for (var r = n - 1; r >= 0; r--) {
    var s = b[r];
    for (var k = r + 1; k < n; k++) {
      s -= a[r][k] * x[k];
    }
    x[r] = a[r][r].abs() < 1e-12 ? 0 : s / a[r][r];
  }
  return x;
}
