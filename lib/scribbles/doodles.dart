/// The small drawings and stick figures of a page (`r3-doodles`): what idle
/// hands add when everything else is there. They go only where the paper is
/// free, and never show what is asked.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'art_shape.dart';
import 'compose.dart';
import 'library.dart';
import 'model.dart';
import 'mulberry.dart';
import 'pictures.dart';
import 'scenes.dart';
import 'scribble_config.dart';
import 'spec.dart';

/// What the last pages had, so the next ones have something else.
class DoodleMemory {
  DoodleMemory();

  factory DoodleMemory.parse(Object? stored) {
    final m = DoodleMemory();
    if (stored is! String) return m;
    for (final page in stored.split(';')) {
      final w = page.split(' ');
      if (RegExp(r'^\d+b?$').hasMatch(w.first)) m._pages.add((w.first, w.sublist(1)));
    }
    return m;
  }

  /// How many scribbles it holds: no small drawing comes back sooner.
  static const pages = 30;

  /// The latest first: the seed, with a `b` the page beside it.
  final List<(String, List<String>)> _pages = [];

  static int _seedOf(String key) => int.parse(key.replaceFirst('b', ''));
  Set<int> _latest(int n, [int? but]) => {for (final p in _pages) if (_seedOf(p.$1) != but) _seedOf(p.$1)}.take(n).toSet();

  void showed(ScribbleSpec spec, {bool beside = false}) {
    final key = '${spec.seed}${beside ? 'b' : ''}';
    _pages.removeWhere((p) => p.$1 == key);
    _pages.insert(0, (key, doodlesOf(spec)));
    // And the one on the table, which may have a second page yet to lay out.
    final keep = _latest(pages + 1);
    _pages.removeWhere((p) => !keep.contains(_seedOf(p.$1)));
  }

  /// What the [last] pages had, but for the page with [seed] itself: laid out
  /// again it stays the same.
  Set<String> before(int seed, [int last = pages]) {
    final of = _latest(last, seed);
    return {for (final p in _pages) if (of.contains(_seedOf(p.$1))) ...p.$2};
  }

  String encode() => [for (final (seed, l) in _pages) [seed, ...l].join(' ')].join(';');
}

/// The ids of the small drawings and, with a `!`, of the scenes on [spec].
List<String> doodlesOf(ScribbleSpec spec) => [
  for (final p in spec.parts)
    ...switch (p) {
      SpecDrawing(:final id, adornment: true, hint: false) => [id],
      SpecInk(:final scene, :final stamps) => ['!$scene', for (final s in stamps) s.id],
      _ => const <String>[],
    },
];

/// [spec] with small drawings and scenes on the paper that is still free.
/// [taken]: where the app will put something else, such as the hints. The same
/// [spec], [taken] and [memory] give the same page. [spread]: it has a page
/// beside it ([sprinkleBeside]), and each has drawings of its own.
ScribbleSpec sprinkle(
  ScribbleSpec spec,
  ScribbleSentence s,
  ScribbleLibrary library, {
  required ScribblePage page,
  List<Turned> taken = const [],
  DoodleMemory? memory,
  bool spread = false,
}) => library.accents.isEmpty ? spec : _Sprinkler(spec, s, library, page, taken, memory, half: spread ? 0 : null).run();

/// The left page, where only hints will come ([taken]): a scene and a few
/// small drawings, so the notes keep their paper. Its spiral is at the right.
ScribbleSpec sprinkleBeside(
  ScribbleSentence s,
  int seed,
  ScribbleLibrary library, {
  required ScribblePage page,
  List<Turned> taken = const [],
  DoodleMemory? memory,
}) {
  final bare = _blank(page.size, seed, s.id);
  return library.accents.isEmpty ? bare : _Sprinkler(bare, s, library, page, taken, memory, half: 1).beside();
}

