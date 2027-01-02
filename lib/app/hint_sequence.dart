/// The help of the open card, step by step (`nf-hint-breathing` D3 to D5).
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:clock/clock.dart';
import 'package:flutter/animation.dart' show Curve, Curves;
import 'package:flutter/foundation.dart';

import '../learning/hint_timing.dart';

export '../learning/hint_timing.dart' show HintInputs, HintPrefs, HintStep, HintTimingConfig, HintWaits, hintWaits;

/// What the third icon of the rail shows.
enum HintIcon { closedEye, openEye, pencil }

/// The steps of the writing box's help: blank, a glimpse of the grey model,
/// blank, the model appearing along the writing direction, the whole model,
/// the strokes.
///
/// Plain Dart over timers and a clock: it schedules no frame. [model],
/// [sweep] and [red] are read from the clock, and a layer that draws them
/// asks for frames only while [moving]. It stands still until a layer is
/// there ([attach]), so a page nobody sees leaves no timer behind.
///
/// The strokes come by themselves only before the learner writes: after the
/// first [penDown] only [tap] brings them, until [start] or [restart].
///
/// Who owns the ink calls [start], [penDown], [penRest], [finish] and
/// [restart]; the rail's third icon calls [tap].
class HintSequence extends ChangeNotifier {
  HintSequence({this.config = const HintTimingConfig(), this.strokesYield = false});

  /// The strokes go as soon as the pen comes down, all of them. Otherwise
  /// they go only while they are still being played; once played they stay
  /// and are wiped around it.
  final bool strokesYield;

  final HintTimingConfig config;

  /// What the learner chose, read whenever a wait begins.
  HintPrefs Function()? prefs;
  HintPrefs get _prefs => prefs?.call() ?? const HintPrefs();
  Duration _paced(Duration d) => d * _prefs.speed.waits;

  HintInputs? _inputs;
  HintWaits _waits = const HintWaits(blank: Duration.zero);
  HintStep _step = HintStep.blank;
  HintStep _reached = HintStep.blank, _seen = HintStep.blank;

  final _model = _Ramp(), _sweep = _Ramp(), _red = _Ramp();
  bool _strokes = false, _ready = false, _strokesDue = false;

  /// The strokes were drawn to their end; the learner wrote since the start.
  bool _played = false, _penned = false;
  int _run = 0;

  /// The wait or fade under way, and the pen's rest.
  Timer? _timer, _rest;
  bool _resting = false;

  /// A rest promised help that has not appeared yet.
  bool _promised = false;

  /// Called when the help promised by [penRest] appears (or a tap brought it
  /// sooner): once for each rest, not for the steps after it.
  VoidCallback? onHelp;

  /// The pen has come down and has not rested since: nothing new is shown.
  bool _writing = false;

  /// The model is appearing, or has appeared, while the learner writes.
  bool _racing = false;

  bool _shown = true;
  int _layers = 0;
  bool _finished = false;
  Completer<void>? _gone;
  bool? _startCounts;

  HintStep get step => _step;

  /// The most help that was on the page before the pen needed it: what was
  /// there when the pen came down.
  HintStep get reached => _reached;

  /// Opacity of the grey model, 0 to 1 of its full grey.
  double get model => _model.value;

  /// How far the model has appeared along the writing direction, 0 to 1.
  double get sweep => _sweep.value;

  /// Opacity of the red strokes, 0 to 1.
  double get red => _strokes ? _red.value : 0;

  /// The red strokes are shown.
  bool get strokes => _strokes;

  /// Whether the strokes may still come without being asked for.
  bool get strokesByThemselves => !_penned;

  /// The layer that plays the strokes has drawn the last one.
  void strokesPlayed() => _played = true;

  /// Counts the times the strokes were played: each play starts afresh.
  int get strokesRun => _run;

  /// Something changes with every frame: a layer must keep drawing.
  bool get moving => _model.moving || _sweep.moving || (_strokes && _red.moving);

  HintIcon get icon => switch (_step) {
    HintStep.blank || HintStep.flash || HintStep.blankAgain => HintIcon.closedEye,
    HintStep.fadeIn || HintStep.full => HintIcon.openEye,
    HintStep.strokes => HintIcon.pencil,
  };

  /// False when a tap has nothing more to show.
  bool get canTap => icon != HintIcon.openEye || _ready;

  /// The name stored as the attempt's `meta.help` (null: not stored).
  String? get help => _inputs == null ? null : _reached.name;

