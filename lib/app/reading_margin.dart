/// Which ink is read (`nf-hint-breathing` D8, which fills this file).
library;

import '../ink/model.dart';

/// The strokes of [strokes] that belong to the answer in [frame]. Never
/// empty when [strokes] is not: the callers grade what comes back. Stub: all.
List<InkStroke> readInk(List<InkStroke> strokes, LessonFrame frame) => strokes;
