/// Pure-Dart online-stroke feature extractor (64-dim hybrid spatial+directional
/// descriptor + 64x64 micro-CNN rasterizer) and CTC greedy decoder with
/// character-span alignment.
///
/// The 64-dim vector matches `tool/ml/train_export_onnx.lua` bit-for-bit.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'input.dart';

/// Extracts the L2-normalized 64-dim online-stroke + 4x4 spatial feature vector:
///   [0..15]  4x4 spatial occupancy
///   [16..31] 4x4 mean unit dx
///   [32..47] 4x4 mean unit dy
///   [48..63] global stroke count, aspect, centroid, start/end, 8-bin angle hist.
Float32List extractStrokeFeatures(List<GradingStroke> strokes) {
  final f = Float32List(64);
  if (strokes.isEmpty) return f;

  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;
  var totalPts = 0;
  for (final st in strokes) {
    for (final pt in st.points) {
      if (pt.x < minX) minX = pt.x;
      if (pt.y < minY) minY = pt.y;
      if (pt.x > maxX) maxX = pt.x;
      if (pt.y > maxY) maxY = pt.y;
      totalPts++;
    }
  }
  if (totalPts == 0) return f;

  final span = math.max(math.max(maxX - minX, maxY - minY), 1e-4);
  var cxSum = 0.0;
  var cySum = 0.0;
  final cellCnt = Int32List(16);
  final dirHist = Int32List(8);
  var segTotal = 0;

  for (final st in strokes) {
    final pts = st.points;
    for (var i = 0; i < pts.length; i++) {
      final nx = (pts[i].x - minX) / span;
      final ny = (pts[i].y - minY) / span;
      cxSum += nx;
      cySum += ny;
      final gx = (nx * 4).floor().clamp(0, 3);
      final gy = (ny * 4).floor().clamp(0, 3);
      final idx = gy * 4 + gx;
      cellCnt[idx]++;
      if (i > 0) {
        final dx = pts[i].x - pts[i - 1].x;
        final dy = pts[i].y - pts[i - 1].y;
        final len = math.sqrt(dx * dx + dy * dy);
        if (len > 1e-5) {
          final ux = dx / len;
          final uy = dy / len;
          f[16 + idx] += ux;
          f[32 + idx] += uy;
          final ang = math.atan2(uy, ux); // -pi..pi
          final bin = (((ang + math.pi) / (2 * math.pi)) * 8).floor() % 8;
          dirHist[bin < 0 ? bin + 8 : bin]++;
          segTotal++;
        }
      }
    }
  }

  for (var i = 0; i < 16; i++) {
    f[i] = cellCnt[i] / totalPts;
    if (cellCnt[i] > 0) {
      f[16 + i] /= cellCnt[i];
      f[32 + i] /= cellCnt[i];
    }
  }

  f[48] = math.min(1.0, strokes.length / 12.0);
  f[49] = (maxX - minX) / span;
  f[50] = (maxY - minY) / span;
  f[51] = cxSum / totalPts;
  f[52] = cySum / totalPts;
  final firstPt = strokes.first.points.first;
  final lastPt = strokes.last.points.last;
  f[53] = (firstPt.x - minX) / span;
  f[54] = (firstPt.y - minY) / span;
  f[55] = (lastPt.x - minX) / span;
  if (segTotal > 0) {
    for (var b = 0; b < 8; b++) {
      f[56 + b] = dirHist[b] / segTotal;
    }
  }

  var normSq = 0.0;
  for (var i = 0; i < 64; i++) {
    normSq += f[i] * f[i];
  }
  final norm = math.sqrt(normSq);
  if (norm > 1e-6) {
    for (var i = 0; i < 64; i++) {
      f[i] /= norm;
    }
  }
  return f;
}

