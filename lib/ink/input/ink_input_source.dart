import 'package:flutter/widgets.dart';

import '../ink_controller.dart';

/// Something that turns pointer input over a widget into ink on an
/// [InkController].
///
/// The Listener-based source ([ListenerInkSource]) works on every platform.
/// A `dart:js_interop` enrichment channel (altitude/azimuth/twist, contact
/// size, eraser bit, predicted events) is a deferred follow-up that would
/// implement this same interface.
abstract interface class InkInputSource {
  InkController get controller;

  /// Wraps [child] so pointer input over it is captured.
  Widget wrap(Widget child);
}