/// Paper with nothing on it.
ScribbleSpec _blank(Size size, int seed, [String sentence = '']) => ScribbleSpec(
  sentence: sentence,
  template: '',
  seed: seed,
  size: size,
  box: const Turned(Offset(-1e4, -1e4), Size(1, 1)),
  rail: null,
  parts: const [],
  cleared: false,
  ink: const Color(0xFF1F2E5A),
);

/// A scene and two or three small drawings on free paper of [size], away from
/// any scribble: at the foot of a page. [avoid]: names and taught words that
/// must not be drawn there.
ScribbleSpec doodleStrip(Size size, int seed, ScribbleLibrary library, {Set<String> avoid = const {}}) {
  final bare = _blank(size, seed);
  final s = ScribbleSentence(lang: '', number: 0, id: '', text: '', answer: '', mood: 'warm', avoid: avoid);
  return library.accents.isEmpty ? bare : _Sprinkler(bare, s, library, ScribblePage(size), const [], null).strip();
}

/// The paper as squares: which are free, and how many in any rectangle.
class FreePaper {
  FreePaper(this.size, Iterable<Turned> taken, {Rect? within}) : cell = size.width / 84 {
    cols = (size.width / cell).floor();
    rows = (size.height / cell).floor();
    _blocked = List.filled(cols * rows, false);
    final q = within ?? Offset.zero & size;
    for (var j = 0; j < rows; j++) {
      for (var i = 0; i < cols; i++) {
        final p = Offset((i + 0.5) * cell, (j + 0.5) * cell);
        if (!q.contains(p)) _blocked[j * cols + i] = true;
      }
    }
    taken.forEach(block);
  }

  final Size size;
  final double cell;
  late final int cols, rows;
  late final List<bool> _blocked;
  List<int>? _sums;

  void block(Turned t) {
    _sums = null;
    final wide = t.grow(cell / 2), b = wide.bounds;
    for (var j = math.max(0, (b.top / cell).floor()); j < math.min(rows, (b.bottom / cell).ceil()); j++) {
      for (var i = math.max(0, (b.left / cell).floor()); i < math.min(cols, (b.right / cell).ceil()); i++) {
        if (wide.holds(Offset((i + 0.5) * cell, (j + 0.5) * cell))) _blocked[j * cols + i] = true;
      }
    }
  }

  /// The share of the paper that is free.
  double get free => _blocked.where((b) => !b).length / _blocked.length;

  List<int> get _table {
    if (_sums case final t?) return t;
    final w = cols + 1, t = List.filled(w * (rows + 1), 0);
    for (var j = 0; j < rows; j++) {
      for (var i = 0; i < cols; i++) {
        t[(j + 1) * w + i + 1] = t[j * w + i + 1] + t[(j + 1) * w + i] - t[j * w + i] + (_blocked[j * cols + i] ? 1 : 0);
      }
    }
    return _sums = t;
  }

  /// Every place where a rectangle of [q] lies on free paper: its middle.
  List<Offset> places(Size q) {
    final t = _table, w = cols + 1, a = (q.width / cell).ceil(), b = (q.height / cell).ceil();
    return [
      for (var j = 0; j + b <= rows; j++)
        for (var i = 0; i + a <= cols; i++)
          if (t[(j + b) * w + i + a] - t[j * w + i + a] - t[(j + b) * w + i] + t[j * w + i] == 0) Offset((i + a / 2) * cell, (j + b / 2) * cell),
    ];
  }
}

class _Sprinkler {
  _Sprinkler(this.spec, this.s, this.lib, this.page, this.taken, DoodleMemory? memory, {this.half})
    : W = spec.size.width,
      H = spec.size.height,
      r = Mulberry32.stream(spec.seed, half == 1 ? 'doodles beside' : 'doodles'),
      old = memory?.before(spec.seed) ?? const {},
      lately = memory?.before(spec.seed, 8) ?? const {};

  final ScribbleSpec spec;
  final ScribbleSentence s;
  final ScribbleLibrary lib;
  final ScribblePage page;
  final List<Turned> taken;
  final double W, H;
  final Mulberry32 r;

