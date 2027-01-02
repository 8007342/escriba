// Another ink at each launch until one is picked (r4-journeys D7).
import 'dart:math' as math;

import 'package:escriba/app/launch_ink.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/notebook_ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show finishFlip, loadUiFonts;
import 'app_helpers.dart';

/// How eyes without one kind of cone see linear light (Machado et al. 2009).
const _eyes = <String, List<double>>{
  'usual': [1, 0, 0, 0, 1, 0, 0, 0, 1],
  'no red': [0.152286, 1.052583, -0.204868, 0.114503, 0.786281, 0.099216, -0.003882, -0.048116, 1.051998],
  'no green': [0.367322, 0.860646, -0.227968, 0.280085, 0.672501, 0.047413, -0.011820, 0.042940, 0.968881],
  'no blue': [1.255528, -0.076749, -0.178779, -0.078411, 0.930809, 0.147602, 0.004733, 0.691367, 0.303900],
};

List<double> _light(Color c) => [
  for (final v in [c.r, c.g, c.b]) v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble(),
];

double _contrast(Color c) {
  double y(Color c) => c.computeLuminance() + 0.05;
  return y(NotebookPalette.paper) / y(c);
}

/// The distance in OKLab, as [eye] sees both.
double _apart(Color a, Color b, List<double> eye) {
  List<double> lab(Color c) {
    final l = _light(c);
    final s = [for (var i = 0; i < 3; i++) (eye[3 * i] * l[0] + eye[3 * i + 1] * l[1] + eye[3 * i + 2] * l[2]).clamp(0.0, 1.0)];
    double root(double r, double g, double b) => math.pow(r * s[0] + g * s[1] + b * s[2], 1 / 3).toDouble();
    final x = root(0.4122214708, 0.5363325363, 0.0514459929);
    final y = root(0.2119034982, 0.6806995451, 0.1073969566);
    final z = root(0.0883024619, 0.2817188376, 0.6299787005);
    return [
      0.2104542553 * x + 0.7936177850 * y - 0.0040720468 * z,
      1.9779984951 * x - 2.4285922050 * y + 0.4505937099 * z,
      0.0259040371 * x + 0.7827717662 * y - 0.8086757660 * z,
    ];
  }

  final p = lab(a), q = lab(b);
  return math.sqrt([for (var i = 0; i < 3; i++) (p[i] - q[i]) * (p[i] - q[i])].reduce((a, b) => a + b));
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  test('every pair reads well, and none looks like the red or the amber to any eye', () {
    for (final (ink, shimmer) in launchInks) {
      expect(shimmer, isNot(Shimmer.none));
      expect(_contrast(ink.color), greaterThanOrEqualTo(4.5), reason: ink.label);
      // Where the glitter is strongest (`sheenShader`).
      expect(_contrast(Color.lerp(ink.color, shimmer.sheen, 0.42)!), greaterThanOrEqualTo(3), reason: '${ink.label} ${shimmer.label}');
      for (final MapEntry(key: who, value: eye) in _eyes.entries) {
        expect(_apart(ink.color, FeedbackInk.red, eye), greaterThan(0.15), reason: '${ink.label}, red, $who');
        expect(_apart(ink.color, FeedbackInk.amber, eye), greaterThan(0.15), reason: '${ink.label}, amber, $who');
      }
    }
    expect(launchInks.toSet(), hasLength(launchInks.length));
    for (final (i, p) in launchInks.indexed) {
      expect(launchInks[(i + 1) % launchInks.length].$1, isNot(p.$1), reason: 'the next one is another ink');
    }
  });

  test('each launch lends another pair, whatever else was set', () async {
    var s = await testServices();
    final repo = s.repo, seen = <(InkColor, Shimmer)>[];
    for (var i = 0; i < launchInks.length + 1; i++) {
      seen.add((s.pen.color, s.pen.shimmer));
      if (i == 1) PracticeController(s).setPen(s.pen.copyWith(leftHanded: true));
      await Future<void>.delayed(Duration.zero);
      s = await testServices(repo: repo);
    }
    expect(seen, [...launchInks, launchInks.first]);
    expect(s.pen.leftHanded, isTrue);
    expect(s.pen.picked, isFalse);
    expect(s.profile.settings['pen'], isNot(contains('color')));
  });

  test('a pick stays: the ink, the accent, or a tap on the one lent', () async {
    for (final pick in [
      (PenSettings p) => p.copyWith(color: InkColor.mint),
      (PenSettings p) => p.copyWith(shimmer: Shimmer.none),
      (PenSettings p) => p.copyWith(color: p.color),
    ]) {
      var s = await testServices();
      final repo = s.repo, mine = pick(s.pen);
      PracticeController(s).setPen(mine);
      await Future<void>.delayed(Duration.zero);
      for (var i = 0; i < 3; i++) {
        s = await testServices(repo: repo);
        expect((s.pen.color, s.pen.shimmer, s.pen.picked), (mine.color, mine.shimmer, true));
      }
    }
  });

  test('a pen stored by an earlier version is as it was', () async {
    final old = {'tip': 'reed', 'size': 'medium', 'color': 'blueBlack', 'shimmer': 'none', 'leftHanded': true, 'pressure': true, 'tilt': false};
    final s = await testServices(profile: calibratedProfile().copyWith(settings: {'pen': old}));
    expect(s.pen.toJson(), old);
    expect(s.pen.picked, isTrue);
  });

  testWidgets('a tap on the lent ink keeps it', (t) async {
    final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
    await pumpReal(t, const Size(1180, 820), s);
    await t.tap(find.byKey(const Key('tab-practice-pen')));
    await finishFlip(t);
    expect(s.pen.picked, isFalse);
    await t.tap(find.byKey(Key('pen-ink-${s.pen.color.label}')));
    await t.pump(const Duration(seconds: 1));
    expect((s.pen.picked, s.pen.color, s.pen.shimmer), (true, launchInks.first.$1, launchInks.first.$2));
    s.dispose();
  });
}
