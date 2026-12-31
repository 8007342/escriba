/// The notebook UI kit: every control looks and works like pen on paper.
///
/// * Text sits on the ruled lines ([HandText], [OnRules], [RuledPage]).
/// * Choose by ticking a hand-drawn box ([InkCheckbox], [CheckLine]) or by
///   circling a word ([Circled]); remove by crossing out ([CrossOutItem]).
/// * Navigate by sticky tabs ([MarkerTab]) and dog-eared corners ([DogEar]).
/// * Decorate with [Highlighter], [HandUnderline], [MarginNote], doodles.
///
/// Marks drawn with a pen or finger are recognised by simple geometry in
/// `gestures.dart`; each control only listens inside its own box, so the
/// writing canvas is never affected.
library;

export 'cross_out.dart';
export 'fountain_pen.dart';
export 'gestures.dart';
export 'ink_checkbox.dart';
export 'marker_tab.dart';
export 'marks.dart';
export 'raster_paint.dart';
export 'ruled.dart';
export 'sketch.dart';
export 'theme.dart';
