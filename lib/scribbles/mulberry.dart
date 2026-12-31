/// The random numbers of Scribbles, written here and not taken from
/// `dart:math`, so a seed gives the same page in every build and on the web.
library;

const int _mask = 0xFFFFFFFF;

/// 32-bit product: JavaScript's numbers lose the low bits of a plain one.
int _imul(int a, int b) {
  final low = (a & 0xFFFF) * b;
  final high = (((a >> 16) & 0xFFFF) * (b & 0xFFFF)) & 0xFFFF;
  return (low % 0x100000000 + high * 0x10000) % 0x100000000;
}

int _xor(int a, int b) => (a ^ b) & _mask;

/// One number from several (the look of a showing: deck seed, epoch, place).
int hash32(Iterable<int> parts) {
  var h = 0x811C9DC5;
  for (final p in parts) {
    for (var i = 0; i < 4; i++) {
      h = _imul(_xor(h, (p >> (8 * i)) & 0xFF), 0x01000193);
    }
  }
  h = _imul(_xor(h, h >> 16), 0x85EBCA6B);
  h = _imul(_xor(h, h >> 13), 0xC2B2AE35);
  return _xor(h, h >> 16);
}

/// [hash32] of a text's characters.
int hashText(String s) => hash32(s.codeUnits);

/// mulberry32 by Tommy Ettinger (public domain).
class Mulberry32 {
  Mulberry32(int seed) : _a = seed & _mask;

  /// A stream of its own for one kind of choice, so that one more try at the
  /// layout does not change the inks.
  Mulberry32.stream(int seed, String purpose) : this(hash32([seed, hashText(purpose)]));

  int _a;

  int nextInt32() {
    _a = (_a + 0x6D2B79F5) & _mask;
    var t = _imul(_xor(_a, _a >> 15), _a | 1);
    t = _xor(t, (t + _imul(_xor(t, t >> 7), t | 61)) & _mask);
    return _xor(t, t >> 14);
  }

  /// In [0, 1).
  double next() => nextInt32() / 4294967296;

  int below(int n) => (next() * n).floor();
  double between(double a, double b) => a + (b - a) * next();
  bool chance(double p) => next() < p;
  T pick<T>(List<T> of) => of[below(of.length)];

  /// One of [of], each as likely as its [weight].
  T weighted<T>(List<T> of, double Function(T) weight) {
    var total = 0.0;
    for (final x in of) {
      total += weight(x);
    }
    var at = next() * total;
    for (final x in of) {
      at -= weight(x);
      if (at < 0) return x;
    }
    return of.last;
  }

  List<T> shuffled<T>(Iterable<T> of) {
    final l = of.toList();
    for (var i = l.length - 1; i > 0; i--) {
      final j = below(i + 1);
      final x = l[i];
      l[i] = l[j];
      l[j] = x;
    }
    return l;
  }
}
