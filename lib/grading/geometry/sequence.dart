import 'dart:math' as math;

import 'point.dart';

/// Dynamic time warping distance between two point sequences with a
/// Sakoe-Chiba band of half-width [band] (in samples; null = unbounded).
///
/// Returns the accumulated Euclidean cost divided by the warping-path length,
/// i.e. a mean point distance in the input units.
double dtw(List<P2> a, List<P2> b, {int? band}) {
  final n = a.length, m = b.length;
  if (n == 0 || m == 0) return double.infinity;
  // The band is applied around the diagonal scaled to the two lengths.
  final w = band == null ? math.max(n, m) : math.max(band, (n - m).abs());
  const inf = double.infinity;
  var prev = List<double>.filled(m + 1, inf);
  var prevLen = List<int>.filled(m + 1, 0);
  prev[0] = 0;
  for (var i = 1; i <= n; i++) {
    final cur = List<double>.filled(m + 1, inf);
    final curLen = List<int>.filled(m + 1, 0);
    final center = (i * m / n).round();
    final jLo = math.max(1, center - w), jHi = math.min(m, center + w);
    for (var j = jLo; j <= jHi; j++) {
      final d = a[i - 1].distanceTo(b[j - 1]);
      // diagonal, up, left
      var best = prev[j - 1];
      var bestLen = prevLen[j - 1];
      if (prev[j] < best) {
        best = prev[j];
        bestLen = prevLen[j];
      }
      if (cur[j - 1] < best) {
        best = cur[j - 1];
        bestLen = curLen[j - 1];
      }
      if (best == inf) continue;
      cur[j] = best + d;
      curLen[j] = bestLen + 1;
    }
    prev = cur;
    prevLen = curLen;
  }
  final total = prev[m];
  return total == inf ? inf : total / prevLen[m];
}

/// Discrete Fréchet distance (Eiter & Mannila), iterative.
double frechet(List<P2> a, List<P2> b) {
  final n = a.length, m = b.length;
  if (n == 0 || m == 0) return double.infinity;
  final ca = List.generate(n, (_) => List<double>.filled(m, 0));
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < m; j++) {
      final d = a[i].distanceTo(b[j]);
      if (i == 0 && j == 0) {
        ca[i][j] = d;
      } else if (i == 0) {
        ca[i][j] = math.max(ca[i][j - 1], d);
      } else if (j == 0) {
        ca[i][j] = math.max(ca[i - 1][j], d);
      } else {
        final m3 = math.min(ca[i - 1][j], math.min(ca[i - 1][j - 1], ca[i][j - 1]));
        ca[i][j] = math.max(m3, d);
      }
    }
  }
  return ca[n - 1][m - 1];
}