  /// Whether the pen first came down while the box was still blank, so that
  /// the time to it tells how long the learner usually needs to start
  /// (design D9).
  bool get startCounts => _startCounts ?? true;

  /// How far the model must have appeared for its first ink to be seen, set by
  /// the layer that draws it. After a tap it begins there.
  double firstInk = 0;

  /// Set by the breath layer from `reduceMotionOf(context)`.
  bool reduceMotion = false;

  bool get _running => _inputs != null && _shown && _layers > 0;
  bool get _byItself => _inputs?.byItself ?? false;

  /// A layer that draws this has appeared, or gone. Safe while building: no
  /// one is notified.
  void attach() {
    if (_layers++ == 0) _resume();
  }

  void detach() {
    if (--_layers == 0) _pause();
  }

  /// A card appears.
  void start(HintInputs i) {
    _clear();
    _inputs = i;
    _waits = hintWaits(i, config);
    _reached = _seen = HintStep.blank;
    _startCounts = null;
    _ready = false;
    _enter(HintStep.blank);
    notifyListeners();
  }

  /// The card is gone, and no other is there yet.
  void stop() {
    if (_inputs == null) return;
    _clear();
    _inputs = null;
    _reached = _seen = _step = HintStep.blank;
    notifyListeners();
  }

  /// The eraser cleared the box: the steps begin again and [reached] stays.
  /// What was shown so far was seen, so it counts now. [shape]: with the
  /// whole model in the box, as the eye would show it.
  void restart({bool shape = false}) {
    if (_inputs == null) return;
    _reach(_seen);
    // The learner starts again from the eraser, not from the card.
    if (_startCounts != null) _startCounts = false;
    _clear();
    _enter(shape ? HintStep.full : HintStep.blank);
    notifyListeners();
  }

  /// The card is on screen, or not: hidden, the sequence stands still.
  void setShown(bool shown) {
    if (shown == _shown) return;
    if (!shown) {
      _pause();
      _shown = false;
      return;
    }
    _shown = true;
    _resume();
    // The notebook says so while it builds: the layers hear of it after.
    scheduleMicrotask(() {
      if (_inputs != null && _shown) notifyListeners();
    });
  }

  /// Stroke data for the open card has arrived.
  void strokesReady() {
    if (_inputs == null || _ready) return;
    _ready = true;
    if (_strokesDue && !_writing && !_finished) _enter(HintStep.strokes);
    notifyListeners();
  }

  /// A tap on the eye: the next help at once.
  void tap() {
    if (_inputs == null || _finished || !canTap) return;
    _endRest();
    _writing = false;
    _enter(icon == HintIcon.closedEye ? HintStep.fadeIn : HintStep.strokes, asked: true);
    notifyListeners();
  }

  /// Shows the glimpse now, for who keeps the waits themselves
  /// (`scribbles/hint_flow.dart`). Nothing when there is more on the page
  /// already, or with reduced motion.
  void glimpse() {
    if (_inputs == null || _finished || reduceMotion || _step != HintStep.blank) return;
    _endRest();
    _enter(HintStep.flash);
    notifyListeners();
  }

  /// The pen comes down at [at], as fractions of the box (0,0 its top left;
  /// null: the box is not laid out).
  void penDown(Offset? at) {
    if (_inputs == null) return;
    final reopened = _finished;
    if (reopened) _reopen();
    _endRest();
    _promised = false;
    _startCounts ??= _step == HintStep.blank && _reached == HintStep.blank;
    switch (_step) {
      case HintStep.blank:
        _stopWaiting();
      case HintStep.flash:
        _reach(HintStep.flash);
        _flashOut();
      case HintStep.blankAgain:
        _reach(HintStep.flash);
        _stopWaiting();
      case HintStep.fadeIn:
        _racing = true;
        if (at == null || _sweep.value > _along(at)) {
          _reach(HintStep.fadeIn);
        } else if (_glimpsed) {
          _reach(HintStep.flash);
        }
      case HintStep.full:
        _reach(_racing ? HintStep.fadeIn : HintStep.full);
        _stopWaiting();
      case HintStep.strokes:
        _reach(HintStep.strokes);
    }
    _writing = _penned = true;
    _strokesDue = false;
    final yields = _strokes && (strokesYield || !_played);
    if (yields) {
      _strokes = false;
      _step = HintStep.full;
    }
    if (reopened || yields) notifyListeners();
  }