  /// Of two pages side by side each has one half of all drawings, another one
  /// every time: 0 the page that is written on, 1 the one beside it.
  final int? half;
  bool _mine(String id) => half == null || (hashText(id) ^ spec.seed) & 1 == half;

  /// Shown on the pages before, and on the last few of them.
  final Set<String> old, lately;

  static const _pens = [Color(0xFF2F4FA8), Color(0xFF26282E), Color(0xFF6A3FA0), Color(0xFF2E7D32), Color(0xFFC2571A), Color(0xFFC62828)];
  static const _pencil = Color(0xFF7D838C);
  static const _papers = {'sticky', 'card', 'torn', 'receipt', 'graph', 'board', 'sign', 'photo', 'banner'};

  late final Color first = r.pick(_pens), second = r.pick([for (final c in _pens) if (c != first) c]);
  late final List<(SpecPart?, Turned)> _solid = [
    for (final r in spec.readings) (null, r),
    if (spec.foot case final f?) (null, f),
    if (spec.cue case final q?) (null, q),
    if (spec.buttons case final q?) (null, q),
    for (final k in page.keepOut) (null, Turned.rect(k)),
    for (final t in taken) (null, t),
    for (final p in spec.parts)
      (p, p is SpecText ? p.place.grow(W * 0.012, p.place.size.height * ScribbleConfig.aroundText) : p.place),
  ];
  /// Clear of the spiral, which goes through the margin, or at the other side
  /// through the page beside it.
  late final Rect _paper = Rect.fromLTRB(
    half == 1 ? W * 0.022 : math.max(W * 0.022, page.margin * 0.4),
    H * 0.014,
    half == 1 ? W - math.max(W * 0.022, page.margin * 0.5) : W * 0.978,
    H * 0.986,
  );
  late final FreePaper _free = FreePaper(Size(W, H), [for (final (_, t) in _solid) t.grow(W * 0.012)], within: _paper);

  /// The same without the lines of the sentence: what has no more shape than a
  /// letter or a dash (a square, a border) would be read along with them.
  late final FreePaper _offLines = FreePaper(
    Size(W, H),
    [
      for (final (_, t) in _solid) t.grow(W * 0.012),
      for (final x in spec.texts)
        if (!x.title) Turned.rect(Rect.fromLTRB(page.margin * 0.9, x.place.bounds.top, W, x.place.bounds.bottom)),
      for (final b in spec.readings) Turned.rect(Rect.fromLTRB(page.margin * 0.9, b.bounds.top, W, b.bounds.bottom)),
    ],
    within: _paper,
  );
  static const _plain = {'borders', 'geometry', 'arrows', 'swirls'};

  final List<SpecPart> _new = [];
  final Set<String> _used = {};
  late final Set<String> _answer = {for (final a in picturesOf(s, lib)) a.id};

  bool get _quiet => s.mood == 'poetic' || s.mood == 'serious' || const {'poem', 'haiku'}.contains(s.kind);
  bool get _formal => s.mood == 'serious' || s.kind == 'email' || s.kind == 'sign';
  bool get _wild => const {'funny', 'excited', 'warm'}.contains(s.mood);

  bool _tells(Set<String> what) => what.any(s.avoid.contains) || s.answer.isNotEmpty && what.contains(s.answer.toLowerCase());
  bool _allowed(ScribbleArt a) =>
      !a.shows(s.avoid) &&
      !a.spoils.contains(s.item) &&
      !a.tags.contains(s.answer.toLowerCase()) &&
      !_answer.contains(a.id) &&
      (a.moods.isEmpty || a.moods.contains(s.mood)) &&
      _mine(a.id) &&
      !_used.contains(a.id);

  /// What is inked so far, and how much may be.
  late double _inked = spec.drawings.fold(0.0, (a, d) => a + d.place.area * (lib.byId[d.id]?.weight ?? 0));
  late final double _most =
      (W * H - spec.box.area - spec.texts.fold(0.0, (a, x) => a + x.place.area)) * ScribbleConfig.mostInk;

