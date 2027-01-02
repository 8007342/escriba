/// What a check leaves on the page for the next try, and what was already told
/// of the script: the same on a practice card and on a scribble (`r4-feedback`).
library;

import 'dart:async';

import '../ink/model.dart';
import 'remarks.dart';
import 'services.dart';
import 'view_models.dart';

/// The check that is being rewritten: its sentence, and the marks whose strokes
/// are still there.
class KeptFeedback {
  (AttemptFeedbackView, List<InkStroke>)? _from;
  Set<int> _gone = const {};
  bool _empty = false;

  /// The same object as long as nothing of it changes, so that nothing is drawn
  /// again.
  AttemptFeedbackView? view;

  /// The attempt is open again: of [fb], given on [ink], this much stays.
  void open(AttemptFeedbackView fb, List<InkStroke> ink) {
    _from = (fb, ink);
    _gone = const {};
    _empty = false;
    view = fb.whileRewriting();
  }

  /// Marks go with the strokes they lie on; [now] are those on the page.
  void rubbed(Iterable<InkStroke> now) {
    final from = _from;
    if (from == null || view == null) return;
    final there = now.toSet();
    final gone = {for (final (i, s) in from.$2.indexed) if (!there.contains(s)) i};
    // Nothing is left of what was checked: no mark has a place.
    final empty = there.isEmpty || from.$2.isNotEmpty && gone.length == from.$2.length;
    // What was rubbed out does not come back with new ink.
    if (_gone.containsAll(gone) && (!empty || _empty)) return;
    _gone = _gone.union(gone);
    _empty = _empty || empty;
    view = from.$1.whileRewriting(gone: _gone, empty: _empty);
  }

  void forget() => _from = view = null;
}

/// Which remarks this learner has seen, kept with the profile, and which was
/// the last one here.
class RemarkMemory {
  RemarkMemory(this._s);

  final AppServices _s;

  /// Pages opened since the last remark.
  int _since = 1;
  String? _last;

  Set<String> get seen => {
    if (_s.profile.settings['remarks'] case final List l) ...l.cast<String>(),
  };

  /// The last one, when it was on the page before; on one page a remark may
  /// stay.
  String? get last => _since == 0 ? null : _last;

  /// Another page opens: whether a remark may be there again.
  bool opens() => ++_since > 2;

  void saw(Remark r) {
    _last = r.id;
    _since = 0;
    if (seen.contains(r.id)) return;
    unawaited(_s.setSetting('remarks', [...seen, r.id]));
  }
}
