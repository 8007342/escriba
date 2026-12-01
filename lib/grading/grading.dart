/// Handwriting grading (design D4–D6). `grading_core.dart` exports only the
/// pure-Dart parts.
library;

export 'grading_core.dart';
export 'handwriting_grader.dart';
export 'neural_recognizer.dart';
export 'neural_recognizer_stub.dart' if (dart.library.js_interop) 'neural_recognizer_web.dart';
export 'render/reference_renderer.dart';
export 'word_grader.dart';