  ScribbleSpec run() {
    final room = _free.free;
    final scenes = _formal ? (r.chance(0.3) ? 1 : 0) : _quiet ? (r.chance(0.5) ? 1 : 0) : _wild ? 2 : (r.chance(0.4) ? 2 : 1);
    // One plays with what is there; the other brings its own things.
    var left = scenes;
    if (left > 0 && r.chance(0.7) && _withHost()) left--;
    for (; left > 0 && room > 0.1; left--) {
      if (!_alone()) break;
    }
    final small = (_formal ? 3 : _quiet ? 5 : _wild ? 11 : 9) * (room / 0.5).clamp(0.3, 1.25) * r.between(0.8, 1.15);
    _accents(small.round());
    return _new.isEmpty ? spec : spec.plus(_new);
  }

  ScribbleSpec beside() {
    if (!_formal && (!_quiet || r.chance(0.5))) _alone();
    _accents(_formal || _quiet ? 2 : 3);
    return spec.plus(_new);
  }

  ScribbleSpec strip() {
    _alone();
    _accents(r.chance(0.5) ? 2 : 3);
    return spec.plus(_new);
  }

  void _add(SpecPart p, double ink) {
    _new.add(p);
    _inked += ink;
    _free.block(p.place.grow(W * 0.018));
    _offLines.block(p.place.grow(W * 0.018));
  }

  // ----------------------------------------------------------------- scenes

  List<Scene> _fitting(bool Function(Scene) where) {
    final l = [
      for (final x in allScenes)
        if (where(x) && _mine(x.id) && !_used.contains('!${x.id}') && (!_quiet && !_formal || x.quiet) && (!x.wild || _wild || s.mood == 'calm' && r.chance(0.3)) && !_tells(x.says)) x,
    ];
    final fresh = [for (final x in l) if (!old.contains('!${x.id}')) x];
    return r.shuffled(fresh.length >= 4 ? fresh : [for (final x in l) if (!lately.contains('!${x.id}')) x]);
  }

  /// A drawing in a scene may come back a little sooner than one by itself.
  bool _may(ScribbleArt a) => _allowed(a) && !lately.contains(a.id);

  double _inkOf(Staged x, double unit) {
    var ink = 0.0;
    for (final i in x.items) {
      switch (i) {
        case PenLine(:final points):
          for (var k = 1; k < points.length; k++) {
            ink += (points[k] - points[k - 1]).distance * unit * W * 0.0036;
          }
        case PenStamp(:final id, :final place):
          ink += place.area * unit * unit * (lib.byId[id]?.weight ?? 0.1);
      }
    }
    return ink;
  }

  SpecInk _part(Scene scene, Staged x, double unit, Turned place, Color ink, [String? host]) {
    _used.addAll([...x.drawings, '!${scene.id}']);
    return SpecInk(place, scaled(x.items, unit, -x.bounds.center * unit), ink: ink, pen: W * 0.0038, scene: scene.id, host: host);
  }

  Color _unlike(Color c) => r.pick([for (final p in [first, second]) if (p != c) p]);

