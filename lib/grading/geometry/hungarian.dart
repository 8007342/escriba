import 'dart:math' as math;

/// Minimum-cost assignment (Hungarian / Kuhn-Munkres, O(n³), potentials
/// formulation) for a rectangular cost matrix `cost[row][col]`.
///
/// Returns, for each row, the assigned column or -1 when there are more rows
/// than columns. Each column is used at most once.
List<int> hungarian(List<List<double>> cost) {
  final rows = cost.length;
  if (rows == 0) return const [];
  final cols = cost.first.length;
  final n = math.max(rows, cols);
  // Pad to square with a large constant so padding never beats a real cell.
  var maxC = 0.0;
  for (final r in cost) {
    for (final c in r) {
      if (c.isFinite && c > maxC) maxC = c;
    }
  }
  final pad = maxC * 10 + 1;
  double a(int i, int j) {
    if (i >= rows || j >= cols) return pad;
    final c = cost[i][j];
    return c.isFinite ? c : pad * 10;
  }

  const inf = double.infinity;
  final u = List<double>.filled(n + 1, 0), v = List<double>.filled(n + 1, 0);
  final p = List<int>.filled(n + 1, 0), way = List<int>.filled(n + 1, 0);
  for (var i = 1; i <= n; i++) {
    p[0] = i;
    var j0 = 0;
    final minv = List<double>.filled(n + 1, inf);
    final used = List<bool>.filled(n + 1, false);
    do {
      used[j0] = true;
      final i0 = p[j0];
      var delta = inf;
      var j1 = 0;
      for (var j = 1; j <= n; j++) {
        if (used[j]) continue;
        final cur = a(i0 - 1, j - 1) - u[i0] - v[j];
        if (cur < minv[j]) {
          minv[j] = cur;
          way[j] = j0;
        }
        if (minv[j] < delta) {
          delta = minv[j];
          j1 = j;
        }
      }
      for (var j = 0; j <= n; j++) {
        if (used[j]) {
          u[p[j]] += delta;
          v[j] -= delta;
        } else {
          minv[j] -= delta;
        }
      }
      j0 = j1;
    } while (p[j0] != 0);
    do {
      final j1 = way[j0];
      p[j0] = p[j1];
      j0 = j1;
    } while (j0 != 0);
  }
  final result = List<int>.filled(rows, -1);
  for (var j = 1; j <= n; j++) {
    final i = p[j] - 1;
    if (i >= 0 && i < rows && j - 1 < cols) result[i] = j - 1;
  }
  return result;
}
