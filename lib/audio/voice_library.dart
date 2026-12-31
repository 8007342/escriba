/// Brings better voices to the device: by itself where that costs nothing,
/// with one tap where the browser cannot tell, never on a mobile connection.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'piper_voices.dart';

/// What the connection allows.
enum Fetching { byItself, onATap, never }

/// From `navigator.connection` ([type] null: not told, as in Safari, Firefox,
/// and Chrome on computers). A phone's connection may be shared by Bluetooth.
Fetching fetchingOn({String? type, bool saveData = false, bool online = true}) {
  if (!online) return Fetching.never;
  return switch (type) {
    'cellular' || 'wimax' || 'bluetooth' || 'none' => Fetching.never,
    'wifi' || 'ethernet' => saveData ? Fetching.onATap : Fetching.byItself,
    _ => Fetching.onATap,
  };
}

/// What the page shows: better voices to be had, or on their way.
@immutable
class VoiceOffer {
  const VoiceOffer(this.locales, this.bytes, {this.progress});

  /// The languages, the one practised now first.
  final List<String> locales;

  /// What is still to be fetched.
  final int bytes;

  /// 0 to 1 while they are fetched after a tap, else null.
  final double? progress;

  @override
  bool operator ==(Object other) =>
      other is VoiceOffer && listEquals(other.locales, locales) && other.bytes == bytes && other.progress == progress;

  @override
  int get hashCode => Object.hash(Object.hashAll(locales), bytes, progress);
}

/// The device's side.
abstract class VoiceStore {
  Fetching get fetching;

  /// Null: this browser cannot keep or run voices. [free]: bytes left, -1 if
  /// not told. [have]: bytes here, per voice.
  Future<({int free, Map<String, int> have})?> look();

  /// Fetches the next piece of [v]: how much is here then, or null when it
  /// failed.
  Future<int?> piece(PiperVoice v);

  /// Completes when nobody writes, listens or looks away.
  Future<void> idle();
}

class VoiceLibrary {
  VoiceLibrary(this.store, {required this.onReady, this.needs = _always});

  final VoiceStore store;
  final void Function(PiperVoice v) onReady;

  /// Whether a language needs a better voice than the browser has.
  final bool Function(String locale) needs;
  static bool _always(String _) => true;

  final ValueNotifier<VoiceOffer?> offer = ValueNotifier(null);

  static const retries = [Duration(seconds: 30), Duration(minutes: 2), Duration(minutes: 10)];

  List<String> _wanted = const [];
  final Set<String> _used = {};
  final Set<String> _tapped = {};
  final Map<String, int> _have = {};
  bool _running = false;
  bool _again = false;
  bool _off = false;
  int _failed = 0;
  Timer? _later;

  bool ready(PiperVoice v) => (_have[v.id] ?? 0) >= v.size;

  /// The languages being learned, the one practised now first.
  void want(List<String> locales) {
    final seen = <String>{};
    final list = [
      for (final l in locales)
        if (PiperVoice.of(l) case final v? when seen.add(v.id)) l,
    ];
    if (listEquals(list, _wanted)) return;
    _wanted = list;
    unawaited(run());
  }

  /// [locale] is spoken now. Only then a voice for it is fetched or offered:
  /// a new profile has many languages ticked that nobody has opened yet.
  void use(String locale) {
    final v = PiperVoice.of(locale);
    if (v == null || !_used.add(v.id) || ready(v)) return;
    unawaited(run());
  }

  /// One tap on the offer. [locale]: only that language.
  void accept([String? locale]) {
    _tapped.addAll(locale == null ? [for (final l in offer.value?.locales ?? _wanted) PiperVoice.of(l)!.id] : [?PiperVoice.of(locale)?.id]);
    _failed = 0;
    unawaited(run());
  }

  /// Looks what is missing and fetches what may be fetched. Called again when
  /// the connection changes.
  Future<void> run() async {
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    _later?.cancel();
    try {
      do {
        _again = false;
        await _round();
      } while (_again && !_off);
    } catch (_) {
      // Another time.
    } finally {
      _running = false;
    }
  }

  List<String> get _missing => [
    for (final l in _wanted)
      if (PiperVoice.of(l) case final v? when _used.contains(v.id) && !ready(v) && needs(l)) l,
  ];

  Future<void> _round() async {
    if (_wanted.isEmpty) return _show(null);
    final here = await store.look();
    if (here == null || _off) return _show(null);
    final had = {
      for (final v in PiperVoice.all.values)
        if (ready(v)) v.id,
    };
    _have.addAll(here.have);
    // The language practised now first.
    for (final v in {for (final l in _wanted) PiperVoice.of(l)!, ...PiperVoice.all.values}) {
      if (ready(v) && !had.contains(v.id)) onReady(v);
    }
    var free = here.free;
    while (!_off && !_again) {
      final fetching = store.fetching;
      final missing = _missing;
      // Room for the voice twice over besides itself: the browser throws
      // everything away when it runs out.
      bool fits(PiperVoice v) => free < 0 || free > v.size * 3;
      final next = [
        for (final l in missing)
          if (PiperVoice.of(l) case final v?
              when fits(v) && fetching != Fetching.never && (fetching == Fetching.byItself || _tapped.contains(v.id)))
            v,
      ].firstOrNull;
      if (next == null) {
        final open = [
          for (final l in missing)
            if (fits(PiperVoice.of(l)!)) l,
        ];
        return _show(open.isEmpty || fetching == Fetching.never ? null : VoiceOffer(open, _left(open)));
      }
      _show(_tapped.contains(next.id) ? VoiceOffer(missing, _left(missing), progress: (_have[next.id] ?? 0) / next.size) : null);
      await store.idle();
      if (_off || store.fetching == Fetching.never) continue;
      final before = _have[next.id] ?? 0;
      final now = await store.piece(next);
      if (now == null) {
        if (_failed < retries.length) _later = Timer(retries[_failed++], () => unawaited(run()));
        final left = _missing;
        // Quietly: the offer comes back, with only the rest to fetch.
        return _show(_tapped.contains(next.id) ? VoiceOffer(left, _left(left)) : null);
      }
      if (now > before) _failed = 0;
      free = free < 0 ? free : free - (now - before);
      _have[next.id] = now;
      if (ready(next)) onReady(next);
    }
  }

  int _left(List<String> locales) => [
    for (final l in locales) PiperVoice.of(l)!.size - (_have[PiperVoice.of(l)!.id] ?? 0),
  ].fold(0, (a, b) => a + b);

  void _show(VoiceOffer? o) {
    if (!_off) offer.value = o;
  }

  void dispose() {
    _off = true;
    _later?.cancel();
    offer.dispose();
  }
}