  bool _withHost() {
    final hosts = r.shuffled([
      for (final p in spec.parts)
        if (_paper.inflate(2).contains(p.place.bounds.topLeft) && _paper.inflate(2).contains(p.place.bounds.bottomRight))
          if (p is SpecSketch && _papers.contains(p.kind) || p is SpecDrawing && !p.hint && !p.adornment && lib.byId[p.id]?.kind == 'main' && !p.flipY) p,
    ]);
    var tries = 0;
    for (final host in hosts) {
      final a = host is SpecDrawing ? lib.byId[host.id] : null, shape = a == null ? null : shapeOf(a, lib);
      final size = host.place.size;
      final double unit = (a == null ? W * 0.15 : size.longestSide * 0.66).clamp(math.max(W * 0.125, 50.0), math.max(W * 0.2, 50.0));
      final w = size.width / unit, h = size.height / unit, rect = Rect.fromLTWH(-w / 2, -h, w, h);
      final level = shape != null && shape.stepsAt(shape.seat) < 0.16;
      final scenes = _fitting(
        (x) => switch (x.host) {
          null => false,
          Host.paper => a == null,
          Host.top => a != null && level,
          Host.face => a != null && noses.containsKey(a.id),
          Host.side || Host.below => a != null,
        },
      );
      // A moustache is the best joke there is.
      if (a != null && noses.containsKey(a.id) && r.chance(0.5)) scenes.sort((x, y) => (y.host == Host.face ? 1 : 0) - (x.host == Host.face ? 1 : 0));
      for (final scene in scenes) {
        final ink = _unlike(host is SpecDrawing ? host.ink : first), toLeft = r.chance(0.5);
        for (final mirror in [toLeft, !toLeft]) {
          if (++tries > 24) return false;
          final flip = (host is SpecDrawing && host.flipX) != mirror;
          final x = stage(
            scene, lib, r, //
            host: Body(rect, art: a, shape: shape, flip: flip), may: _may, ink: ink, other: second == ink ? first : second, mirror: mirror,
          );
          if (x == null) break;
          // From the host's ground to the page, turned as it is.
          final d = (x.bounds.center - rect.center) * unit, c = math.cos(host.place.angle), n = math.sin(host.place.angle);
          final at = Turned(host.place.center + Offset(d.dx * c - d.dy * n, d.dx * n + d.dy * c), x.bounds.size * unit, host.place.angle);
          final b = at.bounds, ink2 = _inkOf(x, unit);
          if (!_paper.contains(b.topLeft) || !_paper.contains(b.bottomRight) || _inked + ink2 > _most) continue;
          final near = at.grow(W * 0.008);
          if (_solid.any((o) => !identical(o.$1, host) && near.hits(o.$2))) continue;
          _add(_part(scene, x, unit, at, ink, host is SpecDrawing ? host.id : 'paper'), ink2);
          return true;
        }
      }
    }
    return false;
  }

  bool _alone() {
    for (final scene in _fitting((x) => x.host == null).take(7)) {
      final mirror = r.chance(0.5), ink = r.chance(0.5) ? first : second;
      final x = stage(scene, lib, r, may: _may, ink: ink, other: r.chance(0.6) ? (ink == first ? second : first) : ink, mirror: mirror);
      if (x == null) continue;
      for (final share in const [0.22, 0.195, 0.17, 0.15, 0.13]) {
        final unit = W * share, size = x.bounds.size * unit;
        if (unit < 48) break;
        // No scene is the whole page.
        if (size.width > W * 0.56 || size.height > W * 0.44) continue;
        final ink2 = _inkOf(x, unit);
        if (_inked + ink2 > _most) continue;
        final angle = r.between(-4, 4) * math.pi / 180;
        final places = _free.places(Turned(Offset.zero, size, angle).bounds.size);
        if (places.isEmpty) continue;
        _add(_part(scene, x, unit, Turned(r.pick(places), size, angle), ink), ink2);
        return true;
      }
    }
    return false;
  }

  // ---------------------------------------------------------------- accents

  static const _idle = {'stars', 'hearts', 'swirls', 'geometry', 'arrows'};

