import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';

/// The "Scribbles" section of the quick settings: next scribble, hints and
/// topic. Stub: `nf-scribbles` fills this file.
List<Widget> rows(BuildContext context, PracticeViewModel vm) => [
  ?_next(context, vm),
  ?_hints(context, vm),
  ?_about(context, vm),
];

/// "next scribble: off · slow · fast" (`scribble.next`).
Widget? _next(BuildContext context, PracticeViewModel vm) => null;

/// "hints: off · few · lots" (`scribble.hints`).
Widget? _hints(BuildContext context, PracticeViewModel vm) => null;

/// "about: my topics · …" (`scribble.topic`).
Widget? _about(BuildContext context, PracticeViewModel vm) => null;