/// Rasterizes [strokes] into a normalized 64x64 float32 grayscale tensor
/// `[0.0 .. 1.0]` for the Micro-CNN visual branch.
Float32List rasterize64x64(List<GradingStroke> strokes) {
  const size = 64;
  final grid = Float32List(size * size);
  if (strokes.isEmpty) return grid;

  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;
  for (final st in strokes) {
    for (final p in st.points) {
      if (p.x < minX) minX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.x > maxX) maxX = p.x;
      if (p.y > maxY) maxY = p.y;
    }
  }
  if (!minX.isFinite) return grid;
  final span = math.max(math.max(maxX - minX, maxY - minY), 1e-4);
  final pad = 4.0;
  final drawSpan = size - 2 * pad;

  void stamp(double x, double y) {
    final gx = (pad + ((x - minX) / span) * drawSpan).round().clamp(1, size - 2);
    final gy = (pad + ((y - minY) / span) * drawSpan).round().clamp(1, size - 2);
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        final v = (dx == 0 && dy == 0) ? 1.0 : 0.6;
        final idx = (gy + dy) * size + (gx + dx);
        if (v > grid[idx]) grid[idx] = v;
      }
    }
  }

  for (final st in strokes) {
    final pts = st.points;
    if (pts.isEmpty) continue;
    stamp(pts.first.x, pts.first.y);
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final dist = math.sqrt((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y));
      final steps = math.max(1, (dist / (span / size) * 2).ceil());
      for (var s = 1; s <= steps; s++) {
        final u = s / steps;
        stamp(a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u);
      }
    }
  }
  return grid;
}

/// Cosine similarity between two L2-normalized feature vectors.
double cosineSimilarity(Float32List a, Float32List b) {
  final n = math.min(a.length, b.length);
  var dot = 0.0;
  for (var i = 0; i < n; i++) {
    dot += a[i] * b[i];
  }
  return dot;
}

/// One decoded character span from CTC alignment.
class CtcSpan {
  const CtcSpan({
    required this.symbol,
    required this.startStep,
    required this.endStep,
    required this.confidence,
  });

  final String symbol;
  final int startStep;
  final int endStep;
  final double confidence;
}

/// Output of CTC greedy decoding across time/spatial slices.
class CtcDecodeResult {
  const CtcDecodeResult({
    required this.text,
    required this.confidence,
    required this.spans,
  });

  final String text;
  final double confidence;
  final List<CtcSpan> spans;
}

/// Standard CTC greedy collapse (collapses consecutive repeats and drops
/// [blankIndex]) while preserving `[startStep, endStep]` alignment spans.
CtcDecodeResult ctcGreedyDecode(
  List<List<double>> stepProbs,
  List<String> vocab, {
  int blankIndex = 0,
}) {
  if (stepProbs.isEmpty || vocab.isEmpty) {
    return const CtcDecodeResult(text: '', confidence: 0.0, spans: []);
  }
  final spans = <CtcSpan>[];
  int? prevClass;
  int? spanStart;
  var spanConfSum = 0.0;
  var spanSteps = 0;

  void flush(int endStep) {
    final pc = prevClass;
    final ss = spanStart;
    if (pc != null && pc != blankIndex && ss != null && pc < vocab.length) {
      spans.add(CtcSpan(
        symbol: vocab[pc],
        startStep: ss,
        endStep: endStep,
        confidence: spanSteps > 0 ? spanConfSum / spanSteps : 0.0,
      ));
    }
    spanStart = null;
    spanConfSum = 0.0;
    spanSteps = 0;
  }

  for (var t = 0; t < stepProbs.length; t++) {
    final row = stepProbs[t];
    if (row.isEmpty) continue;
    var bestIdx = 0;
    var bestVal = row[0];
    for (var i = 1; i < row.length; i++) {
      if (row[i] > bestVal) {
        bestVal = row[i];
        bestIdx = i;
      }
    }
    if (bestIdx == prevClass) {
      if (bestIdx != blankIndex) {
        spanConfSum += bestVal;
        spanSteps++;
      }
    } else {
      flush(t - 1);
      prevClass = bestIdx;
      if (bestIdx != blankIndex) {
        spanStart = t;
        spanConfSum = bestVal;
        spanSteps = 1;
      }
    }
  }
  flush(stepProbs.length - 1);

  final text = [for (final s in spans) s.symbol].join();
  final conf = spans.isEmpty ? 0.0 : spans.fold(0.0, (a, s) => a + s.confidence) / spans.length;
  return CtcDecodeResult(text: text, confidence: conf, spans: spans);
}
