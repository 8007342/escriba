import 'package:escriba/app/e2e.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

void main() {
  final lines = <String>[];
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });
  setUp(() {
    lines.clear();
    E2e.sink = lines.add;
    E2e.enabled = true;
  });
  tearDown(E2e.reset);

  test('off unless the URL has e2e=1', () {
    E2e.enabled = false;
    E2e.init(Uri.parse('http://www.escriba.localhost/'));
    expect(E2e.enabled, isFalse);
    E2e.log('x');
    expect(lines, isEmpty);
  });

  testWidgets('e2e=1 turns semantics on and logs', (tester) async {
    E2e.enabled = false;
    E2e.init(Uri.parse('http://www.escriba.localhost/?e2e=1'));
    expect(E2e.enabled, isTrue);
    expect(tester.binding.semanticsEnabled, isTrue);
    expect(lines, ['escriba:e2e ready']);
    E2e.reset();
  });

  testWidgets('calibration, a card and a graded attempt are logged; controls carry identifiers', (tester) async {
    final handle = tester.ensureSemantics();
    final s = await testServices(grader: FakeGrader());
    await pumpReal(tester, const Size(1366, 1024), s);
    expect(lines, contains('escriba:e2e calibration shown letters=${calibrationLetters.length}'));
    expect(find.bySemanticsIdentifier('slot-calibration'), findsOneWidget);
    expect(find.bySemanticsIdentifier('calibration-done'), findsOneWidget);
    expect(find.bySemanticsIdentifier('tab-practice'), findsOneWidget);

    var t = Duration.zero;
    for (var i = 0; i < calibrationLetters.length; i++) {
      await writeStroke(tester, strokeIn(tester, const Key('slot-calibration')).take(5).toList(), start: t, ms: 50);
      t += const Duration(seconds: 2);
      await tester.tap(find.bySemanticsIdentifier('calibration-done'));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pumpAndSettle();
    expect(lines.where((l) => l.startsWith('escriba:e2e calibration stored lpm=')), hasLength(1));
    final card = lines.lastWhere((l) => l.startsWith('escriba:e2e card shown '));
    expect(card, matches(RegExp(r'^escriba:e2e card shown [a-z]+:\S+ level=\w+ planned=\d+$')));

    final slot = find.bySemanticsIdentifier(RegExp(r'^slot-target'));
    expect(slot, findsOneWidget);
    expect(find.bySemanticsIdentifier('practice-check'), findsOneWidget);
    final key = tester.getSemantics(slot).identifier;
    await writeStroke(tester, strokeIn(tester, Key(key)), start: t);
    await tester.tap(find.bySemanticsIdentifier('practice-check'));
    await tester.pumpAndSettle();
    expect(lines.where((l) => l.startsWith('escriba:e2e attempt graded legible=true ')), hasLength(1));
    expect(lines.where((l) => l.startsWith('escriba:e2e attempt recorded ')), hasLength(1));
    handle.dispose();
  });
}
