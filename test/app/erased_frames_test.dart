// Ink that was rubbed out is never painted again: every frame after the pen
// lifts is looked at, pixel by pixel (r4-ink D2).
import 'dart:async';
import 'dart:typed_data';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/rewards.dart' show Effect, RewardKeys;
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import '../scribbles/scribble_app.dart';
import 'app_helpers.dart';

/// Answers only when told to.
class SlowGrader extends FakeGrader {
  SlowGrader() : super(even: 0.97);

  Completer<void>? wait;
  int asked = 0;

  @override
  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    List<String> competitors = const [],
    String? styleKey,
    StyleProfile? profile,
    RefGlyph? reference,
    bool forReading = false,
  }) async {
    asked++;
    final right = legible;
    await wait?.future;
    final now = legible;
    legible = right;
    final a = await super.grade(strokes: strokes, frame: frame, glyph: glyph, style: style, forReading: forReading);
    legible = now;
    return a;
  }
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  tearDown(() => ScribbleController.source = const ScribbleSource());

  late SlowGrader grader;
  late AppServices s;
  late InkController ink;
  late Key slot;
  var clock = Duration.zero;

  /// What is darker than this is ink, and how much was there before any.
  var inkLight = 0.35;
  var paper = 0;

  List<Offset> at(WidgetTester tester, List<Offset> shares) {
    final f = ink.frame!, box = tester.renderObject<RenderBox>(find.byKey(slot));
    return [for (final p in shares) box.localToGlobal(Offset(f.centerX + p.dx * f.unit, f.top + f.height / 2 + p.dy * f.unit))];
  }

  List<Offset> line(double x) => [for (var i = 0; i <= 8; i++) Offset(x, -0.3 + i * 0.075)];
  List<Offset> rub(double x) => [
    for (var i = 0; i <= 20; i++) Offset(x - 0.15 + 0.015 * i, i.isOdd ? 0 : (i % 4 == 0 ? -0.3 : 0.3)),
  ];

  /// How many pixels beside [x], where the letters' own line lay, are as dark
  /// as ink.
  Future<int> dark(WidgetTester tester, double x) async {
    final view = tester.binding.renderViews.single;
    final image = (await tester.runAsync(() => (view.debugLayer! as OffsetLayer).toImage(Offset.zero & view.size)))!;
    final bytes = (await tester.runAsync(() => image.toByteData()))!.buffer.asUint8List();
    final w = image.width;
    image.dispose();
    final [a, b] = at(tester, [Offset(x - 0.2, -0.34), Offset(x + 0.2, 0.34)]);
    var n = 0;
    for (var py = a.dy.round(); py < b.dy; py++) {
      for (var px = a.dx.round(); px < b.dx; px++) {
        final i = 4 * (py * w + px);
        if (_light(bytes, i) < inkLight) n++;
      }
    }
    return n;
  }

  /// Writes, rubs the line at .3 out while the pen may hold a verdict up, and
  /// looks at every frame until [frames] are over.
  Future<void> gone(WidgetTester tester, {int frames = 90, FutureOr<void> Function(int frame)? meanwhile}) async {
    expect(await dark(tester, 0.3), greaterThan(paper + 40), reason: 'the ink is there');
    final points = at(tester, rub(0.3)), g = await tester.createGesture(kind: PointerDeviceKind.stylus);
    await g.down(points.first, timeStamp: clock);
    for (final (i, p) in points.indexed.skip(1)) {
      await g.moveTo(p, timeStamp: clock + Duration(milliseconds: i * 10));
      await tester.pump(const Duration(milliseconds: 8));
    }
    await g.up(timeStamp: clock + Duration(milliseconds: points.length * 10));
    clock += const Duration(seconds: 2);
    expect(ink.canRestore, isTrue);
    final seen = <int, int>{};
    for (var i = 0; i < frames; i++) {
      await meanwhile?.call(i);
      await tester.pump(i == 0 ? Duration.zero : const Duration(milliseconds: 16));
      final n = await dark(tester, 0.3);
      if (n > paper + 8) seen[i] = n;
    }
    expect(seen, isEmpty, reason: 'frame: dark pixels');
  }

  Future<void> write(WidgetTester tester, double x) async {
    await writeStroke(tester, at(tester, line(x)), start: clock, ms: 30, kind: PointerDeviceKind.stylus);
    clock += const Duration(seconds: 2);
  }

  late PracticeController p;
  Future<void> practice(WidgetTester tester) async {
    clock = Duration.zero;
    slot = const Key('slot-target');
    s = await testServices(grader: grader = SlowGrader(), profile: calibratedProfile(targets: ['cyrl']));
    await s.setSetting(SettingKeys.autoAdvance, false);
    p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController;
    final item = s.itemsFor('cyrl').first;
    p.present(learning.Card(itemId: item.id, script: 'cyrl', assistance: learning.Assistance.recall, isNew: false, isReview: false));
    await tester.pump(const Duration(milliseconds: 100));
    ink = p.inkFor(PracticeSlot.target);
  }

  late ScribbleController c;
  Future<void> scribble(WidgetTester tester) async {
    clock = Duration.zero;
    slot = const Key('slot-scribble');
    ScribbleController.source = FileScribbles(only: sentenceOf('es.home.5'));
    s = await testServices(grader: grader = SlowGrader(), profile: calibratedProfile(targets: ['latn-es']));
    c = scribblesOf(await pumpReal(tester, const Size(1180, 820), s));
    await tester.pump(const Duration(milliseconds: 50));
    await toScribble(tester);
    ink = c.ink;
  }

  testWidgets('on a card', (tester) async {
    await practice(tester);
    p.setAutoCheck(false);
    await write(tester, -0.35);
    await write(tester, 0.3);
    await gone(tester);
    expect(ink.inkStrokes, hasLength(1));
    await closeApp(tester, s);
  });

  testWidgets('on a Scribble', (tester) async {
    await scribble(tester);
    await write(tester, -0.35);
    await write(tester, 0.3);
    await gone(tester);
    await closeApp(tester, s);
  });

  testWidgets('with its shine after a right answer, though new ink makes up the number', (tester) async {
    await practice(tester);
    // As good as due.
    await s.setSetting(
      RewardKeys.reward,
      (learning.RewardBackoff()
            ..card(DateTime.now())
            ..since = 5)
          .toJson(),
    );
    // Coloured, it is lighter than ink.
    inkLight = 0.8;
    paper = await dark(tester, 0.3);
    await write(tester, -0.35);
    await write(tester, 0.3);
    await p.submitAttempt();
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(Effect.byName(p.reward?.effect), isNotNull, reason: 'something shines');
    await gone(tester, frames: 30);
    await write(tester, -0.1);
    expect(ink.inkStrokes, hasLength(2));
    expect(await dark(tester, 0.3), lessThan(paper + 8));
    (inkLight, paper) = (0.35, 0);
    await closeApp(tester, s);
  });

  testWidgets('a check begun before the rubbing out does not answer for the one after it', (tester) async {
    await practice(tester);
    await write(tester, -0.35);
    await write(tester, 0.3);
    grader.legible = false;
    final first = grader.wait = Completer<void>();
    unawaited(p.submitAttempt());
    await tester.pump(const Duration(milliseconds: 20));
    await gone(tester, frames: 3);
    grader.legible = true;
    final second = grader.wait = Completer<void>();
    await write(tester, 0.3);
    for (var i = 0; i < 400 && grader.asked < 2; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(grader.asked, 2);
    first.complete();
    await tester.pump(const Duration(milliseconds: 20));
    expect(p.feedback, isNull);
    second.complete();
    await tester.pump(const Duration(milliseconds: 20));
    expect(p.feedback!.legible, isTrue);
    await closeApp(tester, s);
  });

  for (final where in ['a card', 'a Scribble']) {
    testWidgets('while a check of it is under way, on $where: that verdict is dropped', (tester) async {
      await (where == 'a card' ? practice(tester) : scribble(tester));
      await write(tester, -0.35);
      await write(tester, 0.3);
      final first = grader.wait = Completer<void>();
      unawaited(where == 'a card' ? p.submitAttempt() : Future.sync(() => c.check!()));
      await tester.pump(const Duration(milliseconds: 20));
      await gone(tester, frames: 40, meanwhile: (i) {
        if (i == 20) first.complete();
      });
      expect(where == 'a card' ? p.feedback : c.feedback, isNull);
      await closeApp(tester, s);
    });
  }
}

double _light(Uint8List b, int i) => (0.3 * b[i] + 0.59 * b[i + 1] + 0.11 * b[i + 2]) / 255;
