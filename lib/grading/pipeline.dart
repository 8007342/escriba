import 'assessment.dart';
import 'config.dart';
import 'input.dart';
import 'preference.dart';
import 'quality.dart';
import 'ref_strokes.dart';
import 'reference_mask.dart';
import 'stage0.dart';
import 'stroke_order.dart';
import 'style_profile.dart';

/// The pure-Dart grading pipeline over pre-rendered reference masks:
/// stage 0 (legibility) → stroke order (when reference strokes exist) →
/// stage 1 (quality) → stage 2 (preference). Stages 1 and 2 run only on
/// legible attempts and can never change the legibility verdict.
class GradingPipeline {
  const GradingPipeline({this.config = const GradingConfig()});

  final GradingConfig config;

  Assessment run({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required ReferenceMask target,
    List<ReferenceMask> confusables = const [],
    StyleProfile? profile,
    RefGlyph? reference,
    PreferenceModel? preference,
  }) {
    final style = profile ?? StyleProfile.defaultFor('latn');
    final s0 = Stage0Verifier(config).assess(strokes, frame, target, confusables, script: style.script);
    final order = (reference != null && reference.strokes.isNotEmpty && strokes.isNotEmpty)
        ? StrokeOrderMatcher(config.strokeOrder).match(strokes, frame, reference)
        : null;
    if (!s0.legible) return order == null ? s0 : s0.copyWith(order: order);

    final quality = const QualityScorer().score(strokes, frame, target, style);
    final pref = preference?.probability(quality.scores);
    final a = config.preferenceBlend.clamp(0.0, 1.0);
    final beauty = pref == null ? quality.beauty : (1 - a) * quality.beauty + a * pref;
    final feedback = <String>[
      ...?(order == null ? null : StrokeOrderMatcher.feedbackFor(order)),
      ...s0.feedbackKeys,
      ...quality.feedbackKeys,
    ];
    final unique = <String>{...feedback}.take(config.maxFeedback).toList();
    return s0.copyWith(feedbackKeys: unique, order: order, quality: quality, preference: pref, beauty: beauty);
  }
}
