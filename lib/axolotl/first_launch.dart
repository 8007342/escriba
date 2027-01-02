/// Whether the axolotl comes first, and the learner's own one afterwards
/// (`r4-axolotl/design.md` D4 to D6).
library;

import 'dart:async';
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../app/services.dart';
import '../app/writing_size.dart' show WritingSize;
import 'tells.dart';

class FirstLaunch extends ChangeNotifier {
  FirstLaunch._(this.s) {
    _erasures = s.erasures;
    s.addListener(_servicesChanged);
  }

  static Future<FirstLaunch> of(AppServices s) async {
    final f = FirstLaunch._(s);
    await f._look();
    return f;
  }

  /// The note that it was here: `{strokes, tells}`, or `{passed: true}`.
  static const prefKey = 'axolotl';

  final AppServices s;
  late int _erasures;
  late (List<String>, List<String>) _languages;
  bool _due = false, _begun = false, _gone = false;
  DrawingTells? _tells;

  /// The page with the axolotl has its turn.
  bool get due => _due;

  /// The learner's own, in the space of the box (null: none).
  List<List<Offset>>? get drawing => _drawing;
  List<List<Offset>>? _drawing;

  /// The page lies open before the learner.
  final ValueNotifier<bool> shown = ValueNotifier(false);

  /// The language to speak to a screen reader in.
  String get language => s.understood.first;

  Future<void> _look() async {
    _languages = (s.profile.knownLanguages, s.profile.targetScripts);
    final note = await s.repo.pref(prefKey);
    final fresh = note == null && !_hasHistory && !await s.repo.hasProfile() && await s.repo.attemptCount() == 0;
    if (_gone) return;
    _drawing = _read(note);
    _begun = false;
    _due = fresh && !_hasHistory;
  }

  /// Practice writes proficiency by itself for a new learner: that is none.
  bool get _hasHistory => s.states.isNotEmpty || s.practiceDays.isNotEmpty;

  void _servicesChanged() {
    if (s.erasures != _erasures) {
      _erasures = s.erasures;
      _due = false;
      unawaited(_look().then((_) => _gone ? null : notifyListeners()));
      return;
    }
    if (!_due || _begun) return;
    final l = (s.profile.knownLanguages, s.profile.targetScripts);
    if (!_hasHistory && listEquals(l.$1, _languages.$1) && listEquals(l.$2, _languages.$2)) return;
    // It came from another device.
    _due = false;
    notifyListeners();
  }

  /// The pen came down: from now on the page is not taken away.
  void begin() => _begun = true;

  /// The axolotl is drawn.
  void drawn(List<List<Offset>> strokes, DrawingTells tells) {
    if (!_due) return;
    _drawing = strokes;
    _tells = tells;
    _leave({'strokes': _write(strokes), 'tells': tells.toJson()});
  }

  /// The learner went on without it.
  void passBy() {
    if (_due) _leave({'passed': true});
  }

  void _leave(Map<String, Object?> note) {
    _due = false;
    unawaited(s.repo.putPref(prefKey, note));
    notifyListeners();
  }

  /// Takes what the drawing told as the settings to start with, where the
  /// learner has set nothing. Called as the page turns.
  void applyTells() {
    final t = _tells;
    _tells = null;
    if (t == null) return;
    if (t.input case final input?) s.noteInput(input);
    final now = s.profile.settings;
    final pen = now[SettingKeys.pen];
    final start = {
      // Only the hand: the rest of the pen stays unset.
      if (t.leftHanded == true && !(pen is Map && pen.containsKey('leftHanded')))
        SettingKeys.pen: {if (pen is Map) ...pen.cast<String, Object?>(), 'leftHanded': true},
      if (t.size case final WritingSize size? when !now.containsKey(SettingKeys.writingSize)) SettingKeys.writingSize: size.name,
    };
    if (start.isNotEmpty) unawaited(s.updateProfile(s.profile.copyWith(settings: {...now, ...start})));
  }

  static List<List<int>> _write(List<List<Offset>> strokes) => [
    for (final s in strokes) [for (final p in s) ...[(p.dx * 1000).round(), (p.dy * 1000).round()]],
  ];

  static List<List<Offset>>? _read(Object? note) {
    if (note is! Map || note['strokes'] is! List) return null;
    try {
      final out = [
        for (final s in (note['strokes'] as List).cast<List>())
          [for (var i = 0; i + 1 < s.length; i += 2) Offset((s[i] as num) / 1000, (s[i + 1] as num) / 1000)],
      ];
      return out.isEmpty ? null : out;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _gone = true;
    s.removeListener(_servicesChanged);
    shown.dispose();
    super.dispose();
  }
}