  /// The pen went up and the item still looks unfinished. True when more
  /// help will come by itself if the pen stays up: [onHelp] tells when.
  bool penRest() {
    if (!_writing || _finished || !_byItself) return false;
    _resting = true;
    if (!_running) return false;
    _armRest();
    return _promised = switch (_step) {
      HintStep.blank => _prefs.upTo(reduceMotion ? HintProgress.letter : HintProgress.glimpse),
      HintStep.flash || HintStep.blankAgain => _prefs.upTo(HintProgress.letter),
      HintStep.fadeIn => true,
      HintStep.full || HintStep.strokes => false,
    };
  }

  /// The writing is complete: what is left of the help fades. Completes when
  /// it is gone. Ink that follows reopens the attempt through [penDown].
  Future<void> finish() {
    if (_finished) return _gone?.future ?? Future.value();
    if (_inputs == null) return Future.value();
    _endRest();
    _promised = false;
    _stopWaiting();
    _finished = true;
    final seen = _model.value > 0 || _strokes;
    _sweep.set(_sweep.value);
    if (!seen || reduceMotion || !_running) {
      _allGone();
      notifyListeners();
      return Future.value();
    }
    final d = Duration(milliseconds: config.goneMs);
    _model.to(0, d, Curves.easeOut);
    _red.to(0, d, Curves.easeOut);
    final gone = _gone = Completer<void>();
    _timer = Timer(d, () {
      _allGone();
      notifyListeners();
    });
    notifyListeners();
    return gone.future;
  }

  @override
  void dispose() {
    _clear();
    _inputs = null;
    super.dispose();
  }

  // ------------------------------------------------------------ the steps

  bool _glimpsed = false;

  /// Shows [s] and, when it goes on by itself, waits for the next.
  void _enter(HintStep s, {bool asked = false}) {
    _stopWaiting();
    _strokesDue = false;
    _step = s;
    if (s.index > _seen.index) _seen = s;
    if (s != HintStep.strokes) _strokes = false;
    final waits = _running && !_writing && _byItself;
    switch (s) {
      case HintStep.blank:
        _model.set(0);
        _sweep.set(0);
        if (waits) _after(_paced(_waits.blank), _blankOver);
      case HintStep.flash:
        _glimpsed = true;
        final ramp = Duration(milliseconds: config.flashRampMs);
        _sweep.set(1);
        _model
          ..set(0)
          ..to(1, ramp, Curves.easeOut);
        if (_running) _after(_waits.flash - ramp, _flashOut);
      case HintStep.blankAgain:
        _model.set(0);
        _sweep.set(0);
        if (waits && _prefs.upTo(HintProgress.letter)) _after(_paced(_waits.blankAgain), () => _enter(HintStep.fadeIn));
      case HintStep.fadeIn:
        _racing = _writing;
        _model.set(1);
        _sweep.set(reduceMotion
            ? 1
            : asked
            ? firstInk
            : 0);
        if (_running) _sweepOn(_waits.fadeIn);
      case HintStep.full:
        _model.set(1);
        _sweep.set(1);
        if (waits && !_penned && _prefs.upTo(HintProgress.strokes)) _after(_paced(_waits.full), _wantStrokes);
      case HintStep.strokes:
        _model.set(1);
        _sweep.set(1);
        _red.set(1);
        _strokes = true;
        _played = false;
        _run++;
    }
    if (!_writing) _keepPromise();
  }

  void _keepPromise() {
    if (!_promised) return;
    _promised = false;
    onHelp?.call();
  }

  /// With reduced motion there is no glimpse; its time is waited all the same.
  void _blankOver() {
    if (!reduceMotion) {
      if (_prefs.upTo(HintProgress.glimpse)) _enter(HintStep.flash);
    } else if (_prefs.upTo(HintProgress.letter)) {
      _after(_waits.flash + _paced(_waits.blankAgain), () => _enter(HintStep.fadeIn));
    }
  }

  /// The glimpse goes, at once when the pen comes down in it.
  void _flashOut() {
    if (_leaving) return;
    final ramp = Duration(milliseconds: config.flashRampMs);
    _model.to(0, ramp, Curves.easeIn);
    _after(ramp, () => _enter(HintStep.blankAgain));
    _leaving = true;
  }

  bool _leaving = false;

  void _sweepOn(Duration d) {
    if (!reduceMotion) _sweep.to(1, d, Curves.linear);
    _after(d, () => _enter(HintStep.full));
  }

  void _wantStrokes() => _ready ? _enter(HintStep.strokes) : _strokesDue = true;

