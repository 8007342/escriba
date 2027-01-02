// The page of Scribbles in the app, with the files as they ship.
import 'dart:io';

import 'package:escriba/app/section.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/page_flip.dart';
import 'package:escriba/notebook/page_riffle.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/other_answers.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import 'scribble_helpers.dart';

const ipad = Size(1180, 820), portrait = Size(820, 1180), phone = Size(390, 844);

/// The shipped files; [only] some of the sentences.
class FileScribbles extends ScribbleSource {
  FileScribbles({this.only, this.offline = false});

  bool Function(ScribbleSentence s)? only;

  /// Nothing but the index has arrived.
  bool offline;
  final List<String> asked = [];

  static final ScribbleLibrary _library = loadShippedLibrary();
  static final ScribbleIndex _index = ScribbleIndex.parse(readScribbles('index.json'));

  @override
  Future<ScribbleIndex> index() async => _index;
  @override
  Future<ScribbleLibrary> library() async => offline ? throw StateError('offline') : _library;
  @override
  Future<OtherAnswers?> others(String lang) async {
    final f = File('assets/scribbles/$lang.also.json');
    return f.existsSync() ? OtherAnswers.parse(f.readAsStringSync()) : null;
  }

  @override
  Future<List<ScribbleSentence>?> sentences(String lang) async {
    asked.add(lang);
    if (offline) return null;
    return [for (final s in loadShippedSentences(lang)) if (only?.call(s) ?? true) s];
  }

  @override
  Future<Map<int, ScribbleHelp>> help(String lang, String within, List<ScribbleSentence> of) async {
    final f = File('assets/scribbles/$lang.$within.json');
    return helpless || !f.existsSync() ? const {} : parseHelp(f.readAsStringSync(), of);
  }

  /// No help has arrived.
  bool helpless = false;
}

/// A sentence of [lang] that asks for a known word or letter of the packs.
bool Function(ScribbleSentence) sentenceOf(String id) => (s) => s.id == id;

ScribbleController scribblesOf(NotebookViewModels vms) => vms.practice.scribbles!;

/// Taps the Scribbles label and waits until the page lies.
Future<void> toScribble(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('scribble-sticker')));
  await landed(tester);
}

Future<void> landed(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  bool turns() => find.byType(PageRiffle).evaluate().isNotEmpty || find.byType(PageFlip).evaluate().isNotEmpty;
  for (var i = 0; i < 40 && turns(); i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump();
  expect(turns(), isFalse);
  expect(tester.state<NotebookState>(find.byType(Notebook)).practiceLeaf, PracticeLeaf.scribble);
}

/// Writes a stroke in the box, in the box's own frame, whatever its turn.
Future<void> writeInBox(WidgetTester tester, ScribbleController c, {double at = 0.5, int cell = 0}) async {
  final box = tester.renderObject<RenderBox>(find.byKey(Key(cell == 0 ? 'slot-scribble' : 'slot-scribble-$cell')));
  final f = c.cells[cell].ink.frame!;
  await writeStroke(tester, [
    for (var i = 0; i < 6; i++)
      box.localToGlobal(Offset(f.left + f.width * at + (i - 3) * f.height * .06, f.top + f.height * (.3 + i * .08))),
  ], start: Duration(milliseconds: DateTime.now().millisecondsSinceEpoch % 100000), kind: PointerDeviceKind.stylus);
}

/// Checks with the tick and lets the grader answer.
Future<void> check(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('practice-check')));
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

/// Takes the app away, so that no timer is left.
Future<void> closeApp(WidgetTester tester, AppServices s) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 3));
  s.dispose();
}
