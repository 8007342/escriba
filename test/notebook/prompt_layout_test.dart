// The prompt header and the writing slot keep long words inside the page's
// text area, right of the red margin: words in right-to-left scripts,
// Devanagari and Han, on a phone and a tablet in portrait and a tablet in
// landscape, with the model shown (copy) and hidden (recall).
import 'package:escriba/app/mock_view_models.dart';
import 'package:escriba/app/app.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/writing_canvas.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

class _CardPractice extends MockPractice {
  _CardPractice(this.view);

  final PromptCardView view;

  @override
  PromptCardView? get card => view;
}

PromptCardView word(String text, String iso, String name, String sound, String meaning, AssistanceLevel level,
        {bool rtl = false, String? font, bool square = false}) =>
    PromptCardView(
      known: KnownGlyphView(glyph: sound, scriptCode: 'Latn', names: [meaning], exampleWord: ''),
      target: TargetGlyphView(
        glyph: text,
        scriptCode: iso,
        scriptName: name,
        name: meaning,
        transliteration: sound,
        exampleWord: '',
        exampleTransliteration: '',
        exampleMeaning: meaning,
        direction: rtl ? TextDirection.rtl : TextDirection.ltr,
        modelFontFamily: font,
        squareCell: square,
      ),
      level: level,
      isWord: true,
    );

final words = [
  ('Arabic', 'الاستقلالية', 'Arab', 'al-istiqlāliyya', 'independence', true, ScriptFontFamilies.amiri, false),
  ('Hebrew', 'אוניברסיטאות', 'Hebr', 'universitaot', 'universities', true, ScriptFontFamilies.notoSansHebrew, false),
  ('Devanagari', 'विश्वविद्यालय', 'Deva', 'vishvavidyālaya', 'university', false, ScriptFontFamilies.notoSansDevanagari, false),
  ('Han', '图书馆管理员', 'Hans', 'túshūguǎn guǎnlǐyuán', 'librarian', false, ScriptFontFamilies.wenKai, true),
];

const sizes = [Size(390, 844), Size(800, 1280), Size(1280, 720)];

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    installScriptFonts();
  });

  for (final size in sizes) {
    for (final (name, text, iso, sound, meaning, rtl, font, square) in words) {
      for (final level in [AssistanceLevel.copy, AssistanceLevel.trace, AssistanceLevel.recall]) {
        testWidgets('${size.width.toInt()}×${size.height.toInt()}: a long $name word (${level.name}) stays right of the margin',
            (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final vms = mockViewModels();
          final practice = _CardPractice(word(text, iso, name, sound, meaning, level, rtl: rtl, font: font, square: square));
          await tester.pumpWidget(EscribaApp(
            viewModels: NotebookViewModels(
              practice: practice,
              languages: vms.languages,
              alphabets: vms.alphabets,
              progress: vms.progress,
              settings: vms.settings,
            ),
          ));
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull, reason: 'no overflow');

          final landscape = size.width > size.height;
          final promptPage = find.byKey(Key(landscape ? 'page-left' : 'page-single'));
          final writingPage = find.byKey(Key(landscape ? 'page-right' : 'page-single'));
          expect(promptPage, findsOneWidget);

          // Every line of the prompt that carries the word or its sound
          // fits its own box (no wrapped or spilled text) and lies right of
          // the red margin, inside the page.
          void checkInside(Finder f, String what) {
            final pageRect = tester.getRect(promptPage);
            final m = RulesScope.of(tester.element(f));
            final marginLine = pageRect.left + m.marginX;
            final render = tester.renderObject<RenderParagraph>(f);
            final intrinsic = render.getMaxIntrinsicWidth(double.infinity);
            expect(intrinsic, lessThanOrEqualTo(render.size.width + 1), reason: '$what fits its line');
            final r = tester.getRect(f);
            expect(r.left, greaterThanOrEqualTo(marginLine - 1), reason: '$what right of the margin ($r, margin $marginLine)');
            expect(r.right, lessThanOrEqualTo(pageRect.right + 1), reason: '$what inside the page');
          }

          final shown = level != AssistanceLevel.recall;
          final inPrompt = find.descendant(of: promptPage, matching: find.text(text));
          if (shown) {
            expect(inPrompt, findsWidgets);
            // The style samples hold the word too; the copy model sits in
            // the margin on purpose (only at the copy level).
            for (final e in inPrompt.evaluate()) {
              final f = find.byWidget(e.widget);
              if ((e.widget.key as ValueKey?)?.value == 'copy-model') continue;
              checkInside(f.first, '$name word');
            }
          } else {
            expect(find.byKey(const Key('recall-mark')), findsOneWidget);
            expect(find.descendant(of: find.byKey(const Key('target-glyph')), matching: find.text(text)), findsNothing);
          }
          final soundLines = find.descendant(of: promptPage, matching: find.text(sound));
          for (final e in soundLines.evaluate()) {
            if ((e.widget.key as ValueKey?)?.value == 'copy-model') continue;
            checkInside(find.byWidget(e.widget).first, 'sound "$sound"');
          }

          // The writing slot's word box fits the slot, and the word in its
          // model font fits the box (the trace and the grader's reference
          // are drawn there).
          final slotKey = Key(rtl ? 'slot-target-rtl' : 'slot-target');
          final canvas = tester.widget<WritingCanvas>(
              find.descendant(of: find.descendant(of: writingPage, matching: find.byKey(slotKey)), matching: find.byType(WritingCanvas)));
          final frame = canvas.frame!;
          final canvasSize = tester.getSize(find.byWidget(canvas));
          expect(frame.left, greaterThanOrEqualTo(-0.5));
          expect(frame.left + frame.width, lessThanOrEqualTo(canvasSize.width + 0.5));
          final tp = TextPainter(
            text: TextSpan(text: text, style: canvas.glyphStyle),
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
          )..layout();
          expect(tp.width, lessThanOrEqualTo(frame.width + 0.5), reason: 'the word fits its box');
          tp.dispose();
        });
      }
    }
  }
}