  void _reach(HintStep s) {
    if (s == HintStep.blankAgain) s = HintStep.flash;
    if (s.index > _reached.index) _reached = s;
  }

  /// Where [at] lies on the way of the sweep, 0 to 1.
  double _along(Offset at) {
    final i = _inputs!;
    final x = at.dx.clamp(0.0, 1.0), y = at.dy.clamp(0.0, 1.0);
    if (!i.square) return i.rtl ? 1 - x : x;
    final n = math.max(1, i.characters);
    final k = math.min(n - 1, (x * n).floor());
    return (k + (x * n - k + y) / 2) / n;
  }

  // ------------------------------------------------------------ the clock

  void _after(Duration d, VoidCallback then) {
    _stopWaiting();
    _timer = Timer(d.isNegative ? Duration.zero : d, () {
      _timer = null;
      then();
      notifyListeners();
    });
  }

  void _stopWaiting() {
    _timer?.cancel();
    _timer = null;
    _leaving = false;
  }

  void _armRest() {
    _rest?.cancel();
    _rest = Timer(_paced(_waits.blank), () {
      _rest = null;
      _resting = _writing = false;
      // The rest was as long as a wait: on to what comes next.
      switch (_step) {
        case HintStep.blank:
          _blankOver();
        case HintStep.blankAgain:
          if (_prefs.upTo(HintProgress.letter)) _enter(HintStep.fadeIn);
        case HintStep.fadeIn || HintStep.full:
          _racing = false;
        case HintStep.flash || HintStep.strokes:
          break;
      }
      // Nothing more is on its way: the model came meanwhile.
      if (_timer == null) _keepPromise();
      notifyListeners();
    });
  }

  void _endRest() {
    _rest?.cancel();
    _rest = null;
    _resting = false;
  }

  void _pause() {
    if (_inputs == null) return;
    if (_finished) {
      _allGone();
      return;
    }
    _stopWaiting();
    _rest?.cancel();
    _rest = null;
    _model.set(_model.value);
    _sweep.set(_sweep.value);
  }

  /// Back on screen: the step it was in begins again, but no strokes are
  /// played over writing.
  void _resume() {
    if (!_running || _finished) return;
    _enter(_penned && _step == HintStep.strokes ? HintStep.full : _step);
    if (_resting) _armRest();
  }

  /// Everything has faded.
  void _allGone() {
    _stopWaiting();
    _model.set(0);
    _red.set(0);
    _strokes = false;
    _gone?.complete();
    _gone = null;
  }

  /// The learner writes on after the check: the grey model is back where it
  /// was, the strokes only when asked for.
  void _reopen() {
    _stopWaiting();
    _gone?.complete();
    _gone = null;
    _strokes = false;
    _finished = false;
    final back = Duration(milliseconds: reduceMotion ? 0 : config.goneMs);
    switch (_step) {
      case HintStep.blank || HintStep.blankAgain:
        break;
      case HintStep.flash:
        _step = HintStep.blankAgain;
      case HintStep.fadeIn:
        _model.to(1, back, Curves.easeOut);
        if (_running) _sweepOn(_waits.fadeIn * (1 - _sweep.value));
      case HintStep.full || HintStep.strokes:
        _step = HintStep.full;
        _sweep.set(1);
        _model.to(1, back, Curves.easeOut);
    }
  }

  void _clear() {
    _stopWaiting();
    _endRest();
    _gone?.complete();
    _gone = null;
    _finished = _writing = _penned = _racing = _strokes = _strokesDue = _glimpsed = _promised = false;
    _model.set(0);
    _sweep.set(0);
    _red.set(0);
  }
}

/// A value on its way to another, read from the clock.
class _Ramp {
  double _from = 0, _to = 0;
  Duration _over = Duration.zero;
  Curve _curve = Curves.linear;
  Stopwatch? _since;

  double get value {
    final since = _since;
    if (since == null) return _to;
    final t = since.elapsedMicroseconds / _over.inMicroseconds;
    return t >= 1 ? _to : _from + (_to - _from) * _curve.transform(t);
  }

  bool get moving => _since != null && _since!.elapsed < _over;

  void set(double v) {
    _to = v;
    _since = null;
  }

  void to(double v, Duration over, Curve curve) {
    _from = value;
    _to = v;
    _curve = curve;
    _over = over;
    _since = over > Duration.zero ? (clock.stopwatch()..start()) : null;
  }
}
