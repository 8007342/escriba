/// When help comes to a scribble (`r3-scribble-flow` D1): one clock for the
/// notes around the page and for the box, late and in order. It starts again
/// whenever the learner writes, taps or listens.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../app/hint_sequence.dart';
import '../learning/hint_timing.dart' show HintProgress;

/// How many notes lie on the page.
enum ScribbleHints {
  off,
  low,
  full;

  /// The stored setting. Before `r3-scribble-flow` the steps were called
  /// "few" and "lots"; only who changed it has one stored.
  static ScribbleHints of(Object? stored) => switch (stored) {
    'few' => low,
    'lots' => full,
    _ => values.asNameMap()[stored] ?? off,
  };
}

/// The waits, as shares of a card's own wait for the same word and learner.
abstract final class FlowTiming {
  /// Until the Low notes: this many times as long as the box of a card stays
  /// blank, in these limits.
  static const stretch = 10;
  static const least = Duration(seconds: 20), most = Duration(seconds: 45);

  /// From there until the word flashes, and from the flash to the model.
  static const flash = 1.25, model = 1.0;

  static Duration calm(HintInputs i) {
    final d = hintWaits(i).blank * stretch;
    return d < least ? least : d > most ? most : d;
  }
}

class HintFlow extends ChangeNotifier {
  /// [box]: the writing box's help, which must not move by itself.
  HintFlow(this.box, {required this.prefs});

  final HintSequence box;
  final HintPrefs Function() prefs;

  ScribbleHints _notes = ScribbleHints.off;

  /// The notes that lie on the page now.
  ScribbleHints get notes => _notes;

  Duration _calm = FlowTiming.least, _strokes = Duration.zero;
  Duration get calm => _calm;

  bool _on = false, _shown = false, _pen = false, _voice = false, _flashed = false;
  Timer? _timer;

  /// Another scribble, opening with [from].
  void start(ScribbleHints from, HintInputs i) {
    _calm = FlowTiming.calm(i);
    final w = hintWaits(i, box.config);
    _strokes = w.fadeIn + w.full;
    _notes = from;
    _flashed = false;
    _on = true;
    _arm();
    notifyListeners();
  }

  /// A hint icon was tapped: the next notes at once.
  void more() => _show(switch (_notes) {
    ScribbleHints.off => ScribbleHints.low,
    _ => ScribbleHints.full,
  }, asked: true);

  /// The notes the learner chose to start with, while the page is still new.
  void startWith(ScribbleHints v) => _show(v);

  /// The notes last shown came by a tap.
  bool get asked => _asked;
  bool _asked = false;

  void _show(ScribbleHints v, {bool asked = false}) {
    if (v != _notes) {
      _notes = v;
      _asked = asked;
      notifyListeners();
    }
    _arm();
  }

  /// The learner did something: the present wait begins again.
  void touched() => _arm();

  /// Something new can be shown (the strokes have arrived).
  void look() {
    if (_timer == null) _arm();
  }

  set pen(bool down) {
    _pen = down;
    _arm();
  }

  set voice(bool speaks) {
    if (_voice == speaks) return;
    _voice = speaks;
    _arm();
  }

  set shown(bool v) {
    _shown = v;
    _arm();
  }

  /// False while there is a verdict: nothing comes.
  set on(bool v) {
    _on = v;
    _arm();
  }

  void stop() => on = false;

  /// A wait is running.
  bool get waits => _timer != null;

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  void _arm() {
    _timer?.cancel();
    _timer = null;
    if (!_on || !_shown || _pen || _voice) return;
    final next = _next;
    if (next == null) return;
    _timer = Timer(next.$1 * prefs().speed.waits, () {
      _timer = null;
      next.$2();
      _arm();
    });
  }

  /// What comes next if nobody touches the page, and after how long.
  (Duration, VoidCallback)? get _next {
    final p = prefs();
    // The model is there: the learner asked for it, or it has come last. Its
    // strokes never come over writing by themselves.
    if (box.step == HintStep.fadeIn || box.step == HintStep.full) {
      if (box.strokesByThemselves && box.canTap && p.upTo(HintProgress.strokes)) return (_strokes, box.tap);
    }
    if (_notes == ScribbleHints.off) {
      return p.upTo(HintProgress.glimpse) ? (_calm, () => _show(ScribbleHints.low)) : null;
    }
    return switch (box.step) {
      HintStep.blank when !_flashed => p.upTo(HintProgress.glimpse)
          ? (
              _calm * FlowTiming.flash,
              () {
                _flashed = true;
                box.glimpse();
              },
            )
          : null,
      HintStep.blank || HintStep.flash || HintStep.blankAgain => p.upTo(HintProgress.letter) ? (_calm * FlowTiming.model, box.tap) : null,
      _ => null,
    };
  }
}
