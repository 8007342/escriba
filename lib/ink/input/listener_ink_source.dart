// Pointer capture through a Flutter `Listener`.
//
// Adapted from arabiya's InkCanvas (lib/src/ink/ink_canvas.dart, GPL-3.0):
// a Listener for raw events, an empty-pan GestureDetector to win the gesture
// arena, pressure normalised by pressureMin/Max, one per-attempt µs timeline.
// Improved per docs/research/stylus-and-grading.md §2.4: sticky pen mode
// (hover counts), pen-down cancels a touch stroke, large contacts rejected,
// eraser end mapped (web reports it as buttons & 32), absent-unless-varies
// pressure (applied in InkController.endStroke).
//
// Flutter web already expands getCoalescedEvents() into separate
// PointerMoveEvents, each with its own timestamp, so every move is a sample.

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../ink_controller.dart';
import '../model.dart';
import 'ink_input_source.dart';

/// Web reports the pen's eraser end as this buttons bit (flutter#187532).
const int kEraserButtonBit = 32;

class ListenerInkSource implements InkInputSource {
  ListenerInkSource(this.controller, {this.palmRadius = 24, this.enabled = true});

  @override
  final InkController controller;

  /// Touches whose contact radius (logical px) exceeds this are palms.
  final double palmRadius;

  /// When false, events are ignored (e.g. during a demo replay).
  bool enabled;

  int? _pointer; // the pointer currently inking
  int? _eraser; // an eraser pointer that is down
  final Set<int> _pensDown = {};

  /// Maps a pointer event to an ink kind.
  static InkPointerKind kindOf(PointerEvent e) {
    switch (e.kind) {
      case PointerDeviceKind.invertedStylus:
        return InkPointerKind.eraser;
      case PointerDeviceKind.stylus:
        return (e.buttons & kEraserButtonBit) != 0 ? InkPointerKind.eraser : InkPointerKind.pen;
      case PointerDeviceKind.mouse:
      case PointerDeviceKind.trackpad:
        return InkPointerKind.mouse;
      case PointerDeviceKind.touch:
      case PointerDeviceKind.unknown:
        return InkPointerKind.touch;
    }
  }

  static bool isPen(PointerEvent e) =>
      e.kind == PointerDeviceKind.stylus || e.kind == PointerDeviceKind.invertedStylus;

  /// Converts [e] to a raw sample on the controller's timeline. Pressure is
  /// normalised by the reported range, null when there is no range.
  InkSample sampleOf(PointerEvent e) {
    final pen = isPen(e);
    final range = e.pressureMax - e.pressureMin;
    final hover = e is PointerHoverEvent;
    return InkSample(
      x: e.localPosition.dx,
      y: e.localPosition.dy,
      tMicros: controller.timeOf(e.timeStamp),
      pressure: !hover && range > 0 ? ((e.pressure - e.pressureMin) / range).clamp(0.0, 1.0) : null,
      tilt: pen ? e.tilt : null,
      azimuth: pen && e.orientation != 0 ? e.orientation : null,
      buttons: e.buttons,
    );
  }

  /// Feeds one pointer event. Public so tests and other sources can drive it.
  void handle(PointerEvent e) {
    if (!enabled) return;
    switch (e) {
      case PointerHoverEvent():
        _hover(e);
      case PointerDownEvent():
        _down(e);
      case PointerMoveEvent():
        _move(e);
      case PointerUpEvent():
        _up(e, cancelled: false);
      case PointerCancelEvent():
        _up(e, cancelled: true);
      default:
        break;
    }
  }

  void _hover(PointerHoverEvent e) {
    if (!isPen(e)) return;
    controller.notePen(hover: true);
    controller.addHover(sampleOf(e));
  }

  void _down(PointerDownEvent e) {
    final kind = kindOf(e);
    final active = controller.activeStroke;
    if (kind == InkPointerKind.pen || kind == InkPointerKind.eraser) {
      _pensDown.add(e.pointer);
      controller.notePen();
      // A pen arriving cancels an in-progress touch stroke (likely the palm).
      if (active != null && active.kind == InkPointerKind.touch) {
        controller.cancelStroke();
        _pointer = null;
      }
      if (kind == InkPointerKind.eraser) {
        // v1: the eraser end undoes the last stroke.
        _eraser = e.pointer;
        controller.undo();
        return;
      }
    }
    if (_pointer != null && controller.activeStroke != null) return; // one inking pointer
    switch (kind) {
      case InkPointerKind.touch:
        if (_pensDown.isNotEmpty) return;
        if (controller.penSeen && !controller.allowTouch) return;
        if (e.radiusMajor > palmRadius) return;
      case InkPointerKind.mouse:
        if ((e.buttons & kPrimaryMouseButton) == 0) return;
      default:
        break;
    }
    _pointer = e.pointer;
    controller.beginStroke(kind, sampleOf(e));
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer || controller.activeStroke == null) return;
    if (controller.activeStroke!.kind == InkPointerKind.touch && e.radiusMajor > palmRadius) {
      controller.cancelStroke(); // the contact grew into a palm
      _pointer = null;
      return;
    }
    controller.addSample(sampleOf(e));
  }

  void _up(PointerEvent e, {required bool cancelled}) {
    _pensDown.remove(e.pointer);
    if (e.pointer == _eraser) {
      _eraser = null;
      return;
    }
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (controller.activeStroke == null) return;
    if (cancelled) {
      controller.cancelStroke();
    } else {
      // Up events report pressure 0 on web; let the stroke gap-fill it.
      controller.endStroke(sampleOf(e).copyWith(clearPressure: true));
    }
  }

  @override
  Widget wrap(Widget child) => Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: handle,
        onPointerMove: handle,
        onPointerUp: handle,
        onPointerCancel: handle,
        onPointerHover: handle,
        // Empty pan handlers claim the gesture arena so an ancestor
        // scrollable cannot steal the drag while the learner writes.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) {},
          onPanUpdate: (_) {},
          onPanEnd: (_) {},
          child: child,
        ),
      );
}