  void _accents(int count) {
    final topics = {...s.topics.where((t) => t != 'world'), ...s.tags};
    double weigh(ScribbleArt a) =>
        (a.tags.any(topics.contains) ? 5.0 : _idle.contains(a.group) ? 1.6 : 1.0) * (a.alike ? 0.3 : 1);
    final pool = [for (final a in lib.accents) if (_allowed(a) && !old.contains(a.id)) a];
    final groups = <String, int>{};
    final put = <(Offset, double)>[];
    var borders = r.chance(0.35) ? 1 : 0;

    bool place(ScribbleArt a) {
      final least = math.max(a.minSize, 30 / W);
      for (final k in const [1.0, 0.8, 0.64]) {
        final long = (r.between(a.size * 0.95, a.maxSize) * k).clamp(math.min(least, a.maxSize), a.maxSize) * W;
        final w = a.aspect >= 1 ? long : long * a.aspect, size = Size(w, w / a.aspect);
        final ink = size.width * size.height * a.weight;
        if (_inked + ink > _most) continue;
        final angle = r.between(-a.rotate, a.rotate) * math.pi / 180;
        final places = (_plain.contains(a.group) ? _offLines : _free).places(Turned(Offset.zero, size, angle).bounds.size);
        if (places.isEmpty) continue;
        // Of a few places the one farthest from the other small ones.
        Offset? best;
        var far = double.negativeInfinity;
        for (var i = 0; i < 5; i++) {
          final p = r.pick(places);
          final d = put.fold(double.infinity, (m, q) => math.min(m, (q.$1 - p).distance - q.$2));
          if (d > far) (best, far) = (p, d);
        }
        final pen = r.next();
        _add(
          SpecDrawing(
            Turned(best!, size, angle),
            a.id,
            ink: pen < 0.55 ? first : pen < 0.88 ? second : _pencil,
            flipX: a.mirror && r.chance(0.5),
            adornment: true,
          ),
          ink,
        );
        put.add((best, long / 2));
        _used.add(a.id);
        return true;
      }
      return false;
    }

    var tries = 0;
    while (put.length < count && pool.isNotEmpty && tries++ < count * 3) {
      final l = [
        for (final a in pool)
          if (a.group == 'borders' ? borders > 0 : (groups[a.group] ?? 0) < 2) a,
      ];
      if (l.isEmpty) break;
      final a = borders > 0 && tries == 1 ? r.pick([for (final x in l) if (x.group == 'borders') x].isEmpty ? l : [for (final x in l) if (x.group == 'borders') x]) : r.weighted(l, weigh);
      pool.remove(a);
      if (a.group == 'borders') borders = 0;
      if (place(a)) groups[a.group!] = (groups[a.group!] ?? 0) + 1;
    }
    if (_wild && r.chance(0.5)) _mayhem(pool);
  }

  /// A new drawing in another ink over the corner of an older one.
  void _mayhem(List<ScribbleArt> pool) {
    final under = [for (final d in _new.whereType<SpecDrawing>()) if (lib.byId[d.id]!.group != 'borders') d];
    final over = [for (final a in pool) if (_allowed(a) && !_plain.contains(a.group)) a];
    if (under.isEmpty || over.isEmpty) return;
    for (var i = 0; i < 8; i++) {
      final d = r.pick(under), a = r.pick(over);
      final long = math.max(30.0, d.place.size.longestSide * r.between(0.6, 0.85)), w = a.aspect >= 1 ? long : long * a.aspect;
      final size = Size(w, w / a.aspect), side = Offset(r.chance(0.5) ? 1 : -1, r.chance(0.5) ? 1 : -1);
      final at = Turned(
        d.place.center + Offset(side.dx * (d.place.size.width + size.width) * 0.36, side.dy * (d.place.size.height + size.height) * 0.36),
        size,
        r.between(-16, 16) * math.pi / 180,
      );
      final b = at.bounds, near = at.grow(W * 0.008);
      if (!_paper.contains(b.topLeft) || !_paper.contains(b.bottomRight)) continue;
      if (_solid.any((o) => near.hits(o.$2)) || _new.any((o) => !identical(o, d) && near.hits(o.place))) continue;
      final ink = size.width * size.height * a.weight;
      if (_inked + ink > _most) continue;
      _add(SpecDrawing(at, a.id, ink: d.ink == first ? second : first, flipX: a.mirror && r.chance(0.5), over: true, adornment: true), ink);
      _used.add(a.id);
      return;
    }
  }
}
