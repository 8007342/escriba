/// When something was changed, comparable between devices whose clocks
/// disagree: a hybrid logical clock (openspec/changes/progress-sync, D1).
class Stamp implements Comparable<Stamp> {
  const Stamp(this.ms, this.count, this.device);

  /// Older than every other stamp.
  static const zero = Stamp(0, 0, '');

  /// Milliseconds since 1970, UTC; never lower than a stamp it follows.
  final int ms;

  /// Orders changes within one millisecond.
  final int count;

  /// Breaks ties, so that all devices choose alike.
  final String device;

  @override
  int compareTo(Stamp o) {
    if (ms != o.ms) return ms.compareTo(o.ms);
    if (count != o.count) return count.compareTo(o.count);
    return device.compareTo(o.device);
  }

  bool operator >(Stamp o) => compareTo(o) > 0;

  List<Object?> toJson() => [ms, count, device];

  factory Stamp.fromJson(Object? j) {
    final l = j as List;
    return Stamp((l[0] as num).toInt(), (l[1] as num).toInt(), l[2] as String);
  }

  @override
  bool operator ==(Object other) => other is Stamp && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(ms, count, device);

  @override
  String toString() => '$ms.$count@$device';
}

/// Makes the stamps of one device.
class StampClock {
  StampClock(this.device, {DateTime Function()? now, Stamp last = Stamp.zero})
      : _now = now ?? DateTime.now,
        // Flutter 3.47 cannot name a private field here.
        // ignore: prefer_initializing_formals
        _last = last;

  /// A stamp further ahead than this does not move the device's own clock:
  /// one wrong clock must not spoil the others.
  static const trust = Duration(days: 1);

  final String device;
  final DateTime Function() _now;
  Stamp _last;

  /// To be stored, so that the clock does not run backwards after a restart.
  Stamp get last => _last;

  /// Takes note of a stamp from another device.
  void see(Stamp s) {
    if (s.ms - _now().millisecondsSinceEpoch <= trust.inMilliseconds && s > _last) _last = s;
  }

  /// The stamp of a change made now. It is newer than [replaces], the stamp
  /// of what it changes, even if that one came from a clock far ahead.
  Stamp next({Stamp replaces = Stamp.zero}) {
    final ms = _now().millisecondsSinceEpoch;
    Stamp after(Stamp s) => ms > s.ms ? Stamp(ms, 0, device) : Stamp(s.ms, s.count + 1, device);
    _last = after(_last);
    return _last > replaces ? _last : after(replaces);
  }
}
