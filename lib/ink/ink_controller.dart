// The current attempt's ink: strokes, the active (wet) stroke, hover, undo.
//
// Adapted from arabiya's InkController (lib/src/ink/ink_canvas.dart,
// GPL-3.0): a ChangeNotifier owning the strokes, with a per-attempt
// microsecond timeline taken from PointerEvent.timeStamp. Extended with an
// undo log, hover buffering and the sticky-pen palm-rejection state.

import 'package:flutter/foundation.dart';

import 'input/capability_probe.dart';
import 'model.dart';
import 'scribble_erase.dart';

/// Writing activity in a slot (ink-capture spec, "Writing activity
/// events"), reported as it happens for automatic checking.
///
/// [erase]: the stroke that ended rubbed out older ink, and is gone with it;
/// it comes in place of [penUp]. [restore]: that ink is back.
enum InkEvent { penDown, penUp, cancel, undo, clear, hover, erase, restore }

class InkController extends ChangeNotifier {
  InkController({DateTime? presentedAt, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now {
    _presentedAt = presentedAt ?? _clock();
  }

  final DateTime Function() _clock;

  /// Hover samples older than this before pen-down are dropped.
  static const hoverWindowMicros = 3000000;
  static const hoverMaxSamples = 720;

  late DateTime _presentedAt;
  DateTime? _originAt;
  Duration? _origin;

  final List<InkStroke> _strokes = [];
  final List<UndoEvent> _undoLog = [];
  final List<InkSample> _hover = [];
  InkStroke? _active;

  /// The strokes before the last rubbing out, until the next one is written.
  List<InkStroke>? _before;
  List<InkStroke> _erased = const [];

  /// Tells a scribble that rubs out from writing.
  static const _scribbleErase = ScribbleErase();

  bool _allowTouch = true;
  bool _penSeen = false;
  bool _hoverSeen = false;
  int _revision = 0;
  int _dryRevision = 0;
  Set<InkStroke> _unread = const {};

  /// Called on every pen-down, pen-up, cancel, undo, clear and pen hover.
  void Function(InkEvent e)? onEvent;

  /// Effective lesson frame and surface size, published by the surface.
  LessonFrame? frame;
  double surfaceWidth = 0;
  double surfaceHeight = 0;

  // ---- read side -------------------------------------------------------

  /// All recorded strokes in order, including cancelled ones; excludes the
  /// active stroke.
  List<InkStroke> get strokes => List.unmodifiable(_strokes);

  /// Finished strokes that render as ink (not cancelled).
  List<InkStroke> get inkStrokes => _strokes.where((s) => !s.cancelled).toList(growable: false);

  /// Strokes the check did not read, too far outside the box: drawn faint.
  Set<InkStroke> get unread => _unread;
  set unread(Set<InkStroke> v) {
    if (v.isEmpty && _unread.isEmpty) return;
    _unread = v;
    _dryRevision++;
    _changed();
  }

  /// The stroke being drawn right now, if any.
  InkStroke? get activeStroke => _active;

  List<UndoEvent> get undoLog => List.unmodifiable(_undoLog);

  /// Pen hover samples since the last stroke (in-air trajectory).
  List<InkSample> get pendingHover => List.unmodifiable(_hover);

  DateTime get presentedAt => _presentedAt;

  /// Bumps on every change (sample, stroke, undo, clear, settings).
  int get revision => _revision;

  /// Bumps only when the set of finished ink strokes changes.
  int get dryRevision => _dryRevision;

  /// What the last scribble rubbed out, itself included, while [canRestore].
  List<InkStroke> get erased => _erased;
  bool get canRestore => _before != null;

  bool get canUndo => _strokes.any((s) => !s.cancelled);

  // ---- palm rejection state -------------------------------------------

  /// Whether touch may ink. Starts true; the first pen seen (including
  /// hover) turns it off until the learner turns it back on.
  bool get allowTouch => _allowTouch;
  set allowTouch(bool v) {
    if (v == _allowTouch) return;
    _allowTouch = v;
    _changed();
  }

  /// Share sticky pen mode with other writing slots on the same page.
  VoidCallback? onFirstPen;

  bool get penSeen => _penSeen;
  bool get hoverSeen => _hoverSeen;

  /// Records that a pen was seen. The first time, touch writing turns off.
  void notePen({bool hover = false}) {
    if (hover) _hoverSeen = true;
    if (_penSeen) return;
    _penSeen = true;
    _allowTouch = false;
    onFirstPen?.call();
    _changed();
  }

  // ---- timeline ----------------------------------------------------------

  /// Microseconds on the attempt timeline for a pointer [timeStamp]. The
  /// first call of an attempt fixes the origin (and [Attempt.originAt]).
  int timeOf(Duration timeStamp) {
    if (_origin == null) {
      _origin = timeStamp;
      _originAt = _clock();
    }
    return (timeStamp - _origin!).inMicroseconds;
  }

  /// Current time on the attempt timeline, for events without a pointer
  /// timestamp (undo/clear buttons). Uses the wall clock relative to origin.
  int _nowMicros() =>
      _originAt == null ? 0 : _clock().difference(_originAt!).inMicroseconds;

  // ---- write side (called by an InkInputSource) -----------------------

  void addHover(InkSample s) {
    _hoverSeen = true;
    _hover.add(s);
    final cutoff = s.tMicros - hoverWindowMicros;
    var drop = 0;
    while (drop < _hover.length && _hover[drop].tMicros < cutoff) {
      drop++;
    }
    if (_hover.length - drop > hoverMaxSamples) drop = _hover.length - hoverMaxSamples;
    if (drop > 0) _hover.removeRange(0, drop);
    // Only hold automatic check when hovering inside or immediately around the active writing box.
    final f = frame;
    if (f != null) {
      final pad = f.unit * 0.35;
      final inside = s.x >= f.left - pad && s.x <= f.right + pad && s.y >= f.top - pad && s.y <= f.bottom + pad;
      if (!inside) return;
    }
    onEvent?.call(InkEvent.hover);
  }

  /// Starts a stroke. Any active stroke is finished first.
  InkStroke beginStroke(InkPointerKind kind, InkSample first) {
    if (_active != null) endStroke();
    final hover = kind == InkPointerKind.pen ? List.of(_hover) : <InkSample>[];
    _hover.clear();
    _active = InkStroke(kind, samples: [first], hoverBefore: hover);
    _changed();
    onEvent?.call(InkEvent.penDown);
    return _active!;
  }

  void addSample(InkSample s) {
    final a = _active;
    if (a == null) return;
    a.samples.add(s);
    _changed();
  }

  /// Finishes the active stroke, optionally appending [last] (the up event).
  void endStroke([InkSample? last]) {
    final a = _active;
    if (a == null) return;
    if (last != null) {
      final prev = a.samples.last;
      if (last.tMicros != prev.tMicros || last.x != prev.x || last.y != prev.y) {
        a.samples.add(last);
      }
    }
    a.normalizePressure(epsilon: CapabilityProbe.pressureEpsilon);
    _active = null;
    final f = frame;
    final out = f == null ? null : _scribbleErase.judge(a, inkStrokes, f.unit, gone: _erased);
    if (out != null) return _rubOut(out, a);
    _strokes.add(a);
    _forgetErased();
    _dryRevision++;
    _changed();
    onEvent?.call(InkEvent.penUp);
  }

  void _rubOut(RubOut out, InkStroke scribble) {
    final gone = {...out.ink, ...out.parts};
    // What comes back is the writing, without any stroke of the scratch.
    _before = [
      for (final s in out.goesOn ? _before! : _strokes)
        if (!out.parts.contains(s)) s,
    ];
    _erased = [if (out.goesOn) ..._erased, ...gone, scribble];
    _strokes.removeWhere(gone.contains);
    // The log knows "undo" of several strokes; older versions read it too.
    if (gone.isNotEmpty) _undoLog.add(UndoEvent(UndoAction.undo, scribble.upT, gone.length));
    _dryRevision++;
    _changed();
    onEvent?.call(InkEvent.erase);
  }

  /// Puts back what the last scribble rubbed out; returns whether it did.
  bool restore() {
    final before = _before;
    if (before == null || _active != null) return false;
    _strokes
      ..clear()
      ..addAll(before);
    _forgetErased();
    _dryRevision++;
    _changed();
    onEvent?.call(InkEvent.restore);
    return true;
  }

  void _forgetErased() {
    _before = null;
    _erased = const [];
  }

  /// Cancels the active stroke (palm rejection, pointer cancel). It is kept
  /// in [strokes] with `cancelled` set, and renders nothing.
  void cancelStroke() {
    final a = _active;
    if (a == null) return;
    a.cancelled = true;
    _strokes.add(a);
    _active = null;
    _changed();
    onEvent?.call(InkEvent.cancel);
  }

  /// Removes the last ink stroke; returns whether one was removed.
  bool undo() {
    final i = _strokes.lastIndexWhere((s) => !s.cancelled);
    if (i < 0) return false;
    _forgetErased();
    _strokes.removeAt(i);
    _undoLog.add(UndoEvent(UndoAction.undo, _nowMicros(), 1));
    _dryRevision++;
    _changed();
    onEvent?.call(InkEvent.undo);
    return true;
  }

  /// Removes all ink of this attempt (logged). Cancelled strokes are kept.
  void clear() {
    final removed = _strokes.where((s) => !s.cancelled).length;
    if (_active != null && !_active!.cancelled) cancelStroke();
    _strokes.removeWhere((s) => !s.cancelled);
    _forgetErased();
    _undoLog.add(UndoEvent(UndoAction.clear, _nowMicros(), removed));
    _dryRevision++;
    _changed();
    onEvent?.call(InkEvent.clear);
  }

  /// Starts a new attempt: drops all strokes, the log and the timeline.
  /// Palm-rejection state (pen seen, allow touch) persists for the session.
  void startAttempt({DateTime? presentedAt}) {
    _strokes.clear();
    _forgetErased();
    _unread = const {};
    _undoLog.clear();
    _hover.clear();
    _active = null;
    _origin = null;
    _originAt = null;
    _presentedAt = presentedAt ?? _clock();
    _dryRevision++;
    _changed();
  }

  /// Snapshot of the attempt so far (the active stroke is not included).
  Attempt toAttempt({
    required String id,
    required String itemId,
    required String script,
    required String styleId,
    required Assistance assistance,
    LessonFrame? frame,
    double devicePixelRatio = 1,
    String userAgent = '',
    String renderer = '',
  }) {
    final strokes = [for (final s in _strokes) s.copy()];
    return Attempt(
      id: id,
      itemId: itemId,
      script: script,
      styleId: styleId,
      assistance: assistance,
      presentedAt: _presentedAt,
      originAt: _originAt ?? _presentedAt,
      frame: frame ??
          this.frame ??
          LessonFrame.fitted(surfaceWidth, surfaceHeight),
      caps: CapabilityProbe.measure(
        strokes,
        hoverSeen: _hoverSeen,
        devicePixelRatio: devicePixelRatio,
        surfaceWidth: surfaceWidth,
        surfaceHeight: surfaceHeight,
        userAgent: userAgent,
        renderer: renderer,
      ),
      strokes: strokes,
      undoLog: List.of(_undoLog),
    );
  }

  void _changed() {
    _revision++;
    notifyListeners();
  }
}
